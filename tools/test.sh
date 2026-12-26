#!/usr/bin/env bash
# Runs the GUT tests as fast as the Mac can step them. Usage: tools/test.sh [<subject>]...
# With no subject it runs every test; `tools/test.sh burrow wind_up` runs tests/test_burrow.gd and
# tests/test_wind_up.gd.
# --fixed-fps lets game time run ahead of the clock: every frame passes 1/60 s, however soon the next one
# comes, so a test that waits 4 s of game time doesn't take 4 s.
# The files are split into parts, each a Godot of its own, half as many at once as the Mac has cores. A part
# is a run of files that follow each other by name, so every file still runs after the ones it always ran
# after. Each part has a home folder of its own: a test that writes to user:// meets no other part's files,
# nor the developer's own Save. Only a part that fails shows its output; the totals are of all parts.
# The two worker threads come from an override.cfg next to project.godot, removed on exit: with one thread
# per core, the physics of these tiny worlds costs more in threads waking up than in work. When an
# override.cfg is already there (the developer's own, or another run's) it stays as it is.
# Set GODOT to use a Godot binary that isn't on PATH as `godot`.
set -uo pipefail
cd "$(dirname "$0")/.."
export GODOT="${GODOT:-godot}"
PART=7 # files in a part: fewer cost more in Godots starting, more leave the last part running alone

files=()
for subject in "$@"; do
	subject=${subject##*/}
	subject=${subject#test_}
	file=tests/test_${subject%.gd}.gd
	[[ -f "$file" ]] || { echo "!! no $file" >&2; exit 1; }
	files+=("$file")
done
(($# > 0)) || files=(tests/test_*.gd)
cores=$(getconf _NPROCESSORS_ONLN)
at_once=$((cores > 3 ? cores / 2 : 1))

work=$(mktemp -d)
export work
ours=
trap 'rm -rf "$work"; [[ -z "$ours" ]] || rm -f override.cfg' EXIT
# noclobber makes looking for the file and writing it one step, so two runs can't both think it is theirs.
if (set -o noclobber; printf '; tools/test.sh wrote this for its run\n[threading]\nworker_pool/max_threads=2\n' \
	>override.cfg) 2>/dev/null; then
	ours=yes
fi

# run_part <file>...: one Godot with these files, its output and exit status kept under the first one's name.
# No config file: .gutconfig.json's `dirs` would add every other test.
run_part() {
	local part=$work/${1##*/} tests status=0
	mkdir -p "$part/home"
	tests=$(printf ',res://%s' "$@")
	HOME=$part/home "$GODOT" --headless --fixed-fps 60 --path . -s addons/gut/gut_cmdln.gd \
		-gconfig= "-gtest=${tests#,}" -gexit >"$part/log" 2>&1 || status=$?
	echo "$status" >"$part/status"
}
export -f run_part
printf '%s\0' "${files[@]}" | xargs -0 -n "$PART" -P "$at_once" bash -c 'run_part "$@"' _

# total <name>: the sum of that line of GUT's totals over all parts
total() {
	sed $'s/\x1b\\[[0-9;]*m//g' "$work"/*/log | awk -v name="$1" 'index($0, name) == 1 { sum += $NF } END { print sum + 0 }'
}
failed=0
for part in "$work"/*/; do
	[[ "$(cat "$part/status" 2>/dev/null)" == 0 ]] && continue
	failed=1
	cat "$part/log"
done
# A file that GUT couldn't read is left out of its totals, and a part may end early without saying so.
ran=$(total Scripts)
if ((ran != ${#files[@]})); then
	echo "!! only $ran of ${#files[@]} test files ran"
	failed=1
fi
echo "Passing Tests $(total "Passing Tests"), Failing Tests $(total "Failing Tests"), in $ran files"
((failed == 0)) && echo "All tests passed"
exit "$failed"
