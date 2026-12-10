#!/bin/sh
# Starts the Team sessions missing from a project; safe to re-run.
# Usage: start.sh <project-dir> [extra claude args]
set -eu
here=$(dirname "$0")
project=$(cd "${1:?usage: start.sh <project-dir> [claude args]}" && pwd); shift

"$here/kb.sh" "$project"
# The PM and the Advisor wait for the user and for messages; the self-paced loop keeps their
# sessions from being stopped after about an hour idle.
for role in pm advisor; do
  "$here/session.sh" "$project" $role $role "/loop You are $role. Nothing to check yet: end this iteration quietly and wait as long as the loop allows." "$@"
done
"$here/session.sh" "$project" eng-1 engineer "You are eng-1. Wait for instructions." "$@"
