#!/bin/sh
# Starts the Team sessions missing from a project; safe to re-run.
# Usage: start.sh <project-dir> [extra claude args]
set -eu
here=$(dirname "$0")
project=$(cd "${1:?usage: start.sh <project-dir> [claude args]}" && pwd); shift

"$here/kb.sh" "$project"
"$here/session.sh" "$project" eng-1 engineer "You are eng-1. Wait for instructions." "$@"
