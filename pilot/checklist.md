# Pilot checklist

Run after every change to the plugin, on the pilot project `f1rm`. Each Ticket adds its own checks here.

Setup, once: install the plugin into the project at local scope.

```bash
cd ~/Documents/dev/f1rm
claude plugin marketplace add ~/Documents/dev/workflows --scope local
claude plugin install team@feiteiradev-workflows --scope local
```

## Checks

| Check | How |
|---|---|
| Re-running `/team:start` creates no duplicate sessions, and brings a stopped Engineer back | `pilot/restart-check.sh ~/Documents/dev/f1rm` |
| `/team:start` starts the PM, the Advisor and the Designer once each, and a message from the PM reaches the Advisor | `pilot/spec-side-check.sh ~/Documents/dev/f1rm` (stops the Team when done) |
| During an interview the user sees questions from both, the Advisor's marked `[Advisor]` | Manual: `claude attach pm`, bring a small idea, and check `[Advisor]` questions appear |
| The interview ends in a Spec issue labelled `spec` and `needs-triage`, not `ready-for-agent` | Manual: finish that interview with `/to-spec`, then `gh issue view <n> --json labels` |
| Two Engineer sessions in different worktrees share one Memory, and Memory never shows up as a change git could commit | `pilot/memory-check.sh ~/Documents/dev/f1rm` |
| `/team:start` sets up the Knowledge base: CLAUDE.md imports the glossary, the context file and the ADR index without losing its own content, everything it loads is under 200 lines, the ADR index lists every ADR, and a re-run changes nothing | `pilot/kb-check.sh ~/Documents/dev/f1rm` |
| An Engineer answers a past decision from the Knowledge base without asking the user, and records a decision made in chat as an ADR (with its index line), a glossary term or a context-file line before its session ends | `pilot/kb-agent-check.sh ~/Documents/dev/f1rm "On 2026-10-19 f1rm raised its machine-wide cap on working background sessions from 6 to what? Answer with the number." 30 --model haiku` |
| An approved Spec with no screens becomes sub-issue Tickets labelled `ready-for-agent`, joined by native blocked-by links, at the PM's loop check with no prompt naming the Spec; a Spec still `needs-triage` and an approved Spec that changes screens get none | `pilot/tickets-check.sh ~/Documents/dev/f1rm --model haiku` (closes its throwaway issues as `wontfix`) |
| Each Ticket is small enough for a pull request of about 200 lines, excluding tests and lockfiles | Manual: read the Tickets that check made before they close, or a real Spec's |
| The Designer's loop check takes an approved Spec that changes screens and not one with no screens, posts 20 Variant screenshots on it that render, @mentioning the owner, and makes no Tickets; a pick of 3 in its chat is recorded as a `Picked:` comment and 3 refined Variants are posted; a pick of 1 is recorded, then the owner is @mentioned on the Spec to open the Penpot file | `pilot/designer-check.sh ~/Documents/dev/f1rm --model haiku` (placeholder PNGs stand in for the design skills; closes its issues as `wontfix` and deletes its `design/spec-<n>` branches) |
| Real Variants: the Designer uses design-taste-frontend for a website and imagegen-frontend-mobile for app screens, has impeccable audit their UX, and the 20 are real different directions | Manual: approve a real screens Spec, wait for the loop, read the Spec on your phone |
| You pick 3, then 1, in the Designer's chat | Manual: `claude attach designer`, pick, and check the `Picked:` comments and the 3 refined Variants on the Spec |
| Once you open the Penpot file and say so, it gets a `Variants · Spec #<n>` page with all 23 screenshots you saw, and the Spec gets the Penpot link | Manual: open the project's Penpot file with the MCP plugin connected, tell the Designer, and check the page and the link comment |
| The file's `Design · Spec #<n>` page holds the chosen design as editable boards: real text, flex layout, a `spec-<n>` token set applied to the shapes, not a flat image | Manual: in that file, click into the boards and check the layers, the Layout panel and the Tokens panel |
| A screens Spec with a picked design gets no Tickets at the PM's loop check until the user approves the Prototype in the Designer's chat, which the Designer records as `Approved: Prototype`; the PM then makes Tickets that link to the design (the Penpot link, else the `design/spec-<n>` branch) and deletes the `prototype/spec-<n>` branch | `pilot/prototype-check.sh ~/Documents/dev/f1rm --model haiku` (a copied ref stands in for the Prototype; closes its issues as `wontfix` and deletes its branches) |
| You can click through the Prototype: after your final pick, the Designer builds it with the prototype skill and comments on the Spec with the one command that runs it | Manual: pick 1 in the Designer's chat, run that command, click through every screen, then approve it in the chat |
| Engineers pick up the new Tickets | Pending #4 (the Engineers' loop) |
| A stuck Ticket gets one comment @mentioning the user, and Variants ready pings the user, from the machine account | Pending #2 (the machine account): the PM and the Designer post as whoever `gh` is logged in as, and GitHub doesn't notify you of your own @mention |

Pass `--model haiku` to any script for a cheap run, and `--plugin-dir <checkout>` to test a branch other than the installed one. `restart-check.sh` leaves `eng-1` running. The two Knowledge base checks work on a throwaway clone and never touch the project.
