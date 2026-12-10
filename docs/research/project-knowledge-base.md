# Per-project knowledge base for the Team: primary-source research

Researched 2026-12-10. Sources: code.claude.com docs, anthropic.com engineering, developers.notion.com, GitHub docs and `gh` 2.103.3 help output, and the official repos/sites of the tools named. Claims I could not confirm are marked **UNVERIFIED**. Constraint under study: Claude subscription only, no paid APIs.

---

## 1. What Claude Code gives you natively

### CLAUDE.md and imports
- `./CLAUDE.md` or `./.claude/CLAUDE.md` is the team-shared project file. Files in the directory hierarchy *above* the working directory load at launch. Files in subdirectories load on demand. https://code.claude.com/docs/en/memory.md
- A subdirectory's `CLAUDE.md` loads the first time Claude reads, writes or edits another file in that subdirectory. https://code.claude.com/docs/en/memory.md
- `@path/to/file` imports expand the file into context next to the importing CLAUDE.md. Relative paths resolve from the importing file. Imports can be recursive, to a maximum depth of four hops. Imports inside code spans or fences are ignored. https://code.claude.com/docs/en/memory.md
- Imports that resolve outside the working directory trigger a one-time approval dialog per project. https://code.claude.com/docs/en/memory.md
- Size guidance: "target under 200 lines per CLAUDE.md file. Longer files consume more context and reduce adherence." https://code.claude.com/docs/en/memory.md
- **An `@import` costs context every session.** Imported files are loaded, not linked. So `@GLOSSARY.md` is cheap, but `@docs/adr/*` would grow with every ADR. (Inference from the import semantics above.)

### `.claude/rules/`
- Every `.md` file under `.claude/rules/` is discovered recursively. A rule with a `paths:` glob in its frontmatter loads only when Claude works with matching files. Rules can be symlinked in from a shared folder; external targets need the same approval as external imports. `~/.claude/rules/` applies to every project. https://code.claude.com/docs/en/memory.md
- Per-directory CLAUDE.md files and path-scoped rules are compared in https://code.claude.com/docs/en/large-codebases.md

### AGENTS.md
- Claude Code reads `AGENTS.md` when there is no `CLAUDE.md`/`CLAUDE.local.md` in the working directory or above it. This needs v2.1.277 or later. The `instructionFiles` option `claude-md-and-agents-md` loads both. A `CLAUDE.md` containing `@AGENTS.md` never double-loads. https://code.claude.com/docs/en/memory.md

### Auto memory
- Auto memory is on by default in local sessions. Each repo stores it at `~/.claude/projects/<project>/memory/`, shared across worktrees. It is **machine-local and not shared across machines or cloud environments**. https://code.claude.com/docs/en/memory.md
- `MEMORY.md` is an index with one line per memory. The first 200 lines or 25KB load at session start. Topic files are read on demand. Settings: `autoMemoryEnabled`, `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1` and `autoMemoryDirectory`. Memory files are excluded from the `cleanupPeriodDays` sweep. https://code.claude.com/docs/en/memory.md

### Subagent memory (`memory: project`)
- `project` stores to `.claude/agent-memory/<agent>/`, which is "shareable via version control" and is the recommended default. `local` stores to `.claude/agent-memory-local/`, and `user` to `~/.claude/agent-memory/`. https://code.claude.com/docs/en/sub-agents.md
- The agent's prompt includes the first 200 lines or 25KB of its `MEMORY.md`. Read/Write/Edit are added to its tools, and they work outside the memory directory too. Subagent memory has no effect when auto memory is off. https://code.claude.com/docs/en/sub-agents.md
- Non-fork subagents load the full CLAUDE.md hierarchy (including AGENTS.md) by default. The exceptions are the built-in Explore, Plan and web-fetch agents, and agents with `omitClaudeMd: true`. https://code.claude.com/docs/en/sub-agents.md
- The `skills:` frontmatter preloads the full content of up to 32 skills into a subagent at startup. https://code.claude.com/docs/en/sub-agents.md

### Skills as on-demand knowledge
- Only skill descriptions load at startup. The body loads when the skill is invoked: "long reference material costs almost nothing until you need it." Supporting files next to `SKILL.md` load only when referenced. https://code.claude.com/docs/en/skills.md
- The `description` plus `when_to_use` is truncated at 1,536 characters in the listing. The docs advise keeping `SKILL.md` under 500 lines. A `paths:` glob auto-activates a skill. https://code.claude.com/docs/en/skills.md
- After compaction, Claude Code re-attaches the most recent invocation of each skill, up to 5,000 tokens each and 25,000 tokens in total. https://code.claude.com/docs/en/skills.md

### Context limits that matter for a KB
- Fable, Sonnet 5+, Haiku 5.5 and Opus 4.7+ run with a 1M-token window by default. https://code.claude.com/docs/en/model-config.md
- A single Read returns at most 25,000 tokens by default and refuses whole files over 256 KB, so larger files are read with offset/limit or Grep. https://code.claude.com/docs/en/tools-reference.md
- Before the first prompt, CLAUDE.md, auto memory, MCP tool names and skill descriptions load. After compaction, the project-root CLAUDE.md, unscoped rules and auto memory are reloaded from disk. https://code.claude.com/docs/en/context-window.md

### How agents find files
- On macOS, Linux and WSL, the Glob and Grep tools are *absent by default*. Claude searches with `find` and `grep` through Bash, which run embedded `bfs` and `ugrep`. https://code.claude.com/docs/en/tools-reference.md
- Glob (when enabled) caps results at 100 files, sorted by modification time. Grep is built on ripgrep and skips gitignored files. https://code.claude.com/docs/en/tools-reference.md
- Anthropic describes Claude Code as a hybrid: "CLAUDE.md files are naively dropped into context up front, while primitives like glob and grep allow it to navigate its environment and retrieve files just-in-time". This avoids "stale indexing", at the cost that "runtime exploration is slower than retrieving pre-computed data." https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents
- An LSP tool exists via code-intelligence plugins (for example `typescript-lsp@claude-plugins-official`), for code symbols rather than docs. https://code.claude.com/docs/en/large-codebases.md

### Anything new in late 2026 for indexing project docs?
- **No built-in semantic index or doc search in Claude Code.** I found no indexing feature in the docs index (https://code.claude.com/docs/llms.txt). The official advice for large repos is: "if your organization already runs a code search or RAG index over the repository, expose it as an MCP tool." https://code.claude.com/docs/en/large-codebases.md
- New in the docs: **Projects** at claude.ai/code, public beta on Pro/Max/Ultra/Team/Enterprise. Cloud threads share project instructions (up to 16,000 characters) and a cloud-side project memory (a `MEMORY.md` index plus files) that is *separate* from local auto memory. Threads read each repo's CLAUDE.md and `.claude/rules/`, but not `.mcp.json` or settings hooks. https://code.claude.com/docs/en/claude-projects.md
- `/doctor prompt-audit` audits the CLAUDE.md, AGENTS.md, rules, skills and agents under `.claude/`. https://code.claude.com/docs/en/memory.md

---

## 2. Retrieval at $0

| Option | Search type | Setup cost | Source |
|---|---|---|---|
| Plain files + grep/find (built in) | Lexical/regex | None | https://code.claude.com/docs/en/tools-reference.md |
| `gh search issues` | Lexical by default. `--search-type semantic` or `hybrid` (issues only, single page of results, relevance-ranked, not on GHES) | None (gh installed) | `gh search issues --help` (gh 2.103.3); https://cli.github.com/manual/gh_search_issues |
| **qmd** (Tobi Lütke) | BM25 (`search`), vector (`vsearch`), hybrid + query expansion + LLM rerank (`query`) | `npm i -g @tobilu/qmd`; Node 22+ or Bun; on macOS `brew install sqlite`; about 2 GB of local GGUF models auto-downloaded (300 MB embed, 640 MB rerank, 1.1 GB expansion); `qmd collection add`, `qmd embed`, `qmd update` to re-index | https://github.com/tobi/qmd |
| qmd as MCP | `qmd mcp` (stdio) or `--http` (`localhost:8181`). Tools: `query`, `get`, `multi_get`, `status`, `metadata`. Claude plugin: `claude plugin marketplace add tobi/qmd`, then `claude plugin install qmd@qmd`. MIT. Index lives in `~/.cache/qmd/index.sqlite` | Same as above | https://github.com/tobi/qmd |
| **ck** (BeaconBay) | Regex, `--sem`, `--hybrid` (RRF). Local BGE-Small default. Markdown chunked by heading. Index in `.ck/` per repo. MCP via `ck --serve`. Apache-2.0/MIT | `cargo install ck-search` | https://github.com/BeaconBay/ck |
| **Basic Memory** | Hybrid FTS + vector (FastEmbed), local SQLite. MCP tools `bm_search`, `bm_write` and others. AGPL-3.0, local is free; the cloud plan is paid | `uv tool install basic-memory`, then `claude mcp add basic-memory -- uvx basic-memory mcp` | https://github.com/basicmachines-co/basic-memory |

None of these call a paid API: models run locally.

**When does grep stop being enough?** No primary source gives a doc-volume threshold (**UNVERIFIED**). These are the documented mechanics that bound it:
- Grep finds only words that appear in the text. A question worded differently from the decision ("why not Firebase?" when the ADR says "Supabase chosen for RLS") needs semantic search or a good index file. That is the case qmd's `vsearch`/`query` and `gh --search-type semantic` exist for. https://github.com/tobi/qmd
- With a 1M window and 25k-token reads, an agent can read dozens of ADRs directly once grep has narrowed them down. A KB of a few hundred markdown files in one repo stays well within grep plus a hand-kept index file (**judgment, UNVERIFIED**).
- Cross-project questions ("what did we decide about auth in *any* project?") are where a single local index (qmd collections over every repo's `docs/`) pays off, since grep is scoped to the working directory unless you `--add-dir`. https://code.claude.com/docs/en/large-codebases.md

---

## 3. Notion MCP as a project KB

What the hosted Notion MCP supports (the tools are visible in this session's connector):
- **Search**: `notion-search` covers Notion pages, databases and users, with up to 50 results and filters for location, creator, date and title. It "doesn't search connected sources such as Slack or Google Drive". Editor/date filters and date sort need Business or Enterprise. The docs advise "short, specific keywords or a page title" and do not say whether search is semantic. https://developers.notion.com/guides/mcp/tools-search-reference.md
- **Connected-source search**: `notion-connector-search` covers Slack, Drive, GitHub, Jira and others, but needs Business or Enterprise with Notion AI. https://developers.notion.com/guides/mcp/tools-search-reference.md
- **Read**: `notion-fetch` returns the page as markdown plus metadata such as `page_last_edited_at`. https://developers.notion.com/guides/mcp/tools-search-reference.md
- **Write**: `notion-create-pages` takes markdown `content`. `notion-update-page` supports `update_properties`, `update_content` (search and replace on `old_str`/`new_str`) and `replace_content`. Oversized or heavily formatted markdown returns a `validation_error`. Pages over about 20,000 records cannot be fully edited. Parser warnings (`unsupported_tag`, `autofix`) mean the content was altered. https://developers.notion.com/guides/mcp/tools-pages-reference.md
- **History**: `notion-get-version-changes` (24h default range), `notion-view-version` and `notion-restore-version` (two-step confirm). History goes back only "as far back as the workspace's plan keeps version history." https://developers.notion.com/guides/mcp/tools-comments-reference.md
- **Databases**: the `notion-query-data-sources` and data-source/view tools. https://developers.notion.com/guides/mcp/tools-databases-reference.md
- **Rate limits**: every MCP call counts toward the API limits, which are 180 requests/min on non-Business plans and 600/min on Business/Enterprise. Data-source queries are limited separately to about 3 per second. https://developers.notion.com/guides/mcp/rate-limits.md, https://developers.notion.com/reference/request-limits
- **Memory**: Notion MCP has its own cross-client memories (`notion-memory-search`). https://developers.notion.com/guides/mcp/overview

Trade-offs against in-repo markdown:

| | In-repo markdown | Notion via MCP |
|---|---|---|
| Versioning | git: diffs, blame, a PR review per change, tied to the code commit | Page history limited by plan; no link to the commit (above) |
| Agent access | Auto-loaded (CLAUDE.md, imports, rules) or found with grep; subagents get it for free | Only through MCP tool calls; never auto-loaded; costs rate-limited calls |
| Cloud threads / GitHub Actions | Present in the checkout | Cloud threads don't load the repo's `.mcp.json` (https://code.claude.com/docs/en/claude-projects.md); claude.ai connectors may still apply (**UNVERIFIED**) |
| Offline | Yes | No (hosted server) |
| Drift | Changes with the code in the same PR | Separate system; nothing ties an edit to code changes |
| Human editing / sharing | Editor or GitHub | Better: rich UI, comments, non-dev readers |

---

## 4. Capturing decisions made outside the repo

Documented hook primitives:
- **Stop** fires when the main agent finishes responding. Its input includes `last_assistant_message` and `transcript_path`. It can block (exit code 2 or `decision`), capped at 8 consecutive continuations. https://code.claude.com/docs/en/hooks.md
- **The docs name this exact pattern**: "Add a Stop hook that proposes updates: a `Stop` hook receives the path to the session transcript when Claude finishes responding, so a script can review the session and propose CLAUDE.md updates while the gap it exposed is fresh." https://code.claude.com/docs/en/large-codebases.md
- **SessionEnd** receives `transcript_path` and a `reason` (`clear`, `resume`, `logout`, `prompt_input_exit`, `other`). It cannot block. Its default timeout is 1.5 s, raisable to 60 s per hook or with `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS`. That is too short for an inline LLM summarization, so it should only hand off (for example, write a queue file). https://code.claude.com/docs/en/hooks.md
- **PreCompact**: stdout becomes instructions for the compaction summary. Use it to tell the summary to keep decisions. https://code.claude.com/docs/en/hooks.md
- Hook types are `command`, `http`, `mcp_tool`, `prompt` (30 s default) and `agent` (60 s default, experimental; can use Read/Grep). Command hooks support `async: true` and `asyncRewake`. https://code.claude.com/docs/en/hooks.md
- The transcript file "may lag the in-memory conversation". Prefer `last_assistant_message` on Stop. https://code.claude.com/docs/en/hooks.md
- **Lowest-cost alternative**: auto memory and `memory: project` already record "project context Claude can't derive from the code" without any hook. https://code.claude.com/docs/en/memory.md

GitHub-side decisions:
- `gh search issues --match comments`, `--include-prs` and `--search-type semantic|hybrid` search issue and PR bodies and comments. https://cli.github.com/manual/gh_search_issues and `gh search issues --help`
- GitHub search covers title, body and comments by default. The docs don't say whether PR *review (diff) comments* are included (**UNVERIFIED**). https://docs.github.com/en/search-github/searching-on-github/searching-issues-and-pull-requests
- `gh pr view --comments` prints a PR's comments *and reviews*. (gh 2.103.3 help)
- The Claude Code GitHub Action can run on a subscription via `CLAUDE_CODE_OAUTH_TOKEN` (`claude setup-token`; Pro, Max, Ultra, Team, Enterprise). So an `@claude`-triggered or merge-triggered workflow could write an ADR from PR discussion at $0 extra. A token is tied to the subscriber who created it. https://code.claude.com/docs/en/github-actions.md

---

## 5. Conventions for an agent-readable KB

- **AGENTS.md**: "A simple, open format for guiding coding agents", stewarded by the Agentic AI Foundation under the Linux Foundation. It recommends sections for overview, build/test, code style, testing and security. In nested files, "the closest AGENTS.md to the edited file wins". The site claims use by over 60k open-source projects. https://agents.md/. Claude Code reads it natively (section 1).
- **llms.txt** (Jeremy Howard, 2024-09-03): a markdown file with a required H1 and a blockquote summary, then H2 sections of `[name](url): notes` links, designed for use "at inference". It is a website convention. In a repo, the same shape works as a `docs/index.md` map, though I found no primary source that prescribes it for repos (**UNVERIFIED**). https://llmstxt.org/
- **ADRs**: "An ADR captures a single AD and its rationale. The collection … constitute its decision log", popularized by Michael Nygard in 2011. adr.github.io does not prescribe a folder; `docs/adr/` is convention only. https://adr.github.io/
- **Index-file pattern**: Anthropic's own memory uses a one-line-per-entry `MEMORY.md` index with topic files on demand, and recommends "structured note-taking" (a NOTES.md) for agents. https://code.claude.com/docs/en/memory.md, https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents
- **Anthropic's layout advice**: keep always-loaded CLAUDE.md small and move reference material to on-demand mechanisms (skills, path-scoped rules, MCP search). https://code.claude.com/docs/en/large-codebases.md

---

## Decision-relevant summary
1. Claude Code has no built-in doc index (Dec 2026). The official path is grep/find plus files, with any index exposed as MCP.
2. `@imports` load eagerly. Import only small always-needed files (GLOSSARY), and point to `docs/adr/` with a one-line-per-ADR index instead.
3. Auto memory is machine-local, but `memory: project` is in-repo and versionable. Cloud Projects have a separate memory.
4. qmd gives free local hybrid search plus MCP across many repos. It costs about 2 GB of models and `qmd update`/`embed` upkeep.
5. Notion MCP has no offline mode and no git link, keyword-style search, and rate-limited calls. Use it for human-facing docs; keep it out of the agents' source of truth.
6. Capture: a Stop hook that reviews the transcript is a documented pattern. SessionEnd has a 1.5–60 s budget, so it can only hand off. `gh search --search-type semantic` covers issue history.
