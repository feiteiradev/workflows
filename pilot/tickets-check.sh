#!/bin/sh
# Pilot check: the PM's loop check turns an approved Spec with no screens into Tickets without being
# prompted (sub-issues labelled ready-for-agent, with a native blocked-by link), and leaves alone a Spec
# the user hasn't approved and an approved Spec that changes screens (the Designer's).
# Creates throwaway issues on the project's GitHub repo, and closes them as wontfix when done.
# Usage: pilot/tickets-check.sh <project-dir> [extra claude args, e.g. --model haiku]
set -eu
plugin=$(cd "$(dirname "$0")/.." && pwd)
project=$(cd "${1:?usage: tickets-check.sh <project-dir> [claude args]}" && pwd); shift
cd "$project"
repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner)
fail() { echo "FAIL: $*"; exit 1; }
made=""
cleanup() {
  for n in $made $(for s in $made; do subs "$s"; done); do
    gh issue edit "$n" --add-label wontfix >/dev/null 2>&1 || true
    gh issue close "$n" --reason "not planned" >/dev/null 2>&1 || true
  done
}
trap cleanup EXIT; trap "exit 1" INT TERM
subs() { gh api "repos/$repo/issues/$1/sub_issues" --jq '.[].number'; }
spec() { # <title> <labels> <body>; prints the new issue's number
  gh issue create --title "$1" --label "$2" --body "$3" | sed 's|.*/||'; }
loop_check() { claude -p --agent team:pm --plugin-dir "$plugin" --settings "$plugin/team-settings.json" \
  --permission-mode auto "$@" "You are pm. Run your loop check." < /dev/null >/dev/null; } # as start.sh's /loop runs it

gh label create spec --color 5319e7 --description "A Spec for the Team" >/dev/null 2>&1 || true
body="Pilot check, throwaway. No screens change. Add a \`scripts/hello.sh\` that prints hello, then a second,
separate change adding a \`bun run hello\` package script that runs it (it needs the first change)."
plain=$(spec "Spec: pilot hello script ($$)" spec,needs-triage "$body")
screens=$(spec "Spec: pilot settings screen ($$)" spec,ready-for-agent "Pilot check, throwaway. Add a new Settings screen to the office UI with a dark-mode toggle.")
made="$plain $screens"

loop_check "$@"
[ -z "$(subs "$plain")" ] || fail "a Spec the user hasn't approved got Tickets"
[ -z "$(subs "$screens")" ] || fail "a Spec that changes screens got Tickets instead of waiting for the Designer"

gh issue edit "$plain" --remove-label needs-triage --add-label ready-for-agent >/dev/null
loop_check "$@"
tickets=$(subs "$plain")
[ -n "$tickets" ] || fail "the approved Spec #$plain got no sub-issue Tickets"
edges=0
for t in $tickets; do
  gh issue view "$t" --json labels --jq '.labels[].name' | grep -qx ready-for-agent || fail "Ticket #$t is not labelled ready-for-agent"
  edges=$((edges + $(gh api "repos/$repo/issues/$t" --jq .issue_dependencies_summary.total_blocked_by)))
done
[ "$edges" -gt 0 ] || fail "no Ticket of #$plain has a native blocked-by link"
[ -z "$(subs "$screens")" ] || fail "a Spec that changes screens got Tickets instead of waiting for the Designer"
echo "PASS tickets-check (Spec #$plain became Tickets$(printf ' #%s' $tickets), $edges blocked-by links)"
