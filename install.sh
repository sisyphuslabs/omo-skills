#!/bin/sh
# Install the omo-skills skill for every agent found on this machine.
#   sh install.sh              install or refresh
#   sh install.sh --uninstall  remove what install.sh added
set -eu

repo=$(cd "$(dirname "$0")" && pwd -P)
skill=$repo/skills/omo-skills
name=omo-skills
mode=${1:-install}
seen=' '
case $mode in
install | --uninstall) ;;
*)
	printf 'usage: sh install.sh [--uninstall]\n' >&2
	exit 2
	;;
esac

say() { printf '%s\n' "$*"; }

# Keep the link out of `git status` when a skills directory is itself a git checkout:
# install lists it in .git/info/exclude, uninstall takes the line out again.
exclude_from_git() {
	dir=$1
	git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
	top=$(git -C "$dir" rev-parse --show-toplevel)
	[ "$(cd "$top" && pwd -P)" = "$(cd "$dir" && pwd -P)" ] || return 0
	file=$(git -C "$dir" rev-parse --git-path info/exclude)
	case $file in /*) ;; *) file=$dir/$file ;; esac
	if [ "$mode" = --uninstall ]; then
		[ -f "$file" ] || return 0
		grep -vx "/$name" "$file" >"$file.tmp" || true
		mv "$file.tmp" "$file"
		return 0
	fi
	mkdir -p "$(dirname "$file")"
	grep -qx "/$name" "$file" 2>/dev/null || printf '/%s\n' "$name" >>"$file"
}

# Symlink the skill into a skills directory. Two paths that resolve to the same
# directory (~/.claude/skills -> ~/.agents/skills) get one link.
link_into() {
	dir=$1
	if [ "$mode" = --uninstall ] && [ ! -d "$dir" ]; then return 0; fi
	mkdir -p "$dir"
	real=$(cd "$dir" && pwd -P)
	case $seen in *" $real "*) return 0 ;; esac
	seen="$seen$real "
	target=$real/$name
	if [ "$mode" = --uninstall ]; then
		[ -L "$target" ] && rm "$target" && say "removed $target"
		exclude_from_git "$real"
		return 0
	fi
	if [ -e "$target" ] && [ ! -L "$target" ]; then
		say "skipped $target: a real directory is already there"
		return 0
	fi
	ln -sfn "$skill" "$target"
	exclude_from_git "$real"
	say "linked $target"
}

# Aside loads user skills from plain directories, so it gets a copy that every
# install (and `omo-skills update`) refreshes.
copy_into() {
	dir=$1
	target=$dir/$name
	if [ "$mode" = --uninstall ]; then
		[ -f "$target/.omo-skills-copy" ] && rm -rf "$target" && say "removed $target"
		return 0
	fi
	if [ -e "$target" ] && [ ! -f "$target/.omo-skills-copy" ]; then
		say "skipped $target: not a copy made by omo-skills"
		return 0
	fi
	rm -rf "$target"
	mkdir -p "$target"
	cp -R "$skill/." "$target/"
	printf 'Copied from %s by install.sh; re-run it to refresh.\n' "$repo" >"$target/.omo-skills-copy"
	say "copied $target"
}

[ -d "$HOME/.agents" ] && link_into "$HOME/.agents/skills"
[ -d "$HOME/.claude" ] && link_into "$HOME/.claude/skills"
[ -d "$HOME/.codex" ] && link_into "$HOME/.codex/skills"
[ -d "$HOME/.aside/u/0/skills" ] && copy_into "$HOME/.aside/u/0/skills/user"

bin=$HOME/.local/bin/$name
if [ "$mode" = --uninstall ]; then
	if [ -L "$bin" ]; then
		rm "$bin"
		say "removed $bin"
	fi
else
	mkdir -p "$HOME/.local/bin"
	ln -sfn "$skill/scripts/$name" "$bin"
	say "linked $bin"
	case :$PATH: in *":$HOME/.local/bin:"*) ;; *) say "note: add ~/.local/bin to PATH, or call $skill/scripts/$name directly" ;; esac
fi
