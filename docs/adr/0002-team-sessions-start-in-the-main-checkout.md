# Team sessions start in the main checkout so Memory is shared across worktrees

Each agent's Memory is Claude Code's `memory: project`, which lives in `.claude/agent-memory/<agent>/` relative to the session's starting directory. Tested on Claude Code 2.1.312, a session started with `-w`, or one that enters a worktree, gets a separate Memory per worktree, and worktree isolation blocks writes to the main checkout's copy. So Team sessions start in the main checkout with background isolation off (`team-settings.json`), and Engineers make their own worktree with `git worktree add` and edit only there. Every session of an agent then reads and writes the main checkout's Memory. The start command adds `.claude/agent-memory/` to the repository's local `.git/info/exclude`, so Memory is never committed and never reaches a pull request.

## Considered options

- Symlinking `.claude/agent-memory` into each worktree (by hook or `worktree.symlinkDirectories`). Rejected: Claude Code treats a linked memory folder as read-only.
- A per-agent `autoMemoryDirectory`. Rejected: a session started with `--agent` gets no auto memory, only the `memory:` field's.
- `memory: user`. Rejected: shared across every project.
