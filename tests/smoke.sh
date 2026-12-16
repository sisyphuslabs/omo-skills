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

check_eq() {
	if [ "$2" = "$3" ]; then
		printf 'ok   %s\n' "$1"
	else
		printf 'FAIL %s: expected "%s", got "%s"\n' "$1" "$2" "$3"
		fail=1
	fi
}

check_empty() { check_eq "$1" "" "$2"; }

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
printf -- '---\nexpires: 2000-01-01\n---\nGone since 2000.\n' >"$mem/system/old.md"
printf -- '---\nexpires: 2999-01-01T00:00:00Z\n---\nStill live.\n' >"$mem/system/live.md"
printf -- '---\nexpires: 2000-01-01T00:00:00+09:00\n---\nOffset kept.\n' >"$mem/system/offset.md"
printf 'typevault\ntypevault\n' >"$mem/reference/project/a..b.md"
long=$(printf '가나다라 %.0s' 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30)
mkdir -p "$HOME/.omo/skills/hangul"
printf -- '---\nname: hangul\ndescription: %s\n---\n' "$long" >"$HOME/.omo/skills/hangul/SKILL.md"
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
memory=$(sh "$cli" memory)
check "memory prints system blocks" "Prefers short answers." "$memory"
check "memory keeps an unexpired block" "Still live." "$memory"
check "memory keeps an expiry it cannot compare" "Offset kept." "$memory"
check_eq "memory skips an expired block" "0" "$(printf '%s\n' "$memory" | grep -c 'Gone since 2000' || true)"
check_eq "memory in one part has no trailer" "0" "$(printf '%s\n' "$memory" | grep -c '^\[part ' || true)"
part1=$(OMO_SKILLS_PART_BYTES=60 sh "$cli" memory)
check "memory part names the next command" "NEXT: omo-skills memory 2" "$part1"
parts=$(printf '%s\n' "$part1" | sed -n 's/^\[part 1 of \([0-9]*\)\..*/\1/p')
all=$(i=1; while [ "$i" -le "$parts" ]; do OMO_SKILLS_PART_BYTES=60 sh "$cli" memory "$i" | grep -v -e '^\[part ' -e '(continued)$'; i=$((i + 1)); done)
check_eq "memory parts add up to the whole" "$memory" "$all"
check "memory last part says so" "End of memory." "$(OMO_SKILLS_PART_BYTES=60 sh "$cli" memory "$parts")"
check "memory refuses a part past the end" "memory has $parts part(s)" "$(OMO_SKILLS_PART_BYTES=60 sh "$cli" memory $((parts + 1)) 2>&1 || true)"
check "index counts files per directory" "$(printf 'reference/project/\t2')" "$(sh "$cli" index)"
check "index lists a directory" "reference/project/deploy.md" "$(sh "$cli" index reference/project)"
check "index refuses .." "without '..'" "$(sh "$cli" index ../x 2>&1 || true)"
recall=$(sh "$cli" recall typevault)
check "recall finds by word" "reference/project/deploy.md" "$recall"
check_eq "recall puts the most matches first" "== reference/project/a..b.md" "$(printf '%s\n' "$recall" | head -n 1)"
check_empty "recall prints nothing for no match" "$(sh "$cli" recall zzzznomatch)"
i=1
while [ "$i" -le 25 ]; do
	printf 'needle\n' >"$mem/reference/n$i.md"
	i=$((i + 1))
done
check "recall says how many files it left out" "[20 of 25 matching files shown" "$(sh "$cli" recall needle)"
check_eq "recall shows 20 files" "20" "$(sh "$cli" recall needle | grep -c '^== ')"
check "read allows dots in a file name" "typevault" "$(sh "$cli" read reference/project/a..b.md)"
clipped=$(LC_ALL=C sh "$cli" list | grep '^hangul')
check_eq "list cuts a long description at a space" "$(printf '%s' "$long" | cut -d ' ' -f 1-15)" "$(printf '%s' "$clipped" | cut -f 3)"
check "read prints a file" "deploy key" "$(sh "$cli" read reference/project/deploy.md)"
check "read refuses .." "without '..'" "$(sh "$cli" read ../x 2>&1 || true)"

mkdir -p "$HOME/.agents" "$HOME/.codex"
sh "$repo/install.sh" --uninstall >/dev/null
check_eq "uninstall on a clean home exits 0" "0" "$?"
check_empty "uninstall creates nothing" "$(find "$HOME/.agents" "$HOME/.codex" -mindepth 1)"
sh "$repo/install.sh" --bogus >/dev/null 2>&1 && code=0 || code=$?
check_eq "unknown argument exits 2" "2" "$code"
check_empty "unknown argument installs nothing" "$(find "$HOME/.agents" "$HOME/.codex" -mindepth 1)"

mkdir -p "$HOME/.agents/skills" "$HOME/.codex" "$HOME/.claude" "$HOME/.aside/u/0/skills/user"
ln -s "$HOME/.agents/skills" "$HOME/.claude/skills"
git -C "$HOME/.agents/skills" init -q
out=$(sh "$repo/install.sh")
check "install links agents" "linked $HOME/.agents/skills/omo-skills" "$out"
check "install links codex" "linked $HOME/.codex/skills/omo-skills" "$out"
check "install copies into aside" "copied $HOME/.aside/u/0/skills/user/omo-skills" "$out"
check_eq "claude link deduped" "1" "$(printf '%s\n' "$out" | grep -c 'agents/skills/omo-skills')"
check "aside copy has SKILL.md" "name: omo-skills" "$(cat "$HOME/.aside/u/0/skills/user/omo-skills/SKILL.md")"
check "git exclude written" "/omo-skills" "$(cat "$HOME/.agents/skills/.git/info/exclude")"
check_empty "git status stays clean" "$(git -C "$HOME/.agents/skills" status --porcelain)"
check "bin link works" "omo: 5.1.10" "$("$HOME/.local/bin/omo-skills" where)"
sh "$repo/install.sh" >/dev/null
check_eq "reinstall keeps one exclude line" "1" "$(grep -c '^/omo-skills$' "$HOME/.agents/skills/.git/info/exclude")"
out=$(sh "$repo/install.sh" --uninstall)
check "uninstall removes aside copy" "removed $HOME/.aside/u/0/skills/user/omo-skills" "$out"
check_eq "uninstall removes the exclude line" "0" "$(grep -c '^/omo-skills$' "$HOME/.agents/skills/.git/info/exclude" || true)"
check_empty "uninstall removes links" "$(find "$HOME/.agents/skills" "$HOME/.codex/skills" "$HOME/.local/bin" -mindepth 1 -maxdepth 1 ! -name .git)"

exit $fail
