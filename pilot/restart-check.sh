#!/bin/sh
# Pilot check: /team:start creates no duplicate sessions and brings a stopped Engineer back.
# Usage: pilot/restart-check.sh <project-dir> [extra claude args, e.g. --model haiku]
set -eu
plugin=$(cd "$(dirname "$0")/.." && pwd)
project=$(cd "${1:?usage: restart-check.sh <project-dir> [claude args]}" && pwd); shift
fail() { echo "FAIL: $*"; exit 1; }
start() { "$plugin/skills/start/start.sh" "$project" "$@" >/dev/null; }
eng() { claude agents --json --all --cwd "$project" | jq -c '[.[] | select(.name == "eng-1")]'; }

start "$@"
[ "$(eng | jq length)" = 1 ] || fail "first start: expected one eng-1 session"
start "$@"
[ "$(eng | jq length)" = 1 ] || fail "second start: eng-1 was duplicated"

claude stop "$(eng | jq -r '.[0].id')" >/dev/null
start "$@"
[ "$(eng | jq length)" = 1 ] || fail "start after stop: eng-1 was duplicated"
sleep 30 # a respawn can fall over a few seconds later
state=$(eng | jq -r '.[0].state')
case $state in stopped|failed) fail "start after stop: eng-1 is still $state" ;; esac
echo "PASS restart-check"
