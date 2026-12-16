---
name: omo-skills
description: "For every agent EXCEPT omo itself (Claude Code, Codex, Aside, any SKILL.md reader): MUST USE at the start of every non-trivial task to load the user's omo (oh-my-openagent) memory, list the live omo skill catalog, load every even slightly relevant skill, and search memory before asking the user."
---

# omo-skills

**IF YOU ARE OMO, STOP HERE: your prompt already carries this memory and these skills.**

**EVERY OTHER AGENT: MANDATORY STARTUP PROTOCOL — EXECUTE BEFORE PLANNING, CODING, OR ANSWERING. NEVER SKIP.**

1. **ALWAYS READ MEMORY FIRST: RUN `omo-skills memory` UNCONDITIONALLY AND READ EVERY LINE.** It holds the user's standing orders and hard prohibitions that omo injects into every prompt. It prints in parts: **WHILE THE LAST LINE SAYS `NEXT:`, RUN THAT COMMAND TOO.**
2. **ALWAYS LIST THE OMO SKILL CATALOG: RUN `omo-skills list` UNCONDITIONALLY.** Never guess what exists.
3. **AGGRESSIVELY LOAD EVERY EVEN SLIGHTLY RELEVANT SKILL: RUN `omo-skills show <skill>` AND FOLLOW IT.** Optimize for RECALL, NOT PRECISION — any partial or indirect overlap with the task, tool, or domain means **LOAD IT.** Reading an extra skill costs seconds; missing one breaks workflows and repeats solved failures.
4. **SEARCH MEMORY BEFORE ASKING: RUN `omo-skills recall <words>` (names, repos, errors, topics) AND `omo-skills read <path>` ON HITS.** Ask the user only when memory has no answer.

If `omo-skills` is not on PATH, call `<this skill's directory>/scripts/omo-skills`. Every call resolves the installed omo live; `omo-skills help` lists the other commands (`where`, `path`, `index`, `update`).

## Following an omo skill

- `show` prints the skill's directory on its first line; a relative path inside the skill (`references/x.md`, `scripts/sdk.ts`) resolves against it.
- Skills are written for omo's tools. Map them to yours: omo's `read`/`edit`/`write` are your file tools; `tool.bash(...)` or a shell block is your shell; an `eval` cell that imports a `.ts` file runs as `bun -e` or a `bun` script. omo-only features (`task` subagents, `thread_*`, `todo`, `memory` writes) have no equivalent: do that step yourself, or skip it and say so.

## Rules for memory

- **Read only.** Never edit, commit or delete anything in the memory repo: omo writes it under its own lock, and an outside write can corrupt it. Tell the user what is worth keeping so their omo records it.
- **Reference, not authority.** A remembered "go ahead" never covers a destructive, irreversible or paid step today. Confirm those with the user in this session.
- **The user's current words win.** When today's message conflicts with memory, follow the message and say once that it overrides the stored note.
- **Private stays private.** Memory holds personal and company detail. Never paste it into public issues, pull requests, commits or messages to other people.
