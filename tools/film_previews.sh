#!/usr/bin/env bash
# Films Previews (see GLOSSARY.md) in the real game, each from its plan: skills/<skill>/previews/<node>.cfg,
# or <skill>.cfg for the Skill itself, becomes the .ogv beside it. Film them again once their art, numbers or
# icon change.
#   tools/film_previews.sh [<plan>]...   (every plan by default, about 6 seconds each)
# tools/preview/stage.gd says how to write a plan. A new film is set as the Node's or the Skill's Preview in
# the editor.
# Opens a window while it films. Set GODOT as for tools/check.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
LIMIT=120 # seconds: the physics engine has hung once with two of these running side by side
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# run <what> <command...>: runs Godot within the limit, and shows its log when it fails.
run() {
	local what=$1
	shift
	if ! perl -e 'alarm shift; exec @ARGV' "$LIMIT" "$GODOT" "$@" >"$work/log" 2>&1 || grep -qE "SCRIPT ERROR|Unknown" "$work/log"; then
		cat "$work/log"
		echo "!! $what failed"
		exit 1
	fi
}

# The film is written in an empty project: the game's autoloads and window settings stay out of it.
mkdir "$work/film"
printf '[application]\nconfig/name="Preview"\n[display]\nwindow/size/viewport_width=784\nwindow/size/viewport_height=440\nwindow/dpi/allow_hidpi=false\n[editor]\nmovie_writer/video_quality=0.35\n' >"$work/film/project.godot"
cp tools/preview/film.gd "$work/film/film.gd"

plans=("$@")
((${#plans[@]} > 0)) || plans=(skills/*/previews/*.cfg)
for plan in "${plans[@]}"; do
	pictures="$work/$(basename "$plan" .cfg)"
	mkdir "$pictures"
	run "staging $plan" --path . --resolution 1568x880 --fixed-fps 60 --script res://tools/preview/stage.gd -- "$plan" "$pictures"
	film="$PWD/${plan%.cfg}.ogv"
	run "filming $plan" --path "$work/film" --resolution 784x440 --fixed-fps 30 --write-movie "$film" --script film.gd -- "$pictures"
	echo "${plan%.cfg}.ogv, $(($(stat -f %z "$film") / 1024)) KB"
done
