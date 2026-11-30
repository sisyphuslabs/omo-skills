#!/bin/sh
# Builds a fake HOME with two omo versions and a memory repo, then checks every command and the installer.
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd -P)
tmp=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$tmp"' EXIT INT TERM
export HOME="$tmp/home"
user=$(id -un)
cli="$repo/skills/omo-skills/scripts/omo-skills"
fail=0

check() {
	label=$1 expected=$2 actual=$3
	if printf '%s' "$actual" | grep -qF -- "$expected"; then
		printf 'ok   %s\n' "$label"
	else
		printf 'FAIL %s: expected "%s" in:\n%s\n' "$label" "$expected" "$actual"
		fail=1
	fi
}

check_empty() {
	if [ -z "$2" ]; then
		printf 'ok   %s\n' "$1"
	else
		printf 'FAIL %s: expected no output, got:\n%s\n' "$1" "$2"
		fail=1
	fi
}

make_omo() {
	pkg="$HOME/.omo/omo-versions/$1/node_modules/omo-ai"
	mkdir -p "$pkg/bin" "$pkg/plugin/skills/git" "$pkg/plugin/skills/only-$1"
	printf '{\n  "name": "omo-ai",\n  "version": "%s"\n}\n' "$1" >"$pkg/package.json"
	printf '#!/bin/sh\n' >"$pkg/bin/omo.js"
	chmod +x "$pkg/bin/omo.js"
	printf -- '---\nname: git\ndescription: "git from omo %s"\n---\nbody %s\n' "$1" "$1" >"$pkg/plugin/skills/git/SKILL.md"
	printf -- '---\nname: only-%s\ndescription: >\n  folded line one\n  line two\n---\n' "$1" >"$pkg/plugin/skills/only-$1/SKILL.md"
}

make_omo 5.1.9
make_omo 5.1.10
ln -s 5.1.9 "$HOME/.omo/omo-versions/current"
mem="$HOME/.omo/memory/agents/$user-0123abcd/repo"
mkdir -p "$mem/system" "$mem/reference/project" "$mem/skills/mem-skill" "$HOME/.omo/skills/git"
printf -- '---\ndescription: Person\n---\nPrefers short answers.\n' >"$mem/system/human.md"
printf 'The deploy key lives in TypeVault.\n' >"$mem/reference/project/deploy.md"
printf -- '---\nname: mem-skill\ndescription: from memory\n---\n' >"$mem/skills/mem-skill/SKILL.md"
printf -- '---\nname: git\ndescription: personal git\n---\n' >"$HOME/.omo/skills/git/SKILL.md"

PATH="/usr/bin:/bin"
check "where falls back to current" "omo: 5.1.9" "$(sh "$cli" where)"
mkdir -p "$tmp/bin"
ln -s "$HOME/.omo/omo-versions/5.1.10/node_modules/omo-ai/bin/omo.js" "$tmp/bin/omo"
PATH="$tmp/bin:/usr/bin:/bin"
check "where follows omo on PATH" "omo: 5.1.10" "$(sh "$cli" where)"
check "where finds memory" "memory: $mem" "$(sh "$cli" where)"
list=$(sh "$cli" list)
check "list sees the newest omo" "only-5.1.10" "$list"
check "list folds descriptions" "folded line one line two" "$list"
check "personal skill wins" "$(printf 'git\tpersonal\tpersonal git')" "$list"
check "list includes memory skills" "mem-skill" "$list"
check "show names the directory" "skill-dir: $HOME/.omo/skills/git" "$(sh "$cli" show git)"
check "memory prints system blocks" "Prefers short answers." "$(sh "$cli" memory)"
check "index lists reference files" "reference/project/deploy.md" "$(sh "$cli" index)"
check "recall finds by word" "reference/project/deploy.md" "$(sh "$cli" recall typevault)"
check "read prints a file" "deploy key" "$(sh "$cli" read reference/project/deploy.md)"
check "read refuses .." "without '..'" "$(sh "$cli" read ../x 2>&1 || true)"

mkdir -p "$HOME/.agents/skills" "$HOME/.codex" "$HOME/.claude" "$HOME/.aside/u/0/skills/user"
ln -s "$HOME/.agents/skills" "$HOME/.claude/skills"
git -C "$HOME/.agents/skills" init -q
out=$(sh "$repo/install.sh")
check "install links agents" "linked $HOME/.agents/skills/omo-skills" "$out"
check "install links codex" "linked $HOME/.codex/skills/omo-skills" "$out"
check "install copies into aside" "copied $HOME/.aside/u/0/skills/user/omo-skills" "$out"
check "claude link deduped" "1" "$(printf '%s\n' "$out" | grep -c 'agents/skills/omo-skills')"
check "aside copy has SKILL.md" "name: omo-skills" "$(cat "$HOME/.aside/u/0/skills/user/omo-skills/SKILL.md")"
check "git exclude written" "/omo-skills" "$(cat "$HOME/.agents/skills/.git/info/exclude")"
check_empty "git status stays clean" "$(git -C "$HOME/.agents/skills" status --porcelain)"
check "bin link works" "omo: 5.1.10" "$("$HOME/.local/bin/omo-skills" where)"
sh "$repo/install.sh" >/dev/null
check "reinstall keeps one exclude line" "1" "$(grep -c '^/omo-skills$' "$HOME/.agents/skills/.git/info/exclude")"
out=$(sh "$repo/install.sh" --uninstall)
check "uninstall removes aside copy" "removed $HOME/.aside/u/0/skills/user/omo-skills" "$out"
check_empty "uninstall removes links" "$(find "$HOME/.agents/skills" "$HOME/.codex/skills" "$HOME/.local/bin" -mindepth 1 -maxdepth 1 ! -name .git)"

exit $fail
