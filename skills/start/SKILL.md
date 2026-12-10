---
name: start
description: Start the Team in this project. Starts only the sessions that are missing, so it is safe to re-run after a reboot or crash.
disable-model-invocation: true
---
Run this and show the user its output:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/start/start.sh" "${CLAUDE_PROJECT_DIR}"
```

If `docs/context.md` still starts its text with `TODO:`, replace that line with what this project is, who it is for and its current state, from the README and the repo, in under 20 lines.
