#!/usr/bin/env bash
# Makes a Preview (see GLOSSARY.md) out of a screen recording, from an iPhone or this Mac:
#   tools/make_preview.sh <recording> <start in seconds> <length in seconds> <film.ogv>
# such as: tools/make_preview.sh ~/Downloads/burrow.mov 2.5 5 skills/burrow/previews/plough.ogv
# Then set it as the Node's Preview in the editor. Godot plays Ogg Theora only, so Godot writes the film.
# Needs macOS and opens a small window while it films. Set GODOT as for tools/check.sh.
set -euo pipefail
if (($# != 4)); then
	sed -n '3,4p' "$0"
	exit 1
fi
here=$(cd "$(dirname "$0")" && pwd)
GODOT="${GODOT:-godot}"
mkdir -p "$(dirname "$4")"
film=$(cd "$(dirname "$4")" && pwd)/$(basename "$4")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/pictures"
swift "$here/preview/frames.swift" "$1" "$2" "$3" "$work/pictures"
# An empty project of its own: the game's autoloads and window settings stay out of the film.
printf '[application]\nconfig/name="Preview"\n[display]\nwindow/size/viewport_width=784\nwindow/size/viewport_height=440\nwindow/dpi/allow_hidpi=false\n[editor]\nmovie_writer/video_quality=0.6\n' >"$work/project.godot"
cp "$here/preview/film.gd" "$work/film.gd"
"$GODOT" --path "$work" --resolution 784x440 --fixed-fps 30 --write-movie "$film" --script film.gd -- "$work/pictures" >"$work/log" 2>&1 || { cat "$work/log"; exit 1; }
[[ -s "$film" ]] || { cat "$work/log"; exit 1; }
echo "$film, $(($(stat -f %z "$film") / 1024)) KB"
