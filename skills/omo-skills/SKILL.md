---
name: omo-skills
description: "Use the skills and memory of omo (oh-my-openagent) from any other agent: Claude Code, Codex, Aside and the rest. MUST USE at the start of every non-trivial task to load the user's omo memory, before asking the user anything that memory may already answer, and whenever the task matches one of omo's skills (git, github, frontend, debugging, refactor, programming, browser, visual-qa, ulw-loop, ulw-research and more). It resolves the omo installed right now, so skills follow every omo update. omo itself already loads all of this; skip it when you are omo."
---

# omo-skills

omo keeps two things other agents never see on their own: a set of working skills that ships with every omo release, and a git-backed memory of the user (preferences, standing orders, people, project history). The `omo-skills` command reads both from the omo installed on this machine at the moment you call it. When omo updates, the next call returns the new skills; nothing here holds a copy.

Run it as `omo-skills <command>`. If it is not on PATH, run `<this skill's directory>/scripts/omo-skills <command>`.

## At the start of a task

1. Run `omo-skills memory`. It prints the always-on memory blocks (`system/`): who the user is, what they told agents never to do, their standing orders. omo puts exactly these into every prompt, so read all of it before you plan.
2. Run `omo-skills list` and pick every skill whose description matches the task, then `omo-skills show <skill>` for each one and follow it.
3. Before asking the user anything, run `omo-skills recall <words>` with the names, repos, errors or topics involved. Read a hit with `omo-skills read <path>`. Ask only when memory has no answer.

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
