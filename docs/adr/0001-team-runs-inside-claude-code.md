# The Team runs entirely inside Claude Code; Hermes is deferred

Every agent of the Team is a Claude Code session on the user's own Claude plan, not a Hermes Agent persona. Hermes already ships Souls, chat between agents, Discord group chat and voice. But Anthropic's terms bar a third-party tool from using a Claude subscription login, which leaves Hermes two options: an API key, which the user won't pay for, or a free local model, which is too weak for the Souls and would be fighting for the RAM of a 48 GB Mac. Keeping everything in Claude Code costs nothing beyond the plan and runs Claude on every role. In exchange, the Team has to be put together from Claude Code's own pieces (agent files, per-agent memory, messaging between sessions), and voice output has to be added separately.

## Considered options

- Hermes running on Claude through an API key. Rejected: the user won't add spend.
- Hermes running on a free local model, with Claude only through `claude -p`. Rejected: the Souls would be weak, and the model competes for the Mac's RAM.

Hermes is worth revisiting if its voice meetings turn out to be needed and an API budget becomes acceptable. See `docs/research/claude-agent-team-capabilities.md`.
