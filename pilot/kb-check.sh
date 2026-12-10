#!/bin/sh
# Pilot check: setting up the Knowledge base in a project (run by /team:start) imports the glossary,
# the context file and the ADR index into CLAUDE.md, keeps the project's own CLAUDE.md content,
# loads under 200 lines, lists every ADR in the index, and changes nothing on a second run.
# Works on a throwaway clone, so the project itself is never touched.
# Usage: pilot/kb-check.sh <project-dir>
set -eu
plugin=$(cd "$(dirname "$0")/.." && pwd)
src=$(cd "${1:?usage: kb-check.sh <project-dir>}" && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
p=$tmp/project
git clone -q "$src" "$p"
fail() { echo "FAIL: $*"; exit 1; }

before=$(cat "$p/CLAUDE.md" 2>/dev/null || true)
"$plugin/skills/start/kb.sh" "$p" >/dev/null
case $(cat "$p/CLAUDE.md") in "$before"*) ;; *) fail "the project's own CLAUDE.md content changed";; esac
for f in GLOSSARY.md docs/context.md docs/adr/README.md; do
  grep -qxF "@$f" "$p/CLAUDE.md" || fail "CLAUDE.md does not import $f"
  [ -f "$p/$f" ] || fail "$f missing"
done
grep -q 'before asking the user' "$p/CLAUDE.md" || fail "CLAUDE.md lacks the Knowledge base rule"

loaded=$(cat "$p/CLAUDE.md" $(sed -n 's/^@//p' "$p/CLAUDE.md" | sed "s|^|$p/|") | wc -l | tr -d " ")
[ "$loaded" -lt 200 ] || fail "every session loads $loaded lines, not under 200"

for adr in "$p"/docs/adr/[0-9]*.md; do
  [ -e "$adr" ] || continue
  grep -qF "($(basename "$adr"))" "$p/docs/adr/README.md" || fail "ADR index lacks $(basename "$adr")"
done

git -C "$p" add -A && git -C "$p" -c user.name=t -c user.email=t@t commit -qm kb
"$plugin/skills/start/kb.sh" "$p" >/dev/null
[ -z "$(git -C "$p" status --porcelain)" ] || fail "a second run changed files"
echo "PASS kb-check ($loaded lines loaded)"
