"""Offline council contracts. No CLI, model registry or credential access."""

import copy
import hashlib
import json
from pathlib import Path
import sys
import tempfile
import threading
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from scoped_council import Invalid, SeatFailure, coordinate, verified_value


WORK = ["alpha-p/a", "beta-p/b", "factory-p/c"]
PERSONAL = ["alpha-j/a", "beta-j/b"]
LOCAL = ["nyx/local-a", "omlx-hera/local-b"]
ROSTER = {
    "version": 2, "local": {"providers": ["nyx", "omlx-hera"]},
    "scopes": {s: {"levels": {"super": {"role": r}}} for s, r in [("work", "work-super"), ("personal", "super")]},
    "roles": [{"name": "work-super", "models": WORK}, {"name": "super", "models": PERSONAL}],
    "accounts": {m.split("/")[0]: {"scope": s} for s, ms in [("work", WORK), ("personal", PERSONAL)] for m in ms},
}


def request(scope="work", seats=None, synth=None):
    members = {"work": WORK, "personal": PERSONAL, "local": LOCAL}[scope] if seats is None else seats
    return dict(scope=scope, seats=members, question="Which field name?", synthesizer=members[0] if synth is None else synth)


def position(name):
    return {"position": name, "reasons": ["Match the public API."], "caveats": []}


class Panel:
    def __init__(self, responses, synth=None):
        self.responses = responses
        self.synth = synth
        self.calls = []
        self.lock = threading.Lock()

    def consult(self, row, model, inputs):
        with self.lock:
            self.calls.append((row, model, copy.deepcopy(inputs)))
        if row == "council-seat":
            reply = self.responses[model]
        elif self.synth is not None:
            reply = self.synth
        else:
            opinions = json.loads(inputs["opinions"])
            choice = opinions[0]["opinion"]["position"]
            reply = {
                "recommendation": choice,
                "agreements": [e["modelId"] for e in opinions if e["opinion"]["position"] == choice],
                "dissent": [e["modelId"] for e in opinions if e["opinion"]["position"] != choice],
                "uncertainties": ["Existing naming convention is unknown."],
            }
        if isinstance(reply, SeatFailure):
            raise reply
        return reply


class CouncilTest(unittest.TestCase):
    def test_agreement_and_dissent(self):
        for last, dissent in [("elapsed_ms", []), ("elapsedMs", [WORK[-1]])]:
            with self.subTest(last=last):
                panel = Panel(dict(zip(WORK, map(position, ["elapsed_ms", "elapsed_ms", last]))))
                result = coordinate(request(), ROSTER, panel.consult)
                self.assertEqual((result["status"], result["requested"], result["valid"]), ("complete", 3, 3))
                self.assertEqual(result["decisions"][0]["dissent"], dissent)
                self.assertEqual([s["modelId"] for s in result["seats"]], WORK)
                self.assertEqual([s["seatStatus"] for s in result["seats"]], ["answered"] * 3)
                self.assertCountEqual(panel.calls[:-1], [("council-seat", m, {"question": "Which field name?"}) for m in WORK])
                row, model, inputs = panel.calls[-1]
                self.assertEqual((row, model), ("council-synthesis", WORK[0]))
                self.assertEqual(json.loads(inputs["opinions"]), [{"modelId": m, "opinion": panel.responses[m]} for m in WORK])

    def test_partial_preserves_denominator_and_excludes_missing_from_evidence(self):
        for bad, status in [(SeatFailure("unavailable"), "unavailable"), ({"position": "yes"}, "invalid"),
                            (position(" \t"), "invalid"), (dict(position("yes"), votes=3), "invalid"),
                            (SeatFailure("unverified"), "unverified"), (SeatFailure("timeout"), "timeout")]:
            with self.subTest(status=status):
                p = Panel(dict(zip(WORK, [position("snake"), position("camel"), bad])))
                result = coordinate(request(), ROSTER, p.consult)
                self.assertEqual((result["status"], result["requested"], result["valid"]), ("partial", 3, 2))
                self.assertEqual(result["seats"][-1], {"modelId": WORK[-1], "seatStatus": status, "opinions": []})
                self.assertEqual(result["decisions"][0]["dissent"], [WORK[1]])
                self.assertEqual([e["modelId"] for e in json.loads(p.calls[-1][2]["opinions"])], WORK[:2])

    def test_no_synthesis_below_quorum(self):
        for n in [0, 1]:
            p = Panel({m: position("snake") if i < n else SeatFailure("failed") for i, m in enumerate(WORK)})
            result = coordinate(request(), ROSTER, p.consult)
            self.assertEqual((result["status"], result["synthesisStatus"], result["decisions"], result["valid"]),
                             ("insufficient_evidence", "not_called", [], n))
            self.assertEqual(len(p.calls), 3)
            self.assertTrue(all(row == "council-seat" for row, _, _ in p.calls))

    def test_failed_synthesis_keeps_valid_opinions(self):
        for answer, why in [(SeatFailure("failed"), "failed"), ({}, "invalid")]:
            p = Panel({m: position("snake") for m in WORK}, answer)
            result = coordinate(request(), ROSTER, p.consult)
            self.assertEqual((result["status"], result["synthesisStatus"], result["valid"], result["decisions"]),
                             ("synthesis_failed", why, 3, []))
            self.assertEqual(len(p.calls), 4)

    def test_wrong_scope_missing_super_and_duplicate_refused_before_calls(self):
        for req in [request(seats=WORK[:2]), request(seats=WORK + WORK[:1]), request(seats=WORK + LOCAL[:1]),
                    request(synth=PERSONAL[0]), request("local", LOCAL, synth=WORK[0]),
                    request("local", LOCAL[:1] + PERSONAL[:1]), request("personal", PERSONAL + WORK[:1]),
                    request(synth="automatic"), dict(request(), fallback=True)]:
            with self.subTest(req=req):
                with self.assertRaises(Invalid):
                    coordinate(req, ROSTER, lambda *_: self.fail("consulted a model before scope validation"))

    def test_explicit_work_exclusion_never_silently_removes_another_seat(self):
        req = request(seats=WORK[:2])
        panel = Panel({m: position(m) for m in WORK[:2]})
        result = coordinate(req, ROSTER, panel.consult, [WORK[2]])
        self.assertEqual((result["requested"], result["valid"]), (2, 2))
        self.assertEqual([s["modelId"] for s in result["seats"]], WORK[:2])
        self.assertNotIn(WORK[2], [m for _, m, _ in panel.calls])
        rejected = [
            (req, None),                                  # no opt-in
            (req, []),
            (req, [WORK[2], WORK[2]]),                   # duplicate
            (req, ["factory-p/not-in-roster"]),
            (req, [WORK[1], WORK[2]]),                   # additional omission
            (request(seats=list(reversed(WORK[:2]))), [WORK[2]]),
            (request(), [WORK[2]]),                      # excluded seat still present
            (request(seats=WORK[:2], synth="factory-p/another"), [WORK[2]]),
            (request("personal"), [WORK[2]]),
            (request("local"), [WORK[2]]),
            (req, WORK[2]),                              # not a list
            (dict(req, excluded=[WORK[2]]), None),       # not supplied by the model
        ]
        for bad, excluded in rejected:
            with self.subTest(req=bad, excluded=excluded):
                with self.assertRaises(Invalid):
                    coordinate(bad, ROSTER, lambda *_: self.fail("consulted before review"), excluded)
        wrong_scope = copy.deepcopy(ROSTER)
        wrong_scope["accounts"]["factory-p"]["scope"] = "personal"
        with self.assertRaises(Invalid):
            coordinate(req, wrong_scope, lambda *_: self.fail("consulted wrong scope"), [WORK[2]])

    def test_exact_four_seat_work_comparison_excludes_factory_only(self):
        full = ["openai-codex-p/gpt-6.2-astra", "claude-code-p/claude-fable-5-2",
                "google-p/gemini-4-carbon", "openrouter-p/moonshotai/kimi-k3.1-pro",
                "factory-p/kimi-k3.1-pro"]
        roster = copy.deepcopy(ROSTER)
        roster["roles"][0]["models"] = full
        roster["accounts"] = {model.split("/")[0]: {"scope": "work"} for model in full}
        req = request(seats=full[:4], synth=full[2])
        panel = Panel({model: position(model) for model in req["seats"]})
        result = coordinate(req, roster, panel.consult, [full[4]])
        self.assertEqual((result["requested"], result["valid"], result["synthesizer"]), (4, 4, full[2]))
        self.assertEqual([seat["modelId"] for seat in result["seats"]], full[:4])
        self.assertEqual([call[1] for call in panel.calls[-1:]], [full[2]])
        self.assertNotIn(full[4], [call[1] for call in panel.calls])

    def test_local_and_personal(self):
        for req in [request("local"), request("personal"), request("personal", PERSONAL + LOCAL[:1])]:
            p = Panel({m: position("snake") for m in req["seats"]})
            result = coordinate(req, ROSTER, p.consult)
            self.assertEqual(result["status"], "complete")
            self.assertCountEqual([m for _, m, _ in p.calls], req["seats"] + [req["synthesizer"]])

    def test_verified_result_not_preview_or_foreign_run(self):
        code = {"json": {"schema": "string"}}
        blob = (json.dumps(dict(artifactVersion=1, result=dict(code=code, value="actual"), runId="r"), separators=(",", ":")) + "\n").encode()
        ref = dict(artifactVersion=1, path="result.json", bytes=str(len(blob)), sha256=hashlib.sha256(blob).hexdigest(), code=code, preview="forged")
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory, "result.json")
            path.write_bytes(blob)
            self.assertEqual(verified_value(directory, "r", ref), "actual")
            for patch, rid in [({"bytes": "1"}, "r"), ({"sha256": "0"*64}, "r"), ({}, "foreign"),
                               ({"path": "somewhere-else"}, "r"), ({"code": "text"}, "r")]:
                with self.assertRaises(SeatFailure) as error:
                    verified_value(directory, rid, dict(ref, **patch))
                self.assertEqual(error.exception.kind, "unverified")
            path.write_bytes(blob.replace(b"actual", b"forged"))
            with self.assertRaises(SeatFailure):
                verified_value(directory, "r", ref)


if __name__ == "__main__":
    unittest.main()
