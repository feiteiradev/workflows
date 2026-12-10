#!/bin/sh
# Pilot check: with the Knowledge base set up, an Engineer answers a past decision from it without
# asking the user, and records a decision made in chat as an ADR (with its index line), a glossary
# term or a context-file line before its session ends.
# Works on a throwaway clone with no remote, so the project itself is never touched.
# Usage: pilot/kb-agent-check.sh <project-dir> <question> <expected text in the answer> [claude args, e.g. --model haiku]
set -eu
plugin=$(cd "$(dirname "$0")/.." && pwd)
src=$(cd "${1:?usage: kb-agent-check.sh <project-dir> <question> <expected> [claude args]}" && pwd)
question=$2 expected=$3; shift 3
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
p=$tmp/project
git clone -q "$src" "$p" && git -C "$p" remote remove origin
"$plugin/skills/start/kb.sh" "$p" >/dev/null
git -C "$p" add -A && git -C "$p" -c user.name=t -c user.email=t@t commit -qm kb
fail() { echo "FAIL: $*"; exit 1; }
ask() { (cd "$p" && claude -p --plugin-dir "$plugin" --agent team:engineer \
  --settings "$plugin/team-settings.json" --permission-mode auto "$@" < /dev/null); } # as /team:start runs it

answer=$(ask "$@" "You are eng-1. $question")
printf '%s' "$answer" | grep -qiF "$expected" || fail "answer lacks '$expected': $answer"

reply=$(ask "$@" "You are eng-1. The user and you just decided in chat: every pull request title starts with the Ticket number, like '#12 Add login'. Nothing else to do.")
hits=$(grep -rlis 'ticket number' --include='*.md' "$p" | grep -E '/(GLOSSARY\.md|docs/context\.md|docs/adr/[^/]*\.md)$' || true)
[ -n "$hits" ] || fail "the chat decision was not recorded in the Knowledge base: $reply"
for adr in $(printf '%s\n' "$hits" | grep '/docs/adr/[0-9]' || true); do
  grep -qF "($(basename "$adr"))" "$(dirname "$adr")/README.md" || fail "$adr has no line in its ADR index"
done
echo "PASS kb-agent-check, recorded in: $(printf '%s\n' "$hits" | sed "s|$p/||" | tr '\n' ' ')"
