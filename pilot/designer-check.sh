#!/bin/sh
# Pilot check: the Designer's loop check takes an approved Spec that changes screens, and not one with no
# screens; posts 20 Variant screenshots on it that render, @mentioning the owner; then, after the user picks 3
# and then 1 in its chat, records each pick on the Spec and posts 3 refined Variants in between; after the pick
# of 1, @mentions the owner on the Spec to open the project's Penpot file. Never touches Penpot.
# Placeholder PNGs stand in for the design skills, so the check is cheap.
# Creates throwaway issues and design/spec-<n> branches on the project's repo; closes the issues as wontfix
# and deletes the branches when done.
# Usage: pilot/designer-check.sh <project-dir> [extra claude args, e.g. --model haiku]
set -eu
plugin=$(cd "$(dirname "$0")/.." && pwd)
project=$(cd "${1:?usage: designer-check.sh <project-dir> [claude args]}" && pwd); shift
cd "$project"
repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner)
owner=$(gh repo view --json owner --jq .owner.login)
fail() { echo "FAIL: $*"; exit 1; }
made="" shots=$(mktemp -d)
cleanup() {
  for n in $made; do
    gh issue edit "$n" --add-label wontfix >/dev/null 2>&1 || true
    gh issue close "$n" --reason "not planned" >/dev/null 2>&1 || true
    git worktree remove --force ".claude/worktrees/design-$n" >/dev/null 2>&1 || true
    git branch -D "design/spec-$n" >/dev/null 2>&1 || true
    gh api -X DELETE "repos/$repo/git/refs/heads/design/spec-$n" >/dev/null 2>&1 || true
  done
  rm -rf "$shots"
}
trap cleanup EXIT; trap "exit 1" INT TERM
spec() { gh issue create --title "$1" --label "$2" --body "$3" | sed 's|.*/||'; }
designer() { p=$1; shift; claude -p --agent team:designer --plugin-dir "$plugin" --settings "$plugin/team-settings.json" \
  --permission-mode auto "$@" "$p Pilot check: don't call the design skills or impeccable. Use the placeholder screenshots in $shots, and never call the Penpot tools (still post the Penpot ping, then stop): v01.png to v20.png are your 20 Variants, r1.png to r3.png your 3 refined ones." < /dev/null >/dev/null; }
bodies() { gh api "repos/$repo/issues/$1/comments" --jq '.[].body'; }
images() { bodies "$1" | grep -o "!\[[^]]*\]([^)]*design/spec-$1/[^)]*)" | wc -l | tr -d ' '; }

python3 - "$shots" <<'EOF'
import struct, sys, zlib
def png(path, rgb):  # a 64x64 solid-colour PNG
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    raw = b"".join(b"\0" + bytes(rgb) * 64 for _ in range(64))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 64, 64, 8, 2, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))
for i in range(1, 21): png(f"{sys.argv[1]}/v{i:02}.png", (i * 12, 80, 200 - i * 8))
for i in range(1, 4): png(f"{sys.argv[1]}/r{i}.png", (40, i * 70, 90))
EOF

gh label create spec --color 5319e7 --description "A Spec for the Team" >/dev/null 2>&1 || true
screens=$(spec "Spec: pilot settings screen ($$)" spec,ready-for-agent "Pilot check, throwaway. Add a new Settings screen to the office UI with a dark-mode toggle.")
plain=$(spec "Spec: pilot hello script ($$)" spec,ready-for-agent "Pilot check, throwaway. No screens change. Add a \`scripts/hello.sh\` that prints hello.")
made="$screens $plain"

designer "You are designer. Run your loop check." "$@"
[ -z "$(bodies "$plain")" ] || fail "the Designer commented on Spec #$plain, which has no screens"
[ "$(images "$screens")" -ge 20 ] || fail "Spec #$screens has $(images "$screens") Variant screenshots, not 20"
bodies "$screens" | grep -q "@$owner" || fail "the Variants comment on #$screens doesn't @mention $owner"
[ -z "$(gh api "repos/$repo/issues/$screens/sub_issues" --jq '.[].number')" ] || fail "Spec #$screens got Tickets"
src=$(gh api -H "Accept: application/vnd.github.html+json" "repos/$repo/issues/$screens/comments" --jq '.[0].body_html' |
  grep -o '<img[^>]* src="[^"]*"' | head -1 | sed 's/.* src="//; s/"$//')
case $(curl -sL -o /dev/null -w '%{http_code} %{content_type}' "$src") in
  "200 image/png"*) ;; *) fail "the first screenshot on #$screens doesn't render ($src)" ;; esac

designer "The user, in your chat: for Spec #$screens I pick Variants 3, 7 and 12." "$@"
bodies "$screens" | grep -Eq "Picked:.*3.*7.*12" || fail "the pick of 3 wasn't recorded on #$screens"
[ "$(images "$screens")" -ge 23 ] || fail "3 refined Variants weren't posted on #$screens"

designer "The user, in your chat: for Spec #$screens I pick refined Variant 2." "$@"
[ "$(bodies "$screens" | grep -c "Picked:")" -ge 2 ] || fail "the pick of 1 wasn't recorded on #$screens"
gh api "repos/$repo/issues/$screens/comments" --jq '.[-1].body' | grep -q "@$owner" &&
  gh api "repos/$repo/issues/$screens/comments" --jq '.[-1].body' | grep -qi penpot ||
  fail "after the pick of 1, the Designer didn't @mention $owner on #$screens to open the Penpot file"
echo "PASS designer-check (Spec #$screens: $(images "$screens") screenshots, picks recorded, Penpot ping posted; #$plain untouched)"
