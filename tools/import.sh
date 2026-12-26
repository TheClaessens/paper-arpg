#!/usr/bin/env bash
# Imports the project's assets. In a checkout never imported before, such as a new git worktree, it first
# copies the imported files of the worktree that has most of them: importing them all again compresses every
# texture anew, minutes of work for every core. Godot compares each copied file's checksums with its source
# and imports again whatever differs. Only .godot/imported is copied; Godot rebuilds the rest in seconds.
# Set GODOT to use a Godot binary that isn't on PATH as `godot`.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export LC_ALL=C # one sort order for sort and comm

seed() {
	local here wanted tree count best="" most=0 part=.godot/imported.$$
	here=$(pwd -P)
	# The files the import should give, by the names in the tracked .import files.
	wanted=$(git grep -hoE '^path[^=]*="res://\.godot/imported/[^"]+' -- '*.import' | sed 's|.*/||' | sort -u)
	while IFS= read -r tree; do
		[[ "$tree" != "$here" && -d "$tree/.godot/imported" ]] || continue
		count=$(comm -12 <(echo "$wanted") <(ls "$tree/.godot/imported" | sort) | wc -l)
		((count > most)) && most=$count best=$tree
	done < <(git worktree list --porcelain | sed -n 's/^worktree //p')
	[[ -n "$best" ]] || return 0
	echo "import: starting from $best ($((most)) of $(wc -l <<<"$wanted" | tr -d ' ') files)"
	mkdir -p .godot
	# -c shares the blocks on disk (macOS). Copied beside its place and then moved, so a copy cut short is
	# never taken for a whole one.
	if cp -cR "$best/.godot/imported" "$part" 2>/dev/null \
		|| { rm -rf "$part"; cp -R "$best/.godot/imported" "$part"; }; then
		mv "$part" .godot/imported
	else
		rm -rf "$part"
		echo "import: the copy failed, so everything is imported anew"
	fi
}

[[ -d .godot/imported ]] || seed
"$GODOT" --headless --path . --import
