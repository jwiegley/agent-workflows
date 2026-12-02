"""Integration tests with the worktree wf and an offline ACP fixture only."""

import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from uuid import uuid4

from scoped_council_test import ROSTER, WORK, position, request
from council_receipts import CorruptBatch, assemble, canonical
from scoped_council import verified_value


ROOT = Path(__file__).resolve().parents[1]
BATCH = ROOT / "tools" / "wf-council-batch"
DECISION = {"recommendation": "Use elapsed_ms.", "agreements": ["Use an integer."],
            "dissent": ["beta-p/b prefers elapsedMs."], "uncertainties": ["Existing casing is unknown."]}


class NativeBatch(unittest.TestCase):
    def setUp(self):
        keep = os.environ.get("WF_COUNCIL_TEST_EVIDENCE")
        if keep:
            self.dir = Path(tempfile.mkdtemp(dir=keep)).resolve()
        else:
            scratch = tempfile.TemporaryDirectory()
            self.addCleanup(scratch.cleanup)
            self.dir = Path(scratch.name).resolve()
        self.root = self.dir / str(uuid4())
        self.request = request()
        self.policy_file = self.dir / "policy.json"
        self.table_file = self.dir / "cases.json"
        self.policy_file.write_bytes(canonical(ROSTER))
        self.env = {"WF_COUNCIL_RUNNER": str(Path(os.environ["WF_COUNCIL_TEST_WF"]).resolve(strict=True)),
                    "WF_COUNCIL_MODE": "fixture", "WF_COUNCIL_BATCH_DIR": str(self.root),
                    "WF_COUNCIL_ROSTER": str(self.policy_file), "WF_COUNCIL_FIXTURE_TABLE": str(self.table_file),
                    "PATH": os.environ["PATH"], "PYTHONDONTWRITEBYTECODE": "1"}

    def invoke(self, verb, obj, ok=True):
        p = subprocess.run([BATCH, verb], input=canonical(obj), capture_output=True, env=self.env, timeout=100)
        if not ok:
            self.assertNotEqual(p.returncode, 0)
            self.assertEqual(p.stdout, b"")
            return None
        self.assertEqual(p.returncode, 0, f"{verb} failed in {self.root}: {p.stderr.decode()}")
        return json.loads(p.stdout)

    def table(self, seats, synthesis):
        self.table_file.write_bytes(canonical({"version": 1, "seats": dict(zip(WORK, seats)),
                                               "synthesis": {WORK[0]: synthesis}}))

    def batch(self):
        review = self.invoke("review", self.request)
        self.assertFalse(self.root.exists(), "review started a run")
        self.assertEqual((review["providerCalls"], review["maxSeatRuns"], review["generationLimitPerStage"]), (0, 3, 1))
        ref = self.invoke("execute", review)
        self.assertEqual(ref["runId"], self.root.name)
        result = verified_value(self.root / "runtime", self.root.name, ref["reference"])
        self.assertEqual([seat["modelId"] for seat in result["seats"]], WORK)
        return result

    def observed(self, slot):
        return json.loads((self.root / "stages" / slot / "scratch" / "fixture-observed.json").read_bytes())

    def test_partial_dissent_and_independence(self):
        first, second = "snake_case-OPINION-A", "camelCase-OPINION-B"
        self.table([{"reply": position(first)}, {"reply": position(second)}], {"reply": DECISION})
        r = self.batch()
        self.assertEqual((r["status"], r["requested"], r["valid"], r["decisions"]), ("partial", 3, 2, [DECISION]))
        self.assertEqual([s["seatStatus"] for s in r["seats"]], ["answered", "answered", "unavailable"])
        for i in (1, 2):
            observation = self.observed("seat-%02d" % i)
            self.assertEqual(observation["model"], WORK[i-1])
            words = json.dumps(observation["prompt"])
            self.assertIn(self.request["question"], words)
            for secret in (first, second):
                self.assertNotIn(secret, words)
        synthesis = self.observed("synthesis")
        self.assertEqual(synthesis["model"], WORK[0])
        for word in (first, second, WORK[0], WORK[1]):
            self.assertIn(word, json.dumps(synthesis["prompt"]))
        self.assertNotIn(WORK[2], json.dumps(synthesis["prompt"]))
        path = self.root / "stages/seat-01/runtime/result.json"
        path.write_bytes(path.read_bytes().replace(first.encode(), b"changed"))
        with self.assertRaises(CorruptBatch):
            assemble(self.root, self.request)

    def test_unanimous(self):
        decision = dict(DECISION, dissent=[])
        self.table([{"reply": position("Use elapsed_ms.")}] * 3, {"reply": decision})
        r = self.batch()
        self.assertEqual((r["status"], r["valid"], r["decisions"]), ("complete", 3, [decision]))

    def test_malformed_and_total_failure(self):
        self.table([{"reply": position(" ")}, {"raw": "not JSON"}, {"refuse": True}], {"reply": DECISION})
        r = self.batch()
        self.assertEqual((r["status"], r["valid"], r["synthesisStatus"], r["decisions"]),
                         ("insufficient_evidence", 0, "not_called", []))
        self.assertEqual(r["seats"][0]["seatStatus"], "invalid")
        self.assertFalse((self.root / "stages/synthesis").exists())

    def test_synthesis_failure(self):
        self.table([{"reply": position("Use elapsed_ms.")}] * 3, {"refuse": True})
        r = self.batch()
        self.assertEqual((r["status"], r["valid"], r["decisions"]), ("synthesis_failed", 3, []))

    def test_explicit_exclusion_is_reviewed_and_bound_to_the_original_policy(self):
        self.request["seats"] = WORK[:2]
        self.table([{"reply": position("elapsed_ms")}, {"reply": position("elapsedMs")}], {"reply": DECISION})
        self.invoke("review", self.request, ok=False)
        self.env["WF_COUNCIL_EXCLUSIONS"] = json.dumps([WORK[2]])
        review = self.invoke("review", self.request)
        self.assertEqual(review["excluded"], [WORK[2]])
        self.assertEqual((review["maxSeatRuns"], review["providerCalls"]), (2, 0))
        self.env["WF_COUNCIL_EXCLUSIONS"] = "[]"
        self.invoke("execute", review, ok=False)
        self.assertFalse(self.root.exists(), "changed exclusion launched a batch")
        self.env["WF_COUNCIL_EXCLUSIONS"] = json.dumps([WORK[2]])
        ref = self.invoke("execute", review)
        result = verified_value(self.root / "runtime", self.root.name, ref["reference"])
        self.assertEqual((result["requested"], result["valid"]), (2, 2))
        self.assertEqual([s["modelId"] for s in result["seats"]], WORK[:2])
        self.assertEqual(json.loads((self.root / "policy.json").read_bytes()), ROSTER)
        self.assertEqual(assemble(self.root, self.request), result)
        self.assertNotIn(WORK[2], json.dumps(self.observed("synthesis")["prompt"]))
        review_file = self.root / "review.json"
        review_file.write_bytes(canonical(dict(review, excluded=[])))
        with self.assertRaises(ValueError):
            assemble(self.root, self.request)

    def test_changed_review_and_wrong_scope_rejected_before_launch(self):
        self.table([], None)
        review = self.invoke("review", self.request)
        self.invoke("execute", dict(review, generationLimitPerStage=2), ok=False)
        self.invoke("review", dict(self.request, synthesizer="alpha-j/a"), ok=False)
        self.table([{"reply": position("changed since approval")}], None)
        self.invoke("execute", review, ok=False)
        self.assertFalse(self.root.exists())


if __name__ == "__main__":
    unittest.main()
