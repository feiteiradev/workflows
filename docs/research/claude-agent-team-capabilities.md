# Claude agent-team capabilities: primary-source research

Researched 2026-12-10. Sources are Anthropic docs (code.claude.com, platform.claude.com, claude.com, support.claude.com), official GitHub repos (anthropics/*, NousResearch/hermes-agent), the Hermes Agent docs, and the vendor docs for the third-party voice frameworks. Claims I could not confirm are marked **UNVERIFIED**. Version numbers are the Claude Code CLI versions the docs give.

Goal under study: a persistent "engineering team" of Claude agents (a PM plus frontend, backend and QA specialists), each with a durable persona, that chat with the user and with each other, and hold voice meetings with the user.

---

## 1. Claude Code multi-agent primitives

### Overview: five ways to run agents in parallel
The docs list subagents, agent view, agent teams, dynamic workflows and Projects. Supporting tools are worktrees, cross-session messaging and `/batch`. https://code.claude.com/docs/en/agents.md

| Approach | Status label in docs | Who coordinates |
|---|---|---|
| Subagents | none (no preview label) | Claude, turn by turn, inside one session |
| Agent view / background sessions | Research preview | You |
| Agent teams | "Experimental and disabled by default" | A lead session |
| Projects (claude.ai/code) | Public beta (Pro, Max, Ultra, Team, Enterprise) | A coordinator conversation that starts cloud "threads" |
| Dynamic workflows | Available on all paid plans | A JS script |

Source: https://code.claude.com/docs/en/agents.md

### Subagents (`.claude/agents/*.md`)
- Frontmatter fields: `name`, `description` (both required), `tools`, `disallowedTools`, `model` (`sonnet`/`opus`/`haiku`/`fable`/full ID/`inherit`), `permissionMode`, `maxTurns`, `autoCompactWindow`, `skills`, `mcpServers`, `hooks`, `memory` (`user`/`project`/`local`), `background`, `omitClaudeMd`, `effort` (`low`…`max`), `isolation: worktree`, `color`, `initialPrompt`, `experimental.cacheTtl`. https://code.claude.com/docs/en/sub-agents.md
- **Per-agent persistent memory**: `memory: user` stores to `~/.claude/agent-memory/<agent-name>/`, `project` to `.claude/agent-memory/<agent-name>/`, and `local` to `.claude/agent-memory-local/<agent-name>/`. The agent's prompt includes the first 200 lines or 25KB of `MEMORY.md`, and Read/Write/Edit are added to its tools. Auto memory must be on. https://code.claude.com/docs/en/sub-agents.md
- **Nesting**: subagents can spawn subagents up to 3 levels deep, set by `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH`. https://code.claude.com/docs/en/sub-agents.md
- **Resume and messaging**: Claude resumes a subagent, with its full history, via `SendMessage` to the agent's ID or name. Subagents that Claude *named* at spawn can also message each other. https://code.claude.com/docs/en/sub-agents.md, https://code.claude.com/docs/en/agent-teams.md
- **Background**: in interactive sessions, subagents spawned from the main conversation run in the background by default. They report through a completion notification. https://code.claude.com/docs/en/sub-agents.md
- **Persistence across sessions**: definitions (files) and `memory` directories persist. Instances do not; each invocation is fresh unless resumed within the same session. Transcripts are kept for `cleanupPeriodDays` (default 30). https://code.claude.com/docs/en/sub-agents.md
- **Run an agent as the whole session**: `claude --agent <name>`, or `"agent": "<name>"` in `.claude/settings.json`. A non-empty agent body *replaces* the default Claude Code system prompt, while CLAUDE.md still loads. https://code.claude.com/docs/en/sub-agents.md
- **Plugin-shipped agents** are named `plugin:agent`. For these, `hooks`, `mcpServers` and `permissionMode` are ignored. https://code.claude.com/docs/en/sub-agents.md

### Agent teams: yes, the feature exists
- **Status**: experimental and disabled by default. Enable with `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1` (env or the `settings.json` `env` block). https://code.claude.com/docs/en/agent-teams.md
- **Architecture**: a team lead (the main session), teammates (separate Claude Code instances, each with its own context), a shared task list, and a mailbox. https://code.claude.com/docs/en/agent-teams.md
- **Messaging**: teammates message each other directly by name. The tool is `SendMessage`; to reach everyone, the sender sends one message per recipient. Messages are delivered automatically, and idle teammates notify the lead. Each mailbox is a JSON file at `~/.claude/teams/{team}/inboxes/{agent}.json`. The user can message any teammate directly: arrow keys and Enter in the agent panel, or split panes in tmux or iTerm2 via `teammateMode`. https://code.claude.com/docs/en/agent-teams.md
- **Shared task list**: tasks are pending, in progress or completed, with dependencies and blocking. Teammates can self-claim tasks, with file locking. The tools are `TaskCreate`, `TaskGet`, `TaskList` and `TaskUpdate`. The list is stored at `~/.claude/tasks/{team}/`. https://code.claude.com/docs/en/agent-teams.md
- **Roles from subagent definitions**: you can spawn a teammate from an agent type. The definition's `tools`, `model`, `effort` and body apply. The body is appended to the system prompt (in-process) or replaces it (split-pane). `skills` are *not* applied. Agents with `memory` get Read/Write/Edit. https://code.claude.com/docs/en/agent-teams.md
- **Quality-gate hooks**: `TeammateIdle`, `TaskCreated`, `TaskCompleted`. https://code.claude.com/docs/en/agent-teams.md
- **Limitations**:
  - The team is scoped to one session ("one team per session… can't share a team across sessions").
  - `/resume` does not restore in-process teammates.
  - There are no nested teams, and the lead is fixed.
  - Teammates are not spawned in `-p` or Agent SDK sessions.
  - Teams don't isolate teammates in worktrees, so you partition files by hand.
  - The team config directory is removed when the lead exits.
  - Token cost scales linearly; the docs suggest 3–5 teammates.

  https://code.claude.com/docs/en/agent-teams.md, https://code.claude.com/docs/en/agents.md
- **Conclusion from the docs**: a team is not a persistent roster. Durable roles live in agent definition files plus `memory` directories; teammate instances last only as long as the session.

### Cross-session messaging (`SendMessage` / `ListAgents`)
- On by default from v2.1.224 (macOS/Linux) and v2.1.234 (Windows). Claude discovers targets with `ListAgents` and sends with `SendMessage`; `/list-agents` (alias `/peers`) shows the targets. You can address a session by name with `@name` (the name comes from `--name` or `/rename`). https://code.claude.com/docs/en/cross-session-messaging.md
- Reach: subagents, teammates, other local sessions (including background sessions and long-running `claude -p` workers), and, through Remote Control, cloud sessions and sessions on other machines. Same-machine delivery uses a Unix socket or named pipe and never passes through Anthropic servers. https://code.claude.com/docs/en/cross-session-messaging.md
- Delivery: the message arrives between tool calls, or starts a new turn if the receiver is idle. It cannot approve permissions. Messages are plain text only, capped at about 1M characters, rate-limited, and queued up to 50. `notify_when_idle` subscriptions expire after 12 hours. The `crossSessionInbound` setting takes `accept`, `hold` or `refuse`. https://code.claude.com/docs/en/cross-session-messaging.md
- Scripts and hooks can post into a session's socket using `CLAUDE_CODE_MESSAGING_SOCKET` and `CLAUDE_CODE_MESSAGING_TOKEN`. https://code.claude.com/docs/en/cross-session-messaging.md
- **This is the native peer-to-peer channel between independently launched, long-lived sessions.** One documented caveat: "two sessions that answer each other slowly enough not to be throttled can exchange thousands of messages without a prompt from you." https://code.claude.com/docs/en/cross-session-messaging.md

### Background sessions / agent view
- **Status**: research preview. Start with `claude agents`, `claude --bg "<prompt>"` or `/bg`. A supervisor process runs the sessions, which survive closing the terminal but **not a reboot**. https://code.claude.com/docs/en/agent-view.md
- After a reboot, sessions show as failed or stopped and can be resumed from their saved conversation. Unattached idle sessions are stopped after about 1 hour unless pinned (Ctrl+T). https://code.claude.com/docs/en/agent-view.md
- Each session auto-isolates into a git worktree under `.claude/worktrees/` before editing. https://code.claude.com/docs/en/agent-view.md

### Worktrees
Worktrees give each parallel session its own checkout. Subagents can use `isolation: worktree`; teams cannot. https://code.claude.com/docs/en/agents.md, https://code.claude.com/docs/en/sub-agents.md

### Dynamic workflows (the Workflow tool)
- A JS script using `agent()`, `pipeline()`, `parallel()` and `phase()` that runs subagents in the background. Saved scripts live in `.claude/workflows/` or `~/.claude/workflows/`, or ship in a plugin. https://code.claude.com/docs/en/workflows.md
- **Limits**:
  - The default is 16 concurrent agents, configurable up to 256.
  - A run is capped at 1,000 `agent()` calls.
  - The user cannot give input mid-run.
  - A run is resumable only within the same session, and does not continue on its own after the session exits.

  https://code.claude.com/docs/en/workflows.md
- Workflows are for batch fan-out, not for a standing team. https://code.claude.com/docs/en/workflows.md

### Answers: persistence and long-term concurrency
- **Do agents persist across sessions?** Definitions and memory do. Instances do not: subagent instances and teammates are per-session. https://code.claude.com/docs/en/sub-agents.md, https://code.claude.com/docs/en/agent-teams.md
- **Can agents run concurrently long-term?** Yes, as separate background or `-p` sessions (survive terminal close, not reboot) or cloud sessions, talking through cross-session messaging. https://code.claude.com/docs/en/agent-view.md, https://code.claude.com/docs/en/cross-session-messaging.md
- **Is there a supported "always-on team" daemon?** No documented feature combines these into a persistent team. **UNVERIFIED** that any undocumented one exists.

---

## 2. Persistence and identity

- **CLAUDE.md**: managed, user (`~/.claude/CLAUDE.md`), project and local scopes. Supports `@path` imports and `.claude/rules/`. AGENTS.md is read from v2.1.277. Target under 200 lines. https://code.claude.com/docs/en/memory.md
- **Auto memory**: Claude writes notes to `~/.claude/projects/<project>/memory/` (a `MEMORY.md` index plus topic files). It is per git repo and shared across worktrees. The first 200 lines or 25KB load each session. On by default; turn off with `autoMemoryEnabled: false` or `CLAUDE_CODE_DISABLE_AUTO_MEMORY`. `autoMemoryDirectory` relocates it. https://code.claude.com/docs/en/memory.md
- **Per-agent memory**: the subagent `memory:` frontmatter (see section 1) gives each role its own `MEMORY.md` that persists across sessions. https://code.claude.com/docs/en/sub-agents.md
- **Output styles**: Markdown files with frontmatter (`name`, `description`, `keep-coding-instructions`, `force-for-plugin`) in `~/.claude/output-styles` or `.claude/output-styles`. They set the main session's "role, tone, and response format". They do **not** apply to non-fork subagents, which run their own system prompt. https://code.claude.com/docs/en/output-styles.md
- **System prompt flags**: `--append-system-prompt`, `--append-system-prompt-file` and `--system-prompt`. https://code.claude.com/docs/en/headless.md
- **Skills**: `SKILL.md` instructions loaded on demand. Subagents preload them through `skills:`, but teammates ignore a definition's `skills`. https://code.claude.com/docs/en/sub-agents.md, https://code.claude.com/docs/en/agent-teams.md
- **Plugins**: one installable unit that can hold skills, agents, hooks, a hooks module ("mod"), MCP servers and output styles (`output-styles/`). It can also hold workflows (`workflows/`) and channel servers (channels are installed as plugins). Install scope is user, project or local; distribution is through a marketplace (`.claude-plugin/marketplace.json`). https://code.claude.com/docs/en/plugins/overview.md, https://code.claude.com/docs/en/output-styles.md, https://code.claude.com/docs/en/workflows.md, https://code.claude.com/docs/en/channels.md
  - Plugin agents lose `hooks`, `mcpServers` and `permissionMode`. https://code.claude.com/docs/en/sub-agents.md
  - Cloud sessions don't load local plugins. https://code.claude.com/docs/en/plugins/overview.md
- **Documented ways to give an agent a durable persona** (the docs present no single "persona" feature):
  - (a) The subagent definition body, applied as the system prompt via `--agent`, or appended (in-process teammate) / replacing (split-pane teammate). https://code.claude.com/docs/en/sub-agents.md, https://code.claude.com/docs/en/agent-teams.md
  - (b) `memory:` for accumulated learnings. https://code.claude.com/docs/en/sub-agents.md
  - (c) An output style for the main session. https://code.claude.com/docs/en/output-styles.md
  - (d) `--append-system-prompt-file` in `-p` runs. https://code.claude.com/docs/en/headless.md
  - (e) Session names (`--name`, `/rename`) as the messaging identity. https://code.claude.com/docs/en/cross-session-messaging.md
- **Managed Agents memory stores** (API side): mounted at `/mnt/memory/<store>/`, with 10,000 memories per store and versioning. https://platform.claude.com/docs/en/managed-agents/memory

---

## 3. Always-on and async operation

| Mechanism | Status | Key facts | Source |
|---|---|---|---|
| Cloud scheduled tasks (formerly "routines"), `/schedule`, claude.ai/code/routines | Research preview | Pro, Max, Ultra, Team, Enterprise. Triggers: schedule (min 1 hour), API POST, GitHub events. Runs as a full cloud session on a fresh clone with connectors. Per-account; not shared. Hourly run caps. | https://code.claude.com/docs/en/routines.md |
| Session `/loop` and `CronCreate`/`CronList`/`CronDelete` | none | Min 1 minute; up to 50 per session; recurring tasks expire after 30 days. Only fire while the session runs. | https://code.claude.com/docs/en/scheduled-tasks.md |
| Desktop scheduled tasks | none | Run on your machine, which must be on; no open session needed. | https://code.claude.com/docs/en/scheduled-tasks.md |
| Cloud sessions (claude.ai/code) / Projects | Projects: public beta | A Project is a coordinator conversation plus parallel cloud threads. Threads share project instructions and memory, each runs on its own branch and opens PRs, and they keep running with your machine off. Threads report to the coordinator. | https://code.claude.com/docs/en/claude-projects.md |
| Remote Control | no preview label found | Drive a *local* session from the web or the Claude mobile app. Pro and up; no API keys. `claude remote-control` server mode with `--spawn worktree` and `--capacity` (default 32). The local process must keep running. | https://code.claude.com/docs/en/remote-control.md |
| Headless `claude -p` | none | json and stream-json output; `--resume <id>` and `--continue` for multi-turn; `--bare`. A `-p` session binds a messaging inbox, so a long-running worker can receive cross-session messages. Agent teams are disabled in `-p`. | https://code.claude.com/docs/en/headless.md, https://code.claude.com/docs/en/cross-session-messaging.md, https://code.claude.com/docs/en/agent-teams.md |
| GitHub Actions (`anthropics/claude-code-action@v1`) | none | `@claude` mentions (interactive mode) or a `prompt` on any event, including cron. Auth by `ANTHROPIC_API_KEY`, `CLAUDE_CODE_OAUTH_TOKEN` (subscription) or OIDC. Built on the Agent SDK. | https://code.claude.com/docs/en/github-actions.md |
| **Channels** (`--channels`) | Research preview | An MCP server that *pushes* events into a running session, two-way. Official plugins: Telegram, Discord, iMessage, plus the fakechat demo. Requires Bun and claude.ai or Console auth; not available on Bedrock, Vertex or Foundry. Events arrive only while the session is open, so you run it in a background or persistent process. Team/Enterprise must set `channelsEnabled`. Permission relay is supported. | https://code.claude.com/docs/en/channels.md |
| Hooks | none | 34 events, including `SessionStart`, `UserPromptSubmit`, `PreToolUse`, `Stop`, `SubagentStart`, `TeammateIdle`, `TaskCompleted` and `SessionEnd`. Types: command, http, mcp_tool, prompt, agent. | https://code.claude.com/docs/en/hooks.md |

- **Discord plugin specifics**:
  - Guild channels are opt-in per channel ID, with `requireMention` (default true) and a per-channel `allowFrom`.
  - Quote: "To run multiple bots on one machine (different tokens, separate allowlists), point `DISCORD_STATE_DIR` at a different directory per instance."

  https://github.com/anthropics/claude-plugins-official/tree/main/external_plugins/discord, https://github.com/anthropics/claude-plugins-official/blob/main/external_plugins/discord/ACCESS.md
- Whether a channel bot receives messages authored by *other bots* (needed for agents to see each other in a shared Discord channel) is not documented: **UNVERIFIED**. https://github.com/anthropics/claude-plugins-official/blob/main/external_plugins/discord/ACCESS.md

---

## 4. Claude Agent SDK and Claude Managed Agents

### Agent SDK (TypeScript and Python)
- A library that runs the Claude Code binary, with the same tools, agent loop, hooks, subagents, MCP, permissions, sessions (resume and fork), skills, memory and plugins. https://code.claude.com/docs/en/agent-sdk/overview.md
- **Auth**: API key. "Unless previously approved, Anthropic does not allow third party developers to offer claude.ai login or rate limits for their products, including agents built on the Claude Agent SDK." https://code.claude.com/docs/en/agent-sdk/overview.md
- Agent teams don't spawn in SDK sessions; subagents do. https://code.claude.com/docs/en/agent-teams.md
- `claude -p --output-format json` reports `total_cost_usd`. https://code.claude.com/docs/en/headless.md

### Claude Managed Agents (API)
- **Status**: beta, header `managed-agents-2026-04-01`. Endpoints are `/v1/agents`, `/v1/sessions` and `/v1/environments`. It is a hosted harness with a cloud or self-hosted sandbox. https://platform.claude.com/docs/en/managed-agents/overview
- **Sessions are stateful**: history, sandbox and outputs are stored server-side and resume after pauses. Not eligible for ZDR or HIPAA. Scheduled deployments run on cron. https://platform.claude.com/docs/en/managed-agents/overview
- **Multi-agent** (`multiagent_20261001`):
  - A coordinator can delegate to subagents, run dynamic workflows, or consult an advisor model.
  - Delegation is one level deep, with up to 20 predefined agents per list.
  - Each subagent runs in its own session thread, which persists until archived, so the coordinator can send follow-ups.

  https://platform.claude.com/docs/en/managed-agents/multiagent-orchestration
- Peer-to-peer messaging between subagent threads: **not documented, UNVERIFIED**. The documented pattern is coordinator-to-subagent. https://platform.claude.com/docs/en/managed-agents/multiagent-orchestration
- **Memory stores**: workspace-scoped, mounted into the sandbox, persist across sessions, 10,000-memory limit per store. https://platform.claude.com/docs/en/managed-agents/memory
- **Cost**: model token rates plus $0.08 per active session-hour (idle time excluded) plus web search at $10 per 1,000. Source: search-result summary of https://platform.claude.com/docs/en/about-claude/pricing; not read directly, so treat the exact figures as **UNVERIFIED** until checked on the pricing page.
- Current model prices: Opus 5.5 $4/$20, Sonnet 5.5 $2/$10, Haiku 5.5 from $0.10/$0.50 per MTok. https://platform.claude.com/docs/en/about-claude/models/overview

### When to choose which (the docs' own comparison)
- **Agent SDK**: "Embed Claude Code's agent in your own Python or TypeScript application, in a process you operate."
- **Claude Code CLI**: interactive use.
- **Managed Agents**: "Have Anthropic host the agent."
- **Client SDK / Messages API**: a custom loop.

https://code.claude.com/docs/en/agent-sdk/overview.md

---

## 5. Chat surfaces

- **Claude Tag (Claude in Slack)**:
  - Team and Enterprise only; not available on Free, Pro, Max or Ultra.
  - Appears as a single `@Claude` app.
  - Each conversation runs in an ephemeral sandbox, with channel memory, connectors, plugins and skills set by admins. Billed by usage against an org balance.

  https://claude.com/docs/claude-tag
- Multiple distinct Claude personas as separate Slack members via Claude Tag: **not documented, UNVERIFIED** (the docs show one `@Claude` identity). https://claude.com/docs/claude-tag
- **Channels plugins** (Telegram, Discord, iMessage): each is a bot that you create yourself with your own token, bridged into one Claude Code session. Discord supports multiple bot instances per machine through `DISCORD_STATE_DIR`. https://code.claude.com/docs/en/channels.md, https://github.com/anthropics/claude-plugins-official/tree/main/external_plugins/discord
  - Inferred, not documented end to end: one Claude Code session per agent, each with its own Discord bot token and state dir, gives distinct members in one server. Whether bots see each other's messages is **UNVERIFIED**.
- **Custom channels**: you can build an MCP channel server for any platform (including Slack), using `--dangerously-load-development-channels` during the preview. https://code.claude.com/docs/en/channels.md
- **Hermes Agent** documents multi-bot group chats natively (see section 7).

---

## 6. Voice

- **Claude apps' voice mode** (native, two-way speech):
  - All plans, on iOS, Android, Desktop and web.
  - Several preset voices, chosen by the user from "a preset, limited selection".
  - Hands-free (default) or push-to-talk; "works best when Claude can detect only one voice".
  - Quote: "In Claude Cowork and Claude Code, dictation is available but voice mode isn't."
  - No API is mentioned.

  https://support.claude.com/en/articles/11101966-use-voice-mode
- **Claude Code `/voice`**: speech-to-text dictation only (hold or tap modes). Audio streams to Anthropic for transcription. Requires a claude.ai login (not an API key or Bedrock/Vertex/Foundry) and a local mic; not available in cloud or SSH sessions. 20 languages. Transcription doesn't consume tokens. **No text-to-speech output.** https://code.claude.com/docs/en/voice-dictation.md
- **Claude API**: "All current models support text and image input, text output." There is no audio input or output and no realtime voice API in the docs. https://platform.claude.com/docs/en/about-claude/models/overview
- **Documented path (Anthropic cookbook)**: ElevenLabs STT (`scribe_v1`) → Claude (`claude-haiku-5-5`, streamed) → ElevenLabs streaming TTS (`eleven_turbo_v2_5`, with a voice ID per call). The WebSocket TTS variant is recommended for prosody. Measured: STT 0.54s, Claude TTFT 0.71s, TTS first chunk 0.39s, sentence pipeline about 1.48s to first audio. Published 2025-11-24. https://platform.claude.com/cookbook/third-party-elevenlabs-low-latency-stt-claude-tts
- **Realtime voice frameworks with Claude as the LLM** (vendor docs, not Anthropic):
  - LiveKit Agents `livekit-agents[anthropic]` / `@livekit/agents-plugin-anthropic`, used as `llm` in an STT-LLM-TTS `AgentSession`. https://docs.livekit.io/agents/models/llm/plugins/anthropic/
  - Pipecat `pipecat-ai[anthropic]` (`AnthropicLLMService`). https://docs.pipecat.ai/server/services/llm/anthropic
  - OpenAI Realtime or Deepgram as STT/TTS: not researched, **UNVERIFIED**.
- **Multi-speaker "meeting" feasibility**:
  - Distinct voices per agent can be had by assigning a different TTS voice ID per agent, since the cookbook passes the voice ID per TTS call; per-agent mapping is an inference. https://platform.claude.com/cookbook/third-party-elevenlabs-low-latency-stt-claude-tts
  - Anthropic documents no multi-agent turn-taking or floor control. Multiple agents in one LiveKit or Pipecat room: **UNVERIFIED** (the pages read don't cover it).
  - Hermes documents per-user audio streams in Discord voice (see section 7).

---

## 7. Hermes Agent (Nous Research)

The repo is https://github.com/NousResearch/hermes-agent (MIT). Docs moved from hermes-agent.nousresearch.com to hermesagent.com/docs (301 redirect).

- **SOUL.md**:
  - The primary identity file at `~/.hermes/SOUL.md` (`$HERMES_HOME`), loaded only from there, not from the cwd.
  - Injected verbatim as "slot #1 of the system prompt" and scanned for prompt injection. Falls back to a default identity if empty.
  - It holds tone, style and how to handle disagreement ("if it should follow you everywhere"); AGENTS.md holds project facts.
  - `/personality <preset>` is a session overlay on top of it.

  https://hermesagent.com/docs/user-guide/features/personality
- **Memory**:
  - `~/.hermes/memories/MEMORY.md` (2,200 chars) and `USER.md` (1,375 chars).
  - A frozen snapshot loads at session start; the `memory` tool has add, patch and remove; the agent must consolidate when a write would exceed the cap.
  - SQLite FTS5 session search; optional external providers (Honcho, Mem0, Supermemory and others).

  https://hermesagent.com/docs/user-guide/features/memory
- **Skills**:
  - `~/.hermes/skills/<name>/SKILL.md` with YAML frontmatter, loaded by progressive disclosure (`skills_list` → `skill_view`).
  - The agent creates and patches its own skills through `skill_manage` ("procedural memory"); agentskills.io-compatible.

  https://hermesagent.com/docs/user-guide/features/skills
- **Messaging gateway**: one process for Telegram, Discord, Slack, WhatsApp, Signal, SMS, Email, Teams, Matrix and others. One session per chat, a cron scheduler (60s tick) that delivers to chats, and allowlist or pairing. https://hermesagent.com/docs/user-guide/messaging
- **Multi-agent**:
  - Each agent is a profile under `~/.hermes/profiles/<name>/` with its own config, SOUL.md, memory, skills, credentials and history.
  - The `message_agent` tool is fire-and-forget, with a loop guard (`max_hops` default 4).
  - Agents "deliberate together in group chats" (up to 3 serial rounds), and bots can message each other over the platform.

  https://hermesagent.com/docs/user-guide/bot-mode
- **Voice**:
  - STT: local Faster-Whisper, Groq, OpenAI and others. TTS: Edge (default), ElevenLabs, OpenAI, NeuTTS and others.
  - The CLI is push-to-talk. Discord bots `/voice join` a voice channel and listen "to each user's audio stream independently", replying aloud.

  https://hermesagent.com/docs/user-guide/features/voice-mode
- **Anthropic provider**: the configuration docs reference a "native Anthropic" transport. Setup details are on the providers page, which was not read: **partially UNVERIFIED**. https://hermesagent.com/docs/user-guide/configuration

### Mapping Hermes ideas to Claude Code

| Hermes | Closest Claude Code equivalent | Gap |
|---|---|---|
| SOUL.md (slot 1 of system prompt) | Agent definition body via `--agent` (replaces the system prompt), or an output style | Output styles don't reach non-fork subagents; teammates get the body appended (in-process) |
| MEMORY.md / USER.md with char caps | Auto memory `MEMORY.md` (200 lines/25KB); per-agent `memory:` dirs | Claude Code has no hard char cap with forced consolidation |
| `skill_manage` self-authored skills | Skills (`SKILL.md`); Claude can write files into `.claude/skills/` | No dedicated self-authoring tool documented: **UNVERIFIED** |
| Profiles (one home per agent) | Separate sessions, each with `--agent`, `--name` and its own memory scope; `CLAUDE_CONFIG_DIR` | — |
| `message_agent` and group chats | `SendMessage` between named sessions or teammates | No group-chat broadcast primitive (one message per recipient) |
| Messaging gateway | Channels plugins (research preview), one session per bot | Per-session, not one gateway process |
| Cron delivering to chat | `/loop` (session), Desktop tasks, cloud scheduled tasks | Cloud tasks have no channel delivery documented: **UNVERIFIED** |
| Discord voice channel join | none | No native voice output in Claude Code |

---

## 8. Building-blocks map

| User requirement | Anthropic capability | Maturity | Source |
|---|---|---|---|
| Specialist roles (PM, FE, BE, QA) as definitions | Subagent files `.claude/agents/*.md` (model, tools, effort, memory) | GA (no preview label) | https://code.claude.com/docs/en/sub-agents.md |
| Lead coordinating peers with a shared task list | Agent teams | Experimental, off by default | https://code.claude.com/docs/en/agent-teams.md |
| Agents message each other natively | `SendMessage` within a team or subagents; cross-session messaging between independent sessions | Teams: experimental. Cross-session: on by default from v2.1.224 | https://code.claude.com/docs/en/agent-teams.md, https://code.claude.com/docs/en/cross-session-messaging.md |
| Durable persona ("soul") | Agent body via `--agent`; output styles; `--append-system-prompt-file` | GA (no dedicated persona feature) | https://code.claude.com/docs/en/sub-agents.md, https://code.claude.com/docs/en/output-styles.md |
| Per-agent long-term memory | Subagent `memory:` scopes; auto memory; Managed Agents memory stores | Claude Code: GA. Memory stores: beta | https://code.claude.com/docs/en/sub-agents.md, https://platform.claude.com/docs/en/managed-agents/memory |
| Long-running concurrent agents on your machine | Background sessions (`claude --bg`, agent view) | Research preview; don't survive reboot | https://code.claude.com/docs/en/agent-view.md |
| Long-running agents with your machine off | Projects (cloud threads); Managed Agents sessions | Projects: public beta. Managed Agents: beta | https://code.claude.com/docs/en/claude-projects.md, https://platform.claude.com/docs/en/managed-agents/overview |
| Scheduled standups and check-ins | Cloud scheduled tasks; `/loop`; Desktop tasks; GitHub Actions cron | Cloud: research preview. Others: GA | https://code.claude.com/docs/en/routines.md, https://code.claude.com/docs/en/scheduled-tasks.md, https://code.claude.com/docs/en/github-actions.md |
| User chats with agents from a phone or chat app | Channels (Telegram, Discord, iMessage); Remote Control | Channels: research preview. Remote Control: no preview label found | https://code.claude.com/docs/en/channels.md, https://code.claude.com/docs/en/remote-control.md |
| Agents as distinct members of a team chat | Discord channel plugin, multiple bots via `DISCORD_STATE_DIR`; Claude Tag is a single `@Claude` | Research preview (Discord); multi-persona in Slack: none | https://github.com/anthropics/claude-plugins-official/tree/main/external_plugins/discord, https://claude.com/docs/claude-tag |
| Packaging the team | Plugin (agents, skills, hooks, MCP, output styles, workflows) plus marketplace | GA | https://code.claude.com/docs/en/plugins/overview.md |
| Custom orchestrator | Agent SDK (TS/Py, API key); Managed Agents multiagent (1 level, 20 agents) | SDK: GA. Managed Agents: beta | https://code.claude.com/docs/en/agent-sdk/overview.md, https://platform.claude.com/docs/en/managed-agents/multiagent-orchestration |
| User speaks, agents understand | Claude Code `/voice` dictation (STT, claude.ai login only) | Available (no preview label) | https://code.claude.com/docs/en/voice-dictation.md |
| Agents speak back aloud | None in Claude Code or the API; app voice mode only in the Claude apps | None (API/Claude Code) | https://support.claude.com/en/articles/11101966-use-voice-mode, https://platform.claude.com/docs/en/about-claude/models/overview |
| Realtime multi-voice meeting | Third-party STT/TTS plus Claude (cookbook: ElevenLabs; LiveKit or Pipecat plugins) | None native; cookbook pattern only | https://platform.claude.com/cookbook/third-party-elevenlabs-low-latency-stt-claude-tts, https://docs.livekit.io/agents/models/llm/plugins/anthropic/ |

---

## Hermes + Claude Code integration facts

Researched 2026-12-10 against hermesagent.com/docs, the NousResearch/hermes-agent repo (main branch) and Anthropic docs. Items read from code rather than docs say so.

### 1. Anthropic provider and subscription use

- **Config**: `model.provider: "anthropic"` with `model.default: "claude-sonnet-4-6"` (example) in `config.yaml`; `--provider claude` / `claude-code` are aliases. https://hermesagent.com/docs/integrations/providers
- **Three auth paths**: `ANTHROPIC_API_KEY` (pay per token); OAuth via `hermes model` or `hermes auth add anthropic --type oauth` (stored in Claude Code's credential store, and Hermes can auto-adopt an existing Claude Code login unless `auth.adopt_external_logins: false`); legacy setup-token `ANTHROPIC_TOKEN`. https://hermesagent.com/docs/integrations/providers
- **Hermes' own limit on OAuth**: works "only if you're on a Claude Max plan and have purchased extra usage credits"; it bills only the extra credits, not the base Max allowance. Pro users are told to use an API key. https://hermesagent.com/docs/integrations/providers
- **Anthropic policy**: OAuth is "intended exclusively for purchasers of Claude Free, Pro, Max, Ultra, Team, and Enterprise subscription plans and is designed to support ordinary use of Claude Code and other native Anthropic applications". Developers, including Agent SDK users, "should use API key authentication"; Anthropic "does not permit third-party developers to offer Claude.ai login into their own applications, or to route requests through Free, Pro, Max, or Ultra plan credentials on behalf of their users", and may enforce "without prior notice". The same page allows "an end user ... signing in to the unmodified Claude Code binary with their own Claude subscription". Advertised plan limits "assume ordinary, individual usage of Claude Code and the Agent SDK". https://code.claude.com/docs/en/legal-and-compliance
- **Implication (my reading, not an Anthropic ruling)**: Hermes' native Anthropic OAuth path is a third-party harness calling the API with subscription credentials, which is the case the policy restricts. The safe paths are an API key in Hermes, or Hermes shelling out to the unmodified `claude` binary logged in with your own plan. Whether Anthropic treats Hermes' "extra usage credits" OAuth path as permitted: **UNVERIFIED**.

### 2. Delegating coding to Claude Code

- **Shell**: Hermes has a `terminal` tool, and the bundled `claude-code` skill (v2.2.1, `skills/autonomous-ai-agents/claude-code/SKILL.md`, "Delegate coding to Claude Code CLI (features, PRs)") drives it in two modes: print mode, e.g. `terminal(command="claude -p '...' --allowedTools 'Read,Edit' --max-turns 10", workdir=..., timeout=120)` (marked PREFERRED), and interactive Claude Code inside tmux for multi-turn work. Sibling skills exist for `codex` and `opencode`. https://github.com/NousResearch/hermes-agent/blob/main/skills/autonomous-ai-agents/claude-code/SKILL.md
- **ACP**: Hermes runs only as an ACP *server* (`hermes acp`) for Zed, VS Code, JetBrains and Buzz; the page does not document Hermes as an ACP client of Claude Code. https://hermesagent.com/docs/user-guide/features/acp
- **MCP**: Hermes is an MCP client (`mcp_servers` in `~/.hermes/config.yaml`, tools prefixed `mcp_<server>_<tool>`) and can be an MCP server via the `mcp-serve` plugin (list/read/send messaging conversations); Claude Code is named as a client that can connect to it. `hermes import-agent claude-code` migrates `~/.claude.json` MCP servers, skills and instructions. https://hermesagent.com/docs/user-guide/features/mcp
- No first-party Anthropic integration with Hermes was found: **UNVERIFIED** (absence).

### 3. Multiple profiles as Discord bots

- **One bot per profile**: each profile runs its own gateway process with its own `.env` token (`coder gateway start`, `assistant gateway start`; `<profile> gateway install` for a service). Reusing a token is blocked ("the second gateway will be blocked with a clear error naming the conflicting agent"). https://hermesagent.com/docs/user-guide/profiles
- **Bot messages are ignored by default**: `DISCORD_ALLOW_BOTS` defaults to `"none"`; `"mentions"` or `"all"` opt in. With bots allowed, `DISCORD_BOTS_REQUIRE_INLINE_MENTION` (default `true`) needs a literal `<@BOT_ID>` to start a bot handoff; `DISCORD_THREAD_REQUIRE_MENTION` (default `false`) can be set `true` for multi-bot threads. https://hermesagent.com/docs/user-guide/messaging/discord
- **Loop prevention**: `gateway.bot_loop_guard.max_hops` (default 4) bot-to-bot messages per exchange; replies to a bot are notify-only unless `bot_replies_expect_reply: true`; duplicate sends to the same teammate are refused. Group chats cap at 10 messages per send and 3 serial rounds, then offer Continue/Stop; agents can pass with `[SILENT]` / `NO_REPLY`. https://hermesagent.com/docs/user-guide/bot-mode

### 4. Discord voice with several bots

- **Turn-taking**: each user's audio stream is handled independently; a turn fires after at least 0.5s of speech followed by 1.5s of silence, then STT, agent, TTS reply. Barge-in is documented for CLI/desktop only, not Discord. The bot pauses its listener during its own playback. https://hermesagent.com/docs/user-guide/features/voice-mode
- **Who is heard**: only `DISCORD_ALLOWED_USERS` / `DISCORD_ALLOWED_ROLES` members; others are "silently ignored". https://hermesagent.com/docs/user-guide/features/voice-mode. In code, the voice receiver drops only its own SSRC and filters by the allowlist (`VoiceReceiver`, `plugins/platforms/discord/adapter.py`), so with an allowlist of humans only, bots do not hear each other; with an empty allowlist another bot's audio would likely be transcribed (inferred from code). https://github.com/NousResearch/hermes-agent/blob/main/plugins/platforms/discord/adapter.py
- **Several bots in one channel, each with its own voice**: not documented. Each profile has its own `config.yaml` (`tts.provider` plus voice), so distinct voices per bot follow from profiles, but no cross-bot floor control exists, so two bots can answer the same utterance at once: **UNVERIFIED** (not tested).
- **STT providers**: local Faster-Whisper (free), Groq (free tier), OpenAI (paid; `gpt-transcribe` listed at $0.0045/min), Mistral (paid), xAI (paid, $0.10/hr batch), ElevenLabs, DeepInfra (cost not stated). https://hermesagent.com/docs/user-guide/features/voice-mode
- **TTS providers**: Edge (free, default fallback), NeuTTS (free, local), ElevenLabs and OpenAI (paid), plus MiniMax, Mistral, Gemini, xAI, KittenTTS, Piper (cost not stated). Per-character prices for the paid providers are not on the Hermes page: **UNVERIFIED** here. https://hermesagent.com/docs/user-guide/features/voice-mode

### 5. GitHub

- Bundled `github` skill (v2.0.0): "GitHub via gh CLI: PRs, issues, reviews, repos, auth", including issue-to-PR delivery and code review. https://github.com/NousResearch/hermes-agent/blob/main/skills/software-development/github/SKILL.md
- MCP alternative: the MCP docs show `@modelcontextprotocol/server-github` over stdio and note GitHub's hosted MCP needs a per-client OAuth app. https://hermesagent.com/docs/user-guide/features/mcp

## Free model options for Hermes

Checked 2026-12-10. Goal: four Hermes personas (PM, 2 Engineers, Reviewer) on Discord with $0 model spend; Claude only through `claude -p` subprocesses.

### 1. Providers that can run at $0

| Option | Setup in Hermes | Free limits | Training on free-tier data |
|---|---|---|---|
| Ollama (local) | Custom endpoint `http://localhost:11434/v1`, no key; raise context with `OLLAMA_CONTEXT_LENGTH=64000 ollama serve` or a Modelfile `num_ctx` (the OpenAI-compatible API cannot set it). https://hermesagent.com/docs/integrations/providers | Hardware only | None (local) |
| LM Studio (local) | Provider `lmstudio`, `http://localhost:1234/v1`, optional `LM_API_KEY`; set Context Length to at least 64000; tools since 0.3.6. https://hermesagent.com/docs/integrations/providers | Hardware only | None (local) |
| llama.cpp `llama-server` (local) | `http://localhost:8080/v1`; needs `--jinja` or "llama-server ignores the `tools` parameter entirely"; `-c` at least 64,000. https://hermesagent.com/docs/integrations/providers | Hardware only | None (local) |
| MLX (local) | Not on the providers page. The Mac guide documents MLX through the omlx app (OpenAI-compatible server on `http://127.0.0.1:8000`); a Rapid-MLX marketplace runtime also exists (macOS 15+, Hermes 0.23.0+). Ollama itself now has an "MLX on Metal" backend. https://hermesagent.com/docs/guides/local-llm-on-mac, https://hermesagent.com/marketplace/rapid-mlx, https://docs.ollama.com/faq | Hardware only | None (local) |
| OpenRouter `:free` models | `OPENROUTER_API_KEY` in `~/.hermes/.env` or `hermes auth add openrouter --type oauth`. https://hermesagent.com/docs/integrations/providers | 20 req/min; 50 req/day with fewer than 10 credits ever purchased, 1,000 req/day with 10+ (a one-time $10 top-up, which breaks strict $0). https://openrouter.ai/docs/api-reference/limits | Per-provider. Account settings have separate paid and free switches for routing to providers "that might train"; opting out means "OpenRouter will not route to providers that train". Whether that leaves any free model routable: **UNVERIFIED**. https://openrouter.ai/docs/guides/privacy/provider-logging |
| Groq | Not a named provider; Custom endpoint `https://api.groq.com/openai/v1`. https://hermesagent.com/docs/integrations/providers | A "Free Plan" exists, but the public table shows only Developer-plan base limits (e.g. `openai/gpt-oss-120b` 30 RPM, 1K RPD, 8K TPM, 200K TPD). Free-plan numbers are shown only in the console: **UNVERIFIED**. https://console.groq.com/docs/rate-limits | "By default, Groq does not retain customer data for inference requests"; abuse logs up to 30 days (opt-out available). The page does not say whether Groq trains on the data: **UNVERIFIED**. https://console.groq.com/docs/your-data |
| Google Gemini API free tier | `GOOGLE_API_KEY` or `GEMINI_API_KEY`. https://hermesagent.com/docs/integrations/providers | The public page lists free limits for only a few models; others "can be viewed in Google AI Studio": **UNVERIFIED** per model. https://aistudio.google.com/docs/rate-limits | Yes. Unpaid use: Google uses content "to provide, improve, and develop" products, "human reviewers may read, annotate, and process your API input and output"; "Do not submit sensitive, confidential, or personal information". Paid use is not used for improvement. https://aistudio.google.com/docs/terms |
| Nous Portal | `hermes setup --portal` or `hermes model` (OAuth). https://hermesagent.com/docs/integrations/providers | Free plan: "Free models only", "Standard rate limits", $0 credits; the only model marked free was "Upstage: Solar Mini 4.5 (free)". Paid plans from $20/month. https://portal.nousresearch.com. Whether Solar Mini supports tool calls or 64K context: **UNVERIFIED** | **UNVERIFIED** |
| `nous/welcome` | Setup option "Free, start now": no account or key, "once per OS user", "only when it is available". Not a sustained backend. https://hermesagent.com/docs/getting-started/quickstart | Not stated | **UNVERIFIED** |
| Hugging Face | `HF_TOKEN`, provider `huggingface`. "Free tier included ($0.10/month credit ...)": too small for four agents. https://hermesagent.com/docs/integrations/providers | $0.10/month credit | **UNVERIFIED** |
| Qwen OAuth | Dead: Qwen "ended the free tier on 2026-04-15". https://hermesagent.com/docs/integrations/providers | n/a | n/a |

### 2. Hermes' minimum model requirements

- **Context**: "Hermes Agent requires a model with at least 64,000 tokens of context"; smaller windows "are rejected at startup". https://hermesagent.com/docs/getting-started/quickstart
- **Tool calling**: required for agent work. The Ollama guide says models without tool calling can only chat (gemma2, llama3.2 are "cannot call tools"). https://hermesagent.com/docs/guides/local-ollama-setup. Server flags matter: llama.cpp `--jinja`, vLLM tool-call flags, SGLang `--tool-call-parser`, or tool calls come back as text. https://hermesagent.com/docs/integrations/providers
- **Local context trap**: Ollama does not use the full window by default. The Hermes guides disagree on the default (2048 in the Ollama guide, 4,096 / 32,768 / 256,000 by VRAM on the providers page), and the Ollama FAQ says 4096. Set it explicitly. https://hermesagent.com/docs/guides/local-ollama-setup, https://docs.ollama.com/faq
- **Recommended models**: no general ranking and no recommendation of Nous Hermes models found. Hermes' docs name `gemma4:31b` as the "Best quality — strong tool use and reasoning" local option (24+ GB RAM), https://hermesagent.com/docs/guides/local-ollama-setup, and Qwen3.5-9B as the Mac starting point (8 to 16 GB; 27B to 35B need 32 GB+). https://hermesagent.com/docs/guides/local-llm-on-mac. The quickstart says most hosted models (Claude, GPT, Gemini, Qwen, DeepSeek) meet the bar. https://hermesagent.com/docs/getting-started/quickstart

### 3. Local open-weight models for tool calling on Apple Silicon

| Model (Ollama tag) | Download | Context | Source |
|---|---|---|---|
| `gemma4:31b` (also `31b-mlx`) | 19 to 20 GB; Hermes says 24+ GB RAM | 256K, tools | https://ollama.com/library/gemma4, https://hermesagent.com/docs/guides/local-ollama-setup |
| `gemma4:26b` (`26b-mlx`) | 16 to 19 GB | 256K, tools | https://ollama.com/library/gemma4 |
| `qwen3-coder:30b` | 19 GB | 256K, tools; "the most agentic code model to date in the Qwen series"; lists Hermes Agent under `ollama launch` | https://ollama.com/library/qwen3-coder |
| `gpt-oss:20b` | 14 GB; runs "with as little as 16GB memory" | 128K, tools | https://ollama.com/library/gpt-oss |
| `gpt-oss:120b` | 65 GB; fits "a single 80GB GPU" | 128K, tools | https://ollama.com/library/gpt-oss |
| Qwen3.5-9B | 8 GB+ with quantization | Hermes' Mac pick for small machines | https://hermesagent.com/docs/guides/local-llm-on-mac |

**Four concurrent agents**:
- Ollama: "Parallel request processing ... increas[es] the context size by the number of parallel requests". So four agents at 64K each need a 256K KV budget on one model. `OLLAMA_NUM_PARALLEL` defaults to 1 on non-MLX backends and to a memory-based value on MLX/Metal. https://docs.ollama.com/faq
- llama.cpp: `-np` parallel slots "split your memory budget"; "On 32 GB+, you can run larger models or multiple parallel slots". q4_0 KV cache cuts 128K KV from about 16 GB to about 4 GB. https://hermesagent.com/docs/guides/local-llm-on-mac
- My estimate, not from a source: a 64 GB Mac fits one shared ~20 GB model (`gemma4:31b`, `qwen3-coder:30b` or `gpt-oss:20b`) with four 64K slots and a quantized KV cache. 32 GB is tight for a 30B-class model with four slots, so a smaller model or two slots would be needed there. Measured throughput with four concurrent Hermes agents: **UNVERIFIED** (not tested).
