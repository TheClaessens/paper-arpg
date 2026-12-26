#!/usr/bin/env bash
# Exports a debug build with the iOS preset, installs it on the paired iPhone and launches it.
# The editor's Remote Debug button does the same with the debugger attached; this is for runs
# from the terminal. Set GODOT to use a Godot binary that isn't on PATH as `godot`.
#
# Known failures and their fixes:
# - "Cannot export project with preset iOS due to configuration errors" (no reason given):
#   open the preset in the editor's Export dialog, which lists the reasons. One seen so far:
#   rendering/textures/vram_compression/import_etc2_astc must be on.
# - "maximum number of installed apps using a free developer profile": a free Apple profile
#   allows 3 sideloaded apps. The developer has to delete one from the phone.
# - "Your team has no devices from which to generate a provisioning profile" (a new Mac or a new
#   phone): build the exported project once for the connected phone, which registers it:
#   xcodebuild -project ~/Documents/godot-exports/paper-arpg/PaperARPG.xcodeproj -scheme PaperARPG
#   -destination id=<phone UDID> -allowProvisioningUpdates -allowProvisioningDeviceRegistration build
# - "device was not, or could not be, unlocked": the build is installed; unlock the phone and
#   open it there, or run this again.
# - The build behaves unlike the code (on 2026-11-21 every Skill lost its settings): a stale
#   .godot/exported cache scrambled scene properties, so the export clears it first. To see
#   what a build holds, export a pack (godot --headless --path . --export-pack iOS x.pck), run
#   a probe script in it (godot --headless --main-pack x.pck -s probe.gd), and compare with
#   the same probe on an export from a clean `git worktree`.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
IPA="$HOME/Documents/godot-exports/paper-arpg/PaperARPG.ipa"
BUNDLE=com.thomasclaessens.paperarpg

# Without Apple's Metal Toolchain the export still works, but the phone compiles the shaders itself: starting
# a game then freezes for seconds the first time after an install.
xcrun metal --version >/dev/null 2>&1 \
	|| echo "!! no Metal Toolchain, so the first start will freeze: xcodebuild -downloadComponent MetalToolchain"

mkdir -p "$(dirname "$IPA")"
rm -f "$IPA" # so a failed export can't pass with an old build
rm -rf .godot/exported # a stale cache can scramble scene properties in the build
# Not --headless: without a graphics card Godot leaves the ready-made shaders out (shader_baker in the
# preset), and the phone then compiles each one as it first shows.
"$GODOT" --path . --export-debug iOS "$IPA" 2>&1 | grep -E "EXPORT|^ERROR" || true
[[ -f "$IPA" ]] || { echo "!! export failed"; exit 1; }

# The first available physical iPhone; simulators are listed too, as "simulated". Xcode 27 lists
# a phone on the cable as "connected" rather than "available".
device=$(xcrun devicectl list devices 2>/dev/null | grep -E "(available|connected).*iPhone.*physical" | grep -oE "[0-9A-F]{8}-[0-9A-F]{16}" | head -1 || true)
[[ -n "$device" ]] || { echo "!! no available paired iPhone (connect it, or unlock it once)"; exit 1; }

failed=0
installing=$(xcrun devicectl device install app --device "$device" "$IPA" 2>&1) || failed=$?
grep -E "App installed|ERROR|NSLocalizedRecoverySuggestion" <<<"$installing" || true
((failed == 0)) || { echo "!! install failed: the phone still has the old build"; exit 1; }
xcrun devicectl device process launch --terminate-existing --device "$device" "$BUNDLE" 2>&1 \
	| grep -E "Launched|ERROR|NSLocalizedFailureReason" || true
