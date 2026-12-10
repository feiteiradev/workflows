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
| Two Engineer sessions in different worktrees share one Memory, and Memory never shows up as a change git could commit | `pilot/memory-check.sh ~/Documents/dev/f1rm` |

Pass `--model haiku` to either script for a cheap run. `restart-check.sh` leaves `eng-1` running.
