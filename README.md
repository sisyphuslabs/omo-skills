# omo-skills

omo-skills lets Claude Code, Codex, Aside and any other agent that reads `SKILL.md` files use what [omo](https://github.com/code-yeongyu/oh-my-openagent) already knows on the same machine: the skills that ship with omo and the user's omo memory. It copies none of them. Every call asks the installed omo where its skills and memory live, so after `omo update` the other agents read the new skills on their next call.

[![CI](https://github.com/sisyphuslabs/omo-skills/actions/workflows/ci.yml/badge.svg)](https://github.com/sisyphuslabs/omo-skills/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/sisyphuslabs/omo-skills)](https://github.com/sisyphuslabs/omo-skills/releases)
[![License: MIT](https://img.shields.io/github/license/sisyphuslabs/omo-skills)](LICENSE)

## Install

You need omo installed on the machine and a POSIX shell with git. Nothing else.

```sh
git clone https://github.com/sisyphuslabs/omo-skills ~/.local/share/omo-skills
sh ~/.local/share/omo-skills/install.sh
```

The installer looks for each agent's home directory and installs only where one exists:

| Agent | Where the skill goes |
|---|---|
| Claude Code | `~/.claude/skills/omo-skills` (symlink) |
| Codex | `~/.codex/skills/omo-skills` (symlink) |
| Shared agent skills | `~/.agents/skills/omo-skills` (symlink) |
| Aside | `~/.aside/u/0/skills/user/omo-skills` (copy, refreshed on every install) |

It also links the `omo-skills` command into `~/.local/bin`. When two of those directories are the same folder, the folder gets one link.

A skills directory that is a git checkout gets the link listed in its `.git/info/exclude`, so `git status` there shows nothing new. Run the installer again at any time; `sh install.sh --uninstall` removes everything it added.

To update omo-skills itself, run `omo-skills update`. You rarely need to: the skills and memory come from omo, not from this repo.

## Quickstart

```console
$ omo-skills where
omo: 5.1.90 (~/.omo/omo-versions/5.1.90/node_modules/omo-ai)
memory: ~/.omo/memory/agents/<you>-<id>/repo
skills[personal]: ~/.omo/skills
skills[omo]: ~/.omo/omo-versions/5.1.90/node_modules/omo-ai/plugin/skills
skills[omo-conditional]: ~/.omo/omo-versions/5.1.90/node_modules/omo-ai/plugin/skills-conditional
skills[memory]: ~/.omo/memory/agents/<you>-<id>/repo/skills

$ omo-skills show github | head -3
<!-- skill-dir: ~/.omo/omo-versions/5.1.90/node_modules/omo-ai/plugin/skills/github -->
---
name: github
```

An agent rarely types these itself. The installed skill tells it to load `omo-skills memory` when a task starts, to pick matching skills from `omo-skills list`, and to run `omo-skills recall <words>` before it asks the user something memory may already answer.

| Command | What it prints |
|---|---|
| `where` | omo version, memory repo, every skill root in use |
| `list` | one line per skill: name, source, description |
| `show <skill>` | the skill's `SKILL.md`, its directory on the first line |
| `path <skill>` | the skill's directory |
| `memory [part]` | the always-on memory blocks (`system/`) that omo puts in every prompt, minus expired ones, in parts that fit an agent's output limit; each part names the next |
| `index [dir]` | how many other memory files each directory holds, or the files under one directory |
| `recall <word>...` | memory files that match any word, most matches first, with the matching lines |
| `read <path>` | one memory file |
| `update` | pull this repo and re-run the installer |

## How it finds omo

The `omo` on your PATH decides, because that is the omo you launch. The command follows its symlinks to the `omo-ai` package and reads `plugin/skills` there. If no `omo` is on PATH, it falls back to `~/.omo/omo-versions/current`, then to the highest version installed under `~/.omo/omo-versions`.

Skills come from four roots, and the first root that has a name wins, the same order omo uses: your personal skills in `~/.omo/skills`, the skills bundled with omo, omo's conditional skills, then the skills your omo memory has learned.

Memory is the repo at `~/.omo/memory/agents/<your user name>-<8 hex>/repo`. Set `OMO_MEMORY_DIR` to read a different one.

## Memory is read-only

omo writes its memory under a lock and through its own reflection runs, and a commit from another process can break both. omo-skills therefore only reads. When another agent learns something worth keeping, the skill tells it to hand the fact to the user so their omo can record it.

The skill also tells agents to treat memory as reference. A remembered "go ahead" does not approve a destructive or paid step today, the user's current message beats a stored note, and nothing from memory goes into a public issue, pull request or commit.

## Development

```sh
sh tests/smoke.sh
shellcheck -s sh skills/omo-skills/scripts/omo-skills install.sh tests/smoke.sh
```

The smoke test builds a fake home with two omo versions and a memory repo, then runs every command and the installer against it. CI runs both on every push.

## License

[MIT](LICENSE)
