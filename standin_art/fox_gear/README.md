# Fox Gear · MVP 1 art handoff

Approved as **temporary experiment art only**. The game still uses Briar Post.
Follow the [start condition and acceptance checks](../../.scratch/fox-gear/spec.md)
before implementing anything. No third hat is included.

## What to load

All paths in [attachments.json](attachments.json) are relative to this directory.
It records the width and height of every export, the six pose registrations, the
shared Portrait placement and the mask paths. Keep the transparent margins.

| Files | Use |
| --- | --- |
| `poses/` | Idle 780 × 967, Walk 840 × 967, Gather 1170 × 1260, Release 986 × 960, Swing 1050 × 963, Hit 790 × 963 |
| `portraits/` | Six bareheaded Expressions, each 487 × 512 |
| `gear/` | One PNG per piece. The same two hats serve both views. |
| `fireball.png` | Separate 128 × 112 Gather effect, behind the casting paw |
| `paper/` | Fibres, layers, tape, glue and staple shared by both treatments |

Start with the postal cap, fox paw, fox tail and Distinct. Removing Headwear leaves
a bare head. Removing another replacement restores its natural piece. The painted
off hand and existing bag are part of the approved poses. They have no attachment,
repair or equipment state. Weapon artwork is outside this pass.

## Assembly

Read the [artist guide](../../docs/art/references/fox-gear/README.md) for units,
masks, overlap and paper recipes. The [viewer template](../../tools/art/fox_gear/preview.html)
shows the exact drawing order in `draw`. Draw the tail behind the body, bring only
the masked key forward, then add the tail join, hat, optional flame and paw.
Mirror the entire result about the foot. The **1480 × 1010** review canvas has
its foot at **(715, 934)**. A simple horizontal flip moves the foot to x = 765.
If a centred pivot is needed, pad 50 px on the left before flipping. Keep the
foot fixed when mapping the art into the existing Standee.

Use the 720 × 560 Portrait frame with the head at (117, 24). Only the hat and
its join carry over. The pause menu shows the assembled fox as its Standee.
Leave the Cut edge, backing, foot, world shadow and motion to Godot.

## Review and verification

From the repository root, build a portable offline viewer with Node.

```sh
node tools/art/fox_gear/pack.cjs /tmp/Fox-Gear.html
```

Open the output directly. Choose **All 12**, **Six poses** or **Portraits**.
Select a fox for three sizes and enlarged joins, or an Expression for both
treatments. Press T to switch treatments, F to flip and Esc to return.
The viewer remembers the fully replaced example for close inspection.
Append `#verify` to the file URL and reload to run the browser checks.

- All 24 transparent PNGs imported in an isolated Godot 4.7.2 project.
- Chrome exercised the controls, 12 appearances × 6 poses × 2 treatments ×
  2 facings at three scales (864 renders), plus 72 Portraits. No outer pixel
  exceeded the alpha threshold of 45/255. The outer Cut edge is simulated.
- The [character guide](../../docs/art/characters.md) gives the projection.
  Idle is approximately 146 px high at 1728 × 972, 120 px at 1280 × 800
  and 73 px at 864 × 486. Compare at 100% browser zoom. Fine repair marks
  become less legible at the smallest size.

Actual handheld hardware, pause framing, Conversation layout, moving Standees,
performance and session behaviour remain implementation checks. Keep the shared
Standee contract intact pending those measurements. Reserve the third hat for
the separate scalability test.
