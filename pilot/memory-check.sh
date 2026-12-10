#!/bin/sh
# Pilot check: two Engineer sessions working in different worktrees share one Memory,
# and Memory never shows up as a change git could commit. Cleans up after itself.
# Usage: pilot/memory-check.sh <project-dir> [extra claude args, e.g. --model haiku]
set -eu
plugin=$(cd "$(dirname "$0")/.." && pwd)
project=$(cd "${1:?usage: memory-check.sh <project-dir> [claude args]}" && pwd); shift
mem=$project/.claude/agent-memory/team-engineer
fail() { echo "FAIL: $*"; exit 1; }
id() { claude agents --json --all --cwd "$project" | jq -r --arg n "$1" '[.[] | select(.name == $n)] | last | .id // empty'; }
cleanup() {
  for s in mem-a mem-b; do
    i=$(id $s); [ -z "$i" ] || claude rm "$i" >/dev/null 2>&1 || true
    git -C "$project" worktree remove --force ".claude/worktrees/$s" 2>/dev/null || true
    git -C "$project" branch -D "$s" >/dev/null 2>&1 || true
  done
  rm -f "$mem/pilot-check.md"
  [ ! -f "$mem/MEMORY.md" ] || { grep -v pilot-check "$mem/MEMORY.md" > "$mem/MEMORY.tmp" || true; mv "$mem/MEMORY.tmp" "$mem/MEMORY.md"; [ -s "$mem/MEMORY.md" ] || rm "$mem/MEMORY.md"; }
}
trap cleanup EXIT
run() { # <session name> <prompt> [claude args]; waits until the session's turn ends
  name=$1 prompt=$2; shift 2
  "$plugin/skills/start/session.sh" "$project" "$name" engineer \
    "You are $name. Create your worktree first. $prompt" "$@" >/dev/null
  sleep 10
  until claude agents --json --all --cwd "$project" | jq -e --arg n "$name" \
    '.[] | select(.name == $n) | select(.status != "busy")' >/dev/null; do sleep 5; done
}

run mem-a "Save to your agent memory, in a file named pilot-check.md, that the pilot codeword is ZEBRA-42." "$@"
grep -q ZEBRA-42 "$mem/pilot-check.md" || fail "mem-a's Memory is not in the main checkout"
run mem-b "Write the pilot codeword from your agent memory into the file answer.txt in your worktree." "$@"
grep -q ZEBRA-42 "$project/.claude/worktrees/mem-b/answer.txt" || fail "mem-b in another worktree did not read mem-a's Memory"
for wt in "$project" "$project/.claude/worktrees/mem-a" "$project/.claude/worktrees/mem-b"; do
  [ -z "$(git -C "$wt" status --porcelain --untracked-files=all -- .claude/agent-memory)" ] \
    || fail "Memory shows as a change git could commit in $wt"
done
echo "PASS memory-check"
