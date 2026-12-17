#!/usr/bin/env bash
# Runs quick verify when the agent stops; prints the gate result for the team member.
cd "$(dirname "$0")/../.." || exit 0
if bash scripts/verify.sh quick > .verify/stop-hook.log 2>&1; then
  echo "✅ Quick verify passed"
else
  echo "**PHASE FAILED VERIFY — SEND THIS SCREENSHOT TO JJ**"
  tail -n 25 .verify/stop-hook.log
fi
exit 0
