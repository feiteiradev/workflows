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
| `/team:start` starts the PM and the Advisor once each, and a message from the PM reaches the Advisor | `pilot/spec-side-check.sh ~/Documents/dev/f1rm` (stops the Team when done) |
| During an interview the user sees questions from both, the Advisor's marked `[Advisor]` | Manual: `claude attach pm`, bring a small idea, and check `[Advisor]` questions appear |
| The interview ends in a Spec issue labelled `spec` and `needs-triage`, not `ready-for-agent` | Manual: finish that interview with `/to-spec`, then `gh issue view <n> --json labels` |
| Two Engineer sessions in different worktrees share one Memory, and Memory never shows up as a change git could commit | `pilot/memory-check.sh ~/Documents/dev/f1rm` |
| `/team:start` sets up the Knowledge base: CLAUDE.md imports the glossary, the context file and the ADR index without losing its own content, everything it loads is under 200 lines, the ADR index lists every ADR, and a re-run changes nothing | `pilot/kb-check.sh ~/Documents/dev/f1rm` |
| An Engineer answers a past decision from the Knowledge base without asking the user, and records a decision made in chat as an ADR (with its index line), a glossary term or a context-file line before its session ends | `pilot/kb-agent-check.sh ~/Documents/dev/f1rm "On 2026-10-19 f1rm raised its machine-wide cap on working background sessions from 6 to what? Answer with the number." 30 --model haiku` |
| An approved Spec with no screens becomes sub-issue Tickets labelled `ready-for-agent`, joined by native blocked-by links, at the PM's loop check with no prompt naming the Spec; a Spec still `needs-triage` and an approved Spec that changes screens get none | `pilot/tickets-check.sh ~/Documents/dev/f1rm --model haiku` (closes its throwaway issues as `wontfix`) |
| Each Ticket is small enough for a pull request of about 200 lines, excluding tests and lockfiles | Manual: read the Tickets that check made before they close, or a real Spec's |
| Engineers pick up the new Tickets | Pending #4 (the Engineers' loop) |
| A stuck Ticket gets one comment @mentioning the user, from the machine account | Pending #2 (the machine account): the PM's loop check posts it today as whoever `gh` is logged in as |

Pass `--model haiku` to any script for a cheap run, and `--plugin-dir <checkout>` to test a branch other than the installed one. `restart-check.sh` leaves `eng-1` running. The two Knowledge base checks work on a throwaway clone and never touch the project.
