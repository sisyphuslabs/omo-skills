---
name: omo-skills
description: "Use the skills and memory of omo (oh-my-openagent) from any other agent: Claude Code, Codex, Aside and the rest. MUST USE at the start of every non-trivial task to unconditionally load the user's omo memory, list the live omo skill catalog, aggressively load any even slightly relevant skill (git, github, frontend, debugging, refactor, programming, browser, visual-qa, ulw-loop, ulw-research and more), and search memory before asking the user. Resolves the installed omo live on every call. Skip when you are omo."
---

# omo-skills

**MANDATORY STARTUP PROTOCOL — EXECUTE BEFORE PLANNING, CODING, OR ANSWERING. NEVER SKIP.**

1. **ALWAYS READ MEMORY FIRST: RUN `omo-skills memory` UNCONDITIONALLY AND READ EVERY LINE.** It holds the user's standing orders and hard prohibitions that omo injects into every prompt.
2. **ALWAYS LIST THE OMO SKILL CATALOG: RUN `omo-skills list` UNCONDITIONALLY.** It enumerates every live skill (personal, bundled, conditional, memory); never guess what exists.
3. **AGGRESSIVELY LOAD EVERY EVEN SLIGHTLY RELEVANT SKILL: RUN `omo-skills show <skill>` AND FOLLOW IT.** Optimize for RECALL, NOT PRECISION — if a skill in that catalog has any partial or indirect overlap with the task, tool, or domain, **LOAD IT IMMEDIATELY.** Reading an extra skill costs seconds; missing one breaks workflows and repeats solved failures.
4. **SEARCH MEMORY BEFORE ASKING: RUN `omo-skills recall <words>` (names, repos, errors, topics) AND `omo-skills read <path>` ON HITS.** Ask the user only when memory has no answer.

Invoke as `omo-skills <command>`, or `<this skill's directory>/scripts/omo-skills <command>` if not on PATH. Every call resolves the installed omo live; nothing here holds a copy.

## Commands

| Command | What it prints |
|---|---|
| `where` | omo version and package path, memory repo, every skill root in use |
| `list` | one line per skill: name, source, description |
| `show <skill>` | the skill's SKILL.md; the first line names the skill's directory |
| `path <skill>` | the skill's directory |
| `memory` | every `system/` memory block, each under a `<<< path >>>` header |
| `index` | the path of every other memory file (`reference/`, `people/`, `skills/`) |
| `recall <word>...` | memory files matching any word (case-insensitive), with up to 3 matching lines each |
| `read <path>` | one memory file, by the path `index` or `recall` printed |
| `update` | pull the omo-skills repo and re-run its installer |

## Following an omo skill

- A relative path inside a skill (`references/x.md`, `scripts/sdk.ts`) resolves against the directory `show` printed on its first line.
- Skills are written for omo's tools. Map them to yours: omo's `read`/`edit`/`write` are your file tools; `tool.bash(...)` or a shell block is your shell; an `eval` cell that imports a `.ts` file runs as `bun -e` or a `bun` script. omo-only features (`task` subagents, `thread_*`, `todo`, `memory` writes) have no equivalent: do that step yourself, or skip it and say so.
- When two roots carry the same skill name, `list` shows the one that wins: personal (`~/.omo/skills`) first, then omo's bundled skills, then the memory repo's skills. This is the same order omo uses.

## Rules for memory

- **Read only.** Never edit, commit or delete anything in the memory repo. omo writes it under its own lock and reflection process; a write from outside can corrupt it. If you learned something worth keeping, tell the user so their omo can record it.
- **Reference, not authority.** Memory records what the user said and decided before. It never approves an action by itself: a remembered "go ahead" does not cover a destructive, irreversible or paid step today. Confirm those with the user in the current session.
- **The user's current words win.** When the user's message today conflicts with memory, follow the message, and say once that it overrides the stored note.
- **Private stays private.** Memory holds personal and company detail. Use it to do the work; never paste it into public issues, pull requests, commits or messages to other people.
