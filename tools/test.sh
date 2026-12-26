#!/usr/bin/env bash
# Runs the GUT tests as fast as the Mac can step them. Usage: tools/test.sh [<subject>]...
# With no subject it runs every test; `tools/test.sh burrow wind_up` runs tests/test_burrow.gd and
# tests/test_wind_up.gd.
# --fixed-fps lets game time run ahead of the clock: every frame passes 1/60 s, however soon the next one
# comes, so a test that waits 4 s of game time doesn't take 4 s.
# The two worker threads come from an override.cfg next to project.godot, removed on exit: with one thread
# per core, the physics of these tiny worlds costs more in threads waking up than in work. When an
# override.cfg is already there (the developer's own, or another run's) it stays as it is.
# Set GODOT to use a Godot binary that isn't on PATH as `godot`.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

# No config file when tests are named: .gutconfig.json's `dirs` would add every other test.
args=()
if (($# > 0)); then
	files=()
	for subject in "$@"; do
		subject=${subject##*/}
		subject=${subject#test_}
		file=tests/test_${subject%.gd}.gd
		[[ -f "$file" ]] || { echo "!! no $file" >&2; exit 1; }
		files+=("res://$file")
	done
	args=(-gconfig= "-gtest=$(IFS=,; echo "${files[*]}")" -gexit)
fi

# noclobber makes looking for the file and writing it one step, so two runs can't both think it is theirs.
if (set -o noclobber; printf '; tools/test.sh wrote this for its run\n[threading]\nworker_pool/max_threads=2\n' \
	>override.cfg) 2>/dev/null; then
	trap 'rm -f override.cfg' EXIT
fi
"$GODOT" --headless --fixed-fps 60 --path . -s addons/gut/gut_cmdln.gd ${args[@]+"${args[@]}"}
