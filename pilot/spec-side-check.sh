#!/bin/sh
# Pilot check: /team:start starts the PM, the Advisor and the Designer once each, and a message from the PM reaches the Advisor.
# Stops the Team when done.
# Usage: pilot/spec-side-check.sh <project-dir> [extra claude args, e.g. --model haiku]
set -eu
plugin=$(cd "$(dirname "$0")/.." && pwd)
project=$(cd "${1:?usage: spec-side-check.sh <project-dir> [claude args]}" && pwd); shift
fail() { echo "FAIL: $*"; exit 1; }
rows() { claude agents --json --all --cwd "$project" | jq -c --arg n "$1" '[.[] | select(.name == $n)]'; }
cleanup() { for s in pm advisor designer eng-1; do i=$(rows $s | jq -r '.[0].id // empty'); [ -z "$i" ] || claude stop "$i" >/dev/null 2>&1 || true; done; }
trap cleanup EXIT

"$plugin/skills/start/start.sh" "$project" "$@" >/dev/null
"$plugin/skills/start/start.sh" "$project" "$@" >/dev/null
for s in pm advisor designer; do [ "$(rows $s | jq length)" = 1 ] || fail "expected one $s session after two starts"; done

word=PILOT-$$
cd "$project" && claude -p --settings "$plugin/team-settings.json" --permission-mode auto "$@" \
  "Use the SendMessage tool to send this exact text to the session named pm: Pilot check. Send the Advisor a message containing the word $word, then carry on." >/dev/null
i=0
until claude logs "$(rows advisor | jq -r '.[0].id')" 2>/dev/null | grep -q "$word"; do
  i=$((i + 1)); [ $i -lt 36 ] || fail "the Advisor never got a message from the PM containing $word"; sleep 5
done
echo "PASS spec-side-check"
