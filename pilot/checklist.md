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

Pass `--model haiku` to any script for a cheap run, and `--plugin-dir <checkout>` to test a branch other than the installed one. `restart-check.sh` leaves `eng-1` running.
