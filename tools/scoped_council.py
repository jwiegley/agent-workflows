"""Scope policy, participation and evidence for the scoped-council row.

The model supplies an opinion or a synthesis, never a seat ID, count or status.
The caller supplies a consultation function; this module cannot call a provider.
"""

import hashlib
import json
import re
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path


class Invalid(ValueError):
    """A request or a returned value failed validation."""


class SeatFailure(Exception):
    """An isolated consultation ended without a vote. No provider text escapes."""

    def __init__(self, kind):
        if kind not in {"unavailable", "invalid", "failed", "timeout", "unverified"}:
            raise ValueError("unknown consultation failure class")
        self.kind = kind


def require(test, message):
    if not test:
        raise Invalid(message)


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, "duplicate JSON member")
        result[key] = value
    return result


def load_json(data):
    return json.loads(data, object_pairs_hook=unique_object, parse_constant=reject_constant)


def reject_constant(_value):
    raise Invalid("non-finite JSON number")


def fields(value, names):
    require(type(value) is dict and set(value) == set(names), "unexpected or missing fields")


def string(value, limit=2048):
    require(type(value) is str and bool(value.strip()) and len(value.encode("utf-8")) <= limit,
            "empty, oversized or non-text field")
    return value


def provider(model):
    require(type(model) is str and len(model) <= 192 and re.fullmatch(
        r"[A-Za-z0-9][A-Za-z0-9._-]*/[A-Za-z0-9][A-Za-z0-9._:+/-]*", model
    ), "explicit provider/model required")
    return model.split("/", 1)[0]


def validate_request(req, roster, excluded=None):
    fields(req, ("question", "scope", "seats", "synthesizer"))
    string(req["question"], 8192)
    scope, seats, synth = req["scope"], req["seats"], req["synthesizer"]
    require(scope in ("work", "personal", "local"), "unknown scope")
    require(type(seats) is list and 2 <= len(seats) <= 16, "request 2 to 16 explicit seats")
    ids = [provider(model) for model in seats]
    synth_provider = provider(synth)
    require(len(set(seats)) == len(seats), "duplicate seat")
    require(roster.get("version") == 2, "version 2 managed roster required")
    excluded = [] if excluded is None else excluded
    require(type(excluded) is list and all(type(m) is str for m in excluded), "invalid exclusions")
    require(len(set(excluded)) == len(excluded), "duplicate exclusion")
    require(not excluded or scope == "work", "exclusions apply only to work")
    local = set(roster["local"]["providers"])
    if scope == "local":
        require(all(p in local for p in [*ids, synth_provider]), "non-local route in local request")
        return
    role = roster["scopes"][scope]["levels"]["super"]["role"]
    matches = [entry["models"] for entry in roster["roles"] if entry["name"] == role]
    require(len(matches) == 1 and bool(matches[0]), "missing or ambiguous SUPER role")
    full = matches[0]
    require(all(model in full for model in excluded), "exclusion is not a SUPER seat")
    excluded_providers = [provider(model) for model in excluded]
    require(all(roster["accounts"].get(p, {}).get("scope") == scope for p in excluded_providers),
            "excluded seat has wrong account scope")
    require(not set(excluded_providers).intersection(ids), "excluded provider cannot be a seat")
    require(synth_provider not in excluded_providers, "excluded provider cannot synthesize")
    required = [model for model in full if model not in excluded]
    require(seats[:len(required)] == required, "ordered SUPER roster differs from exclusions")
    require(all(roster["accounts"].get(p, {}).get("scope") == scope for p in ids[:len(required)]),
            "SUPER seat has wrong account scope")
    extra = ids[len(required):]
    require(not extra or (scope == "personal" and all(p in local for p in extra)), "unexpected extra seats")
    require(roster["accounts"].get(synth_provider, {}).get("scope") == scope,
            "synthesizer has wrong account scope")


def validate_answer(value, synthesis):
    head, *lists = (("recommendation", "agreements", "dissent", "uncertainties") if synthesis
                    else ("position", "reasons", "caveats"))
    fields(value, [head, *lists])
    string(value[head])
    for key in lists:
        require(type(value[key]) is list and len(value[key]) <= 12, "invalid list field")
        for item in value[key]:
            string(item)
    return value


def verified_value(store, run_id, reference):
    """Read the v2 terminal artifact, not its preview or a path from a model."""
    try:
        require(reference["artifactVersion"] == 1 and reference["path"] == "result.json", "bad reference")
        path = Path(store) / "result.json"
        require(not path.is_symlink() and path.is_file(), "not a result file")
        with path.open("rb") as inp:
            data = inp.read(131073)
        require(len(data) <= 131072 and str(len(data)) == reference["bytes"], "bad byte count")
        require(hashlib.sha256(data).hexdigest() == reference["sha256"], "bad digest")
        require(data.endswith(b"\n") and data.count(b"\n") == 1, "bad artifact framing")
        artifact = load_json(data.decode("utf-8"))
        fields(artifact, ("artifactVersion", "runId", "result"))
        fields(artifact["result"], ("code", "value"))
        require(artifact["artifactVersion"] == 1 and artifact["runId"] == run_id, "wrong run")
        code = artifact["result"]["code"]
        require(type(code) is dict and "json" in code and code == reference["code"], "wrong result code")
        return artifact["result"]["value"]
    except (ValueError, TypeError, OSError, KeyError) as err:
        raise SeatFailure("unverified") from err


def coordinate(req, roster, consult, excluded=None):
    """Run each seat once. `consult(row, model, inputs)` returns verified data."""
    validate_request(req, roster, excluded)  # No submission before validating the entire routing table.
    question = req["question"]

    def opinion(model):
        try:
            value = validate_answer(consult("council-seat", model, {"question": question}), False)
            return {"modelId": model, "seatStatus": "answered", "opinions": [value]}
        except SeatFailure as err:
            status = err.kind
        except (Invalid, UnicodeError):
            status = "invalid"
        return {"modelId": model, "seatStatus": status, "opinions": []}

    with ThreadPoolExecutor(max_workers=min(8, len(req["seats"]))) as pool:
        seats = list(pool.map(opinion, req["seats"]))  # request order, not completion order
    evidence = [{"modelId": s["modelId"], "opinion": s["opinions"][0]} for s in seats if s["opinions"]]
    valid = len(evidence)
    result = dict(scope=req["scope"], synthesizer=req["synthesizer"], requested=len(seats), valid=valid,
                  seats=seats, status="insufficient_evidence", synthesisStatus="not_called", decisions=[])
    if valid < 2:
        return result
    try:
        inputs = {"question": question, "opinions": json.dumps(evidence, ensure_ascii=False, separators=(",", ":"))}
        decision = validate_answer(consult("council-synthesis", req["synthesizer"], inputs), True)
    except SeatFailure as err:
        result.update(status="synthesis_failed", synthesisStatus=err.kind)
    except (Invalid, UnicodeError):
        result.update(status="synthesis_failed", synthesisStatus="invalid")
    else:
        result.update(status="complete" if valid == len(seats) else "partial",
                      synthesisStatus="answered", decisions=[decision])
    return result
