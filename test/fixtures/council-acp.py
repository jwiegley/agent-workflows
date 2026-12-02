#!/usr/bin/env python3
"""Offline, one-answer ACP fixture. No SDK, subprocess, network or tool calls."""
import json
import os
from pathlib import Path
import sys


def send(**fields):
    print(json.dumps({"jsonrpc": "2.0", **fields}, separators=(",", ":")), flush=True)


def main():
    expected = os.environ.get("WF_COUNCIL_EXPECT_MODEL", "fixture/no-model")
    selected = False
    used = False
    session = "fixture"
    options = [{"id": "model", "category": "model", "name": "Model", "type": "select",
                "currentValue": expected, "options": [{"name": expected, "value": expected}]}]
    for line in sys.stdin:
        msg = json.loads(line)
        if "id" not in msg:
            continue
        rid, method, p = msg["id"], msg["method"], msg.get("params", {})
        if method == "initialize":
            value = {"protocolVersion": 1, "agentCapabilities": {"loadSession": False},
                     "agentInfo": {"name": "scoped-council-fixture", "version": "1"}, "authMethods": []}
        elif method == "session/new":
            value = {"sessionId": session, "configOptions": options}
        elif method == "session/set_config_option" and p.get("sessionId") == session and p.get("configId") == "model" and p.get("value") == expected:
            selected = True
            value = {"configOptions": options}
        elif method == "session/prompt" and p.get("sessionId") == session and selected and not used:
            used = True
            entry = json.loads(Path(os.environ["WF_COUNCIL_CASE"]).read_text(encoding="utf-8"))
            with Path("fixture-observed.json").open("x", encoding="utf-8") as log:
                json.dump({"model": expected, "prompt": p["prompt"]}, log)
            if "reply" in entry or "raw" in entry:
                answer = entry["raw"] if "raw" in entry else json.dumps(entry["reply"], ensure_ascii=False)
                send(method="session/update", params={"sessionId": session, "update": {
                    "sessionUpdate": "agent_message_chunk", "content": {"type": "text", "text": answer}}})
                value = {"stopReason": "end_turn"}
            else:
                send(id=rid, error={"code": -32000, "message": "fixture refused"})
                continue
        else:
            send(id=rid, error={"code": -32602, "message": "unselected, repeated or unsupported request"})
            continue
        send(id=rid, result=value)


if __name__ == "__main__":
    main()
