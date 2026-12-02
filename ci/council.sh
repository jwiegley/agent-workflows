#!/usr/bin/env bash
# Explicit offline council gate. Every provider and credential is synthetic.
set -euo pipefail
cd "$(dirname "$0")/.."
W=$PWD
: "${COUNCIL_TEST_AGENT_CAT:?absolute agent-cat worktree required}"
: "${COUNCIL_TEST_NODE:?absolute Node executable required}"
: "${COUNCIL_TEST_PI_PACKAGE:?absolute pinned Pi package required}"
: "${COUNCIL_TEST_CLAUDE_PROVIDER:?absolute pinned Claude provider required}"
: "${WF_COUNCIL_TEST_WF:?absolute built wf executable required}"
for path in "$COUNCIL_TEST_AGENT_CAT" "$COUNCIL_TEST_NODE" "$COUNCIL_TEST_PI_PACKAGE" "$COUNCIL_TEST_CLAUDE_PROVIDER" "$WF_COUNCIL_TEST_WF"; do
  case "$path" in /*) ;; *) echo 'ci/council: absolute paths required' >&2; exit 1 ;; esac
done
T=$(mktemp -d "${TMPDIR:-/tmp}/ci-council.XXXXXXXX")
trap 'rm -rf "$T"' EXIT
mkdir "$T/home" "$T/config"
common=(env -i "PATH=$PATH" "HOME=$T/home" "XDG_CONFIG_HOME=$T/config" LANG=en_US.UTF-8 PYTHONDONTWRITEBYTECODE=1
  "COUNCIL_TEST_AGENT_CAT=$COUNCIL_TEST_AGENT_CAT" "COUNCIL_TEST_NODE=$COUNCIL_TEST_NODE"
  "COUNCIL_TEST_PI_PACKAGE=$COUNCIL_TEST_PI_PACKAGE" "COUNCIL_TEST_PI_CLI=$COUNCIL_TEST_PI_PACKAGE/dist/cli.js"
  "COUNCIL_TEST_CLAUDE_PROVIDER=$COUNCIL_TEST_CLAUDE_PROVIDER"
  "COUNCIL_TEST_FAUX_EXTENSION=$COUNCIL_TEST_AGENT_CAT/ext-pi/test/fixtures/faux-model.ts"
  "WF_COUNCIL_TEST_WF=$WF_COUNCIL_TEST_WF" "WF_COUNCIL_RUNNER=$WF_COUNCIL_TEST_WF"
  "AGENT_CAT_COUNCIL_BATCH=$W/tools/wf-council-batch")
"${common[@]}" python3 -B -m unittest discover -s test -p '*council*_test.py'
cd "$COUNCIL_TEST_AGENT_CAT/ext-pi"
"${common[@]}" "$COUNCIL_TEST_NODE" --test test/council-model-contract.mjs
"${common[@]}" "$COUNCIL_TEST_NODE" test/council-model-runtime.mjs
"${common[@]}" "$COUNCIL_TEST_NODE" test/council-readonly-auth.mjs
for mode in normal hold signal eof; do
  case "$mode" in
    normal) option=() ;; hold) option=(COUNCIL_TEST_HOLD=1) ;;
    signal) option=(COUNCIL_TEST_SIGNAL=1) ;; eof) option=(COUNCIL_TEST_EOF=1) ;;
  esac
  "${common[@]}" "${option[@]}" "$COUNCIL_TEST_NODE" test/council-acp-contract.mjs
done
for mode in normal model limit tools repeat hold eof cancel echo-header echo-env; do
  case "$mode" in
    normal) option=() ;; model|limit|tools) option=("COUNCIL_TEST_CLAUDE_BAD=$mode") ;;
    repeat) option=(COUNCIL_TEST_CLAUDE_REPEAT=1) ;; hold) option=(COUNCIL_TEST_CLAUDE_HOLD=1) ;;
    eof) option=(COUNCIL_TEST_CLAUDE_EOF=1) ;; cancel) option=(COUNCIL_TEST_CLAUDE_CANCEL=1) ;;
    echo-header) option=(COUNCIL_TEST_CLAUDE_ECHO=header) ;; echo-env) option=(COUNCIL_TEST_CLAUDE_ECHO=env) ;;
  esac
  "${common[@]}" "${option[@]}" "$COUNCIL_TEST_NODE" test/council-claude-contract.mjs
done
for fixture in council-rpc.py council-bounded-rpc.py council-bounded-delivery-rpc.py; do
  "${common[@]}" python3 -B "test/$fixture"
done
printf 'ci/council: all offline council gates passed\n'
