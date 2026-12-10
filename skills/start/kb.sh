#!/bin/sh
# Sets up a project's Knowledge base: the glossary, the context file and the ADR index, imported by
# the project's CLAUDE.md with the rule every agent follows. Only adds what is missing; safe to re-run.
# Usage: kb.sh <project-dir>
set -eu
cd "${1:?usage: kb.sh <project-dir>}"
mkdir -p docs/adr

[ -f GLOSSARY.md ] || printf '# Glossary\n' > GLOSSARY.md
[ -f docs/context.md ] || printf '%s\n' '# Project context' '' \
  'TODO: what this project is, who it is for and its current state, in under 20 lines.' > docs/context.md
[ -f docs/adr/README.md ] || printf '# ADR index\n\nOne line per decision in this folder.\n\n' > docs/adr/README.md
for adr in docs/adr/[0-9]*.md; do # catches ADRs added without their index line
  [ -e "$adr" ] || continue
  f=$(basename "$adr")
  grep -qF "($f)" docs/adr/README.md || echo "- [$(sed -n '1s/^# *//p' "$adr")]($f)" >> docs/adr/README.md
done

grep -qxF '## Knowledge base' CLAUDE.md 2>/dev/null || cat >> CLAUDE.md <<'EOF'

## Knowledge base

@GLOSSARY.md
@docs/context.md
@docs/adr/README.md

- Look things up in the Knowledge base before asking the user: the files above, the full ADRs in `docs/adr/`, the rest of `docs/`, and the Specs, Tickets and pull requests on GitHub (`gh search issues`, `gh issue view`).
- When a decision is made in chat, record it straight away, before you go on, and as well as in your Memory: an ADR in `docs/adr/` for a decision with trade-offs, a term in `GLOSSARY.md` for vocabulary, or a line in `docs/context.md` for a fact about the project. If you must not edit the main checkout, record it in your own worktree and commit it there.
- When you add an ADR, add its line to `docs/adr/README.md` in the same change.
- Keep what these files load small: the context file under 20 lines, one line per ADR in the index.
EOF
echo "Knowledge base set up: commit CLAUDE.md, GLOSSARY.md, docs/context.md and docs/adr/ if they changed."
