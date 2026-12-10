#!/bin/sh
# Starts the Team sessions missing from a project; safe to re-run.
# Usage: start.sh <project-dir> [extra claude args]
set -eu
here=$(dirname "$0")
project=$(cd "${1:?usage: start.sh <project-dir> [claude args]}" && pwd); shift

"$here/kb.sh" "$project"
# A pending loop keeps the PM and the Advisor from being stopped after about an hour idle. The PM's
# loop check turns approved Specs into Tickets (agents/pm.md); a fixed interval, so it never schedules itself.
"$here/session.sh" "$project" pm pm "/loop 10m You are pm. Run your loop check." "$@"
"$here/session.sh" "$project" designer designer "/loop 10m You are designer. Run your loop check." "$@"
"$here/session.sh" "$project" advisor advisor "/loop You are advisor. Nothing to check yet: end this iteration quietly and wait as long as the loop allows." "$@"
"$here/session.sh" "$project" eng-1 engineer "You are eng-1. Wait for instructions." "$@"
