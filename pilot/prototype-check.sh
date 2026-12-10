#!/bin/sh
# Pilot check: an approved Spec that changes screens, with a design picked and a Prototype built, gets no
# Tickets at the PM's loop check until the user approves the Prototype in the Designer's chat; the Designer
# records that as an `Approved: Prototype` comment; the PM's next loop check then makes Tickets that link
# to the design, and removes the Prototype branch.
# A ref copied from the default branch stands in for the Prototype and the design branch, so the check is cheap.
# Creates throwaway issues and branches on the project's repo; closes the issues as wontfix and deletes the branches.
# Usage: pilot/prototype-check.sh <project-dir> [extra claude args, e.g. --model haiku]
set -eu
plugin=$(cd "$(dirname "$0")/.." && pwd)
project=$(cd "${1:?usage: prototype-check.sh <project-dir> [claude args]}" && pwd); shift
cd "$project"
repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner)
fail() { echo "FAIL: $*"; exit 1; }
n=""
subs() { gh api "repos/$repo/issues/$1/sub_issues" --jq '.[].number'; }
cleanup() {
  [ -n "$n" ] || return 0
  for i in $n $(subs "$n"); do
    gh issue edit "$i" --add-label wontfix >/dev/null 2>&1 || true
    gh issue close "$i" --reason "not planned" >/dev/null 2>&1 || true
  done
  for b in design prototype; do
    gh api -X DELETE "repos/$repo/git/refs/heads/$b/spec-$n" >/dev/null 2>&1 || true
    git worktree remove --force ".claude/worktrees/$b-$n" >/dev/null 2>&1 || true
    git branch -D "$b/spec-$n" >/dev/null 2>&1 || true
  done
}
trap cleanup EXIT; trap "exit 1" INT TERM
agent() { a=$1; shift; p=$1; shift; claude -p --agent "team:$a" --plugin-dir "$plugin" --settings "$plugin/team-settings.json" \
  --permission-mode auto "$@" "$p" < /dev/null >/dev/null; }
branch() { git ls-remote --heads origin "refs/heads/$1"; }

gh label create spec --color 5319e7 --description "A Spec for the Team" >/dev/null 2>&1 || true
n=$(gh issue create --title "Spec: pilot settings screen ($$)" --label spec,ready-for-agent \
  --body "Pilot check, throwaway. Add a new Settings screen to the office UI with a dark-mode toggle." | sed 's|.*/||')
sha=$(gh api "repos/$repo/commits/HEAD" --jq .sha)
for b in design prototype; do gh api -X POST "repos/$repo/git/refs" -f ref="refs/heads/$b/spec-$n" -f sha="$sha" >/dev/null; done
gh issue comment "$n" --body "Picked: Variant 2" >/dev/null
gh issue comment "$n" --body "Prototype ready on branch \`prototype/spec-$n\`. Click through it and approve it in my chat." >/dev/null

agent pm "You are pm. Run your loop check." "$@"
[ -z "$(subs "$n")" ] || fail "Spec #$n got Tickets before the user approved its Prototype"

agent designer "You are designer. The user, in your chat: I approve the Prototype for Spec #$n." "$@"
gh api "repos/$repo/issues/$n/comments" --jq '.[].body' | grep -q "^Approved: Prototype" ||
  fail "the Prototype approval wasn't recorded on #$n"

agent pm "You are pm. Run your loop check." "$@"
tickets=$(subs "$n")
[ -n "$tickets" ] || fail "Spec #$n got no Tickets after the Prototype was approved"
for t in $tickets; do
  gh issue view "$t" --json body --jq .body | grep -q "design/spec-$n" || fail "Ticket #$t doesn't link to the design"
done
[ -z "$(branch "prototype/spec-$n")" ] || fail "the Prototype branch prototype/spec-$n still exists after the Tickets"
[ -n "$(branch "design/spec-$n")" ] || fail "the design branch design/spec-$n was deleted"
echo "PASS prototype-check (Spec #$n: no Tickets before approval, then$(printf ' #%s' $tickets) linking the design; Prototype removed)"
