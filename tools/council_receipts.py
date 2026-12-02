"""Read-only fold of a reviewed batch. No runner, adapter or model calls."""

import hashlib
import json
from pathlib import Path
from uuid import UUID

from scoped_council import (Invalid, SeatFailure, coordinate, fields, load_json,
                            require, validate_answer, validate_request, verified_value)


class CorruptBatch(Exception):
    """Finalization failed. A damaged receipt must not create a new vote."""


def canonical(value):
    return json.dumps(value, ensure_ascii=False, allow_nan=False, sort_keys=True,
                      separators=(",", ":")).encode("utf-8")


def digest(value):
    return hashlib.sha256(canonical(value)).hexdigest()


def read_json_file(path, limit=131072):
    if path.is_symlink() or not path.is_file():
        raise CorruptBatch("missing or indirect evidence file")
    with path.open("rb") as source:
        data = source.read(limit + 1)
    if len(data) > limit:
        raise CorruptBatch("oversized evidence file")
    return load_json(data.decode("utf-8"))


def slot_name(req, row, model):
    if row == "council-seat":
        return "seat-%02d" % (req["seats"].index(model) + 1)
    if row == "council-synthesis" and model == req["synthesizer"]:
        return "synthesis"
    raise CorruptBatch("unexpected stage")


def assemble(root, req):
    """Use only the private batch directory selected by the approving host.

    The host stores the stage, route and hash of its exact inputs outside the
    model response. Accepted native results are verified again here. If the
    evidence changed since the host used it, reject the batch, not just a seat.
    """
    root = Path(root)
    if not root.is_absolute() or root.is_symlink() or str(UUID(root.name)) != root.name:
        raise CorruptBatch("invalid batch directory")
    review = read_json_file(root / "review.json")
    if review["version"] != 1 or review["request"] != req:
        raise CorruptBatch("request differs from batch review")
    policy = read_json_file(root / "policy.json")
    if digest(policy) != review["policySha256"]:
        raise CorruptBatch("scope policy differs from batch review")
    excluded = review.get("excluded", [])
    validate_request(req, policy, excluded)
    stages = root / "stages"
    if stages.is_symlink() or not stages.is_dir():
        raise CorruptBatch("invalid stages directory")

    def lookup(row, model, inputs):
        slot = slot_name(req, row, model)
        directory = stages / slot
        runtime = directory / "runtime"
        if directory.is_symlink() or runtime.is_symlink():
            raise CorruptBatch("indirect stage directory")
        record = read_json_file(directory / "receipt.json")
        run_id = f"{root.name}-{slot}"
        try:
            fields(record, ["version", "row", "modelId", "runId", "inputsSha256", "status", "reference"])
            if (record["version"], record["row"], record["modelId"], record["runId"], record["inputsSha256"]) != (
                    1, row, model, run_id, digest(inputs)):
                raise CorruptBatch("stage identity, model or inputs differ")
            if record["status"] != "answered":
                if record["reference"] is not None:
                    raise CorruptBatch("failed stage has an accepted result")
                failure = SeatFailure(record["status"])
            else:
                value = verified_value(runtime, run_id, record["reference"])
                return validate_answer(value, row == "council-synthesis")
        except (Invalid, SeatFailure, ValueError, KeyError, TypeError) as err:
            raise CorruptBatch("accepted receipt could not be verified") from err
        raise failure

    result = coordinate(req, policy, lookup, excluded)
    expected = {slot_name(req, "council-seat", model) for model in req["seats"]}
    if result["valid"] >= 2:
        expected.add("synthesis")
    if {child.name for child in stages.iterdir()} != expected:
        raise CorruptBatch("stage set differs from approved quorum rule")
    return result
