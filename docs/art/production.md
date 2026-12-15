# Production and review

[Art direction](ART_DIRECTION.md) · [Enemy brief](templates/enemy.md) · [Region brief](templates/region.md)

## Choose the reference before the tool

For an illustration, inspect the [original detail study](references/briar-post-detail.png).
For a sheet, inspect the approved subject and one existing sheet. For integration,
judge the result beside the [Godot capture](references/courtyard.png). Name the
feature you want to preserve in each image.

| Source | How it was made | What it establishes |
| --- | --- | --- |
| [Three selected studies](../../.scratch/briar-post/studies.md) | ImageGen made the detail first. That image guided the room and pose studies. | Paint, material and proportions |
| [Character sheets](../../.scratch/briar-post/characters.md) | The poses guided the fox, the detail guided the hare, and the first fox sheet guided the swing and Hit. | Which layer belongs in a drawing |
| [Environment sheets and surfaces](../../.scratch/briar-post/garden.md) | The detail study guided six separate outputs. | How to divide a scene into reusable parts |
| [Effects and UI](../../standin_art/README.md) | Hand-authored SVGs, Godot scenes and shaders | Which marks need exact geometry or a changing state |
| [Gameplay](references/courtyard.png) | Godot 4.7.2 on Mac, 1728 × 972 | What players can see at the normal camera height |

The original art used a temporary exception. Check the [project policy](../../README.MD)
and the scope of the current request. The briefs also work with hand-drawn prints.

## Run a small comparison

Keep each candidate at the same scale. State which decision the comparison
tests. For a cast, compare silhouettes together. For a region, compare the same
room. A side-by-side board works well for two revisions. A board with a toggle
helps when comparing the same control with touch and controller hints.

For parallel work, share the chosen reference, the physical size of the piece
and one action to follow across scenes. On Briar Post the Standee changed the
pose, the effects work kept the envelope over the projectile and the UI work
made the Cooldown readable. One review of the assembled cast caught problems
that were hard to judge in isolation.

## Reproduce a gameplay comparison

Run from the root of an imported checkout. The screenshot tool needs a window.
It uses `godot` on the path in the example below. For a standard Mac installation
run `export GODOT=/Applications/Godot.app/Contents/MacOS/Godot` first. Use a
disposable checkout or separate user data when preserving an earlier run.
Copy the output before repeating the same commands.

```sh
"${GODOT:-godot}" --path . --resolution 1728x972 --fixed-fps 60 \
  --script res://tools/screenshot.gd -- res://scenes/game.tscn \
  "dungeon 87" "tp 21.85 -44.12" "activate 2 1 -1"
```

[The tool](../../tools/screenshot.gd) prints the paths under `user://screenshots/`.
Compare `2_tp-21.85--44.12.png` before activation with `3_activate-2-1--1.png`
afterwards. In the reference build the latter catches the front hare flashing.
The tool waits ten frames per command. The [in-flight capture](references/courtyard.png)
used a separate script with an eight-frame wait. Compare new revisions
using the same tool and timing for both. Append `ui` to keep the HUD. A `pad`
or `touch` step switches the relevant prompts.

For motion, the original temporary recorder used seed 87 and `tp 20.35 -42.6`.
At 60 fps it sent the Fireball slot a press and drag on frame 29 and a release
on frame 47. Saving every other frame after `RenderingServer.frame_post_draw`
gave 182 PNGs from 364 frames. Swift and AVFoundation encoded them at 30 fps.
For a quick Enemy study use the [lineup sizes](characters.md#a-quick-lineup-at-game-scale)
and the still command above. The developer [skipped the dedicated viewer](../../.scratch/art-direction/spec.md).

## Decide whether it works

| Look at | Failure to catch |
| --- | --- |
| Full frame on a phone-sized display | Player, enemy count, route or Exit becomes unclear |
| Pack, corridor and both stair orientations | A foot, Health bar or passing Character disappears |
| Walk, drag, cancel, tap, repeated cast, Hit and fall | A print slips out of its slot, hides Facing or delays play |
| Touch and controller, wide and ordinary landscape | An unreadable Cooldown, lost focus, clipped hint or covered control |

Run the checks relevant to the change. [Project checks](../../tools/check.sh)
load the resources and run the test suite. For visual-only changes compare
[play checks](../../tools/play_check.sh) on the base and candidate builds. They
sample positions and distances once a second. A match leaves visual judgement,
timing between samples and device frame time to separate checks.

Record the reference, the proposed change, the result and a comparable capture.
Separate a concept, a close-up and a gameplay frame in the handoff. Preserve
the selected source and its crop data, plus a failed comparison when it explains
a decision. Store reference-only images under `docs/art/references/`, where
`.gdignore` keeps Godot from importing them. Keep actual game prints with their
resources. Avoid machine-specific paths, duplicate sheets and whole recording
sessions in the repository.
