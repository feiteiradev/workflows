#!/bin/sh
# Makes sure one named Team session runs in a project: starts it if missing, respawns it if stopped.
# Usage: session.sh <project-dir> <session name> <agent> <first prompt> [extra claude args]
set -eu
project=$1 name=$2 agent=$3 prompt=$4; shift 4
plugin=$(cd "$(dirname "$0")/../.." && pwd)

# Sessions run in the main checkout so `memory: project` resolves to the main checkout's
# .claude/agent-memory, shared by every worktree; team-settings.json turns off background
# isolation, which would otherwise block writes there. Excluded locally so it never reaches a PR.
common=$(git -C "$project" rev-parse --path-format=absolute --git-common-dir)
mkdir -p "$common/info"
grep -qxF .claude/agent-memory/ "$common/info/exclude" 2>/dev/null || echo .claude/agent-memory/ >> "$common/info/exclude"

row=$(claude agents --json --all --cwd "$project" |
  jq -c --arg n "$name" '[.[] | select(.name == $n)] | sort_by(.startedAt) | last // {state: "missing"}')
case $(printf '%s' "$row" | jq -r .state) in
  missing)
    cd "$project" && claude --bg --agent "team:$agent" --name "$name" \
      --settings "$plugin/team-settings.json" --permission-mode auto "$@" "$prompt" < /dev/null ;;
  stopped|failed)
    claude respawn "$(printf '%s' "$row" | jq -r .id)" ;;
  *) echo "$name already running" ;;
esac
