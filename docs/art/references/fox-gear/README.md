# Fox Gear · Artist guide and source archive

These are temporary studies for [MVP 1](../../../../.scratch/fox-gear/spec.md).
Use the [exported PNGs](../../../../standin_art/fox_gear/README.md) for assembly.
The source archive sits under the references directory's Godot import exclusion.

![The 12 Gather assemblies in Exaggerated at simulated handheld scale](handheld.png)

## Source trail

The developer supplied the earlier modular fox experiment
`01a28a82-8800-7e12-a3d9-042e21af10e4`. Its [sketch](source/sketch.png),
[pose study](source/body.png) and [bare heads](source/heads.png) are preserved
here. Their original prompts were unavailable. The earlier fox reference
matches the [Briar Post sheet](../../../../standin_art/briar/characters/fox.png)
byte for byte. Its [prompt record](../../../../.scratch/briar-post/characters.md)
remains with that experiment.

New illustrations in this pass used built-in ImageGen with transparency.
[Recorded prompts](prompts.txt) retain the working filenames. All sheet names
below are relative to [source/](source/).

| Stage | Source and reuse |
| --- | --- |
| B1 | `body.png` and the [Briar Post pose study](../briar-post-poses.png) informed `casting.png`. Keep its Release. |
| B2 | `gather.png` refines the coiled drawing from `casting.png`. `action.png` supplies Swing and Hit. `stride.png` supplies Idle and Walk. All six Expressions come from `heads.png`. |
| C1 and C2 | `sketch.png` and the B2 Idle export informed `paws.png` and `tails.png`. Each drawing is used once per selected pose. |
| C3 | The sketch and Briar Post fox informed `hats-before-edit.png`. This is the archived C3 input only. The C3-plain edit removed the envelope emblems. Both usable cuts come from `hats.png`. |
| D | `materials.png` supplies five local details. Both treatments use identical Gear. |
| E | The preview composites the individual exports over paper or a crop of [the courtyard](../courtyard.png). No assembled illustration is a source asset. |

[cuts.json](cuts.json) maps every exported file to its input. Rectangles are
[x, y, width, height] in source pixels from the top left. For the 23 sheet cuts,
decode RGBA, keep the largest eight-connected region at alpha ≥ 40/255, set
alpha above 245/255 to opaque and clear other regions. Keep the rectangle's
origin and add `pad` transparent pixels on every side. The approved cuts were
reproduced byte for byte with libpng.

For the Fireball, use the repository-relative Briar Post source in the record.
Clip to the supplied path in sheet coordinates and copy the region to a
128 × 112 transparent canvas. In Stage E the browser clipped the sheet after
scaling. The separate PNG antialiases the mask before scaling. The flame-off
poses and Portraits matched Stage E pixel for pixel in Chrome.

## How to register a piece

[attachments.json](../../../../standin_art/fox_gear/attachments.json) contains
the exact values. Work facing right, with x right, y down and clockwise degrees.
All pivots are in untrimmed piece pixels. A pivot lands on its attachment.
Apply local scale, then rotation, then placement. A new Character supplies
its own attachment coordinates and occlusion masks. Keep ears, sleeves, cape
and leg contours out of the loose pieces.

| Piece | Pivot | Scale | Drawing direction |
| --- | --- | --- | --- |
| Postal cap | 507, 490 | 0.32 | Brim right, extra −3° |
| Airmail hat | 581, 574 | 0.31 | Lower fold on crown |
| Fox paw | 91, 270 | 0.267 × 0.305 | Cuff left, claws right |
| Zombie hare paw | 99, 416 | 0.277 × 0.305 | Cuff left, fingers right |
| Fox tail | 750, 388 | 0.664 | Root right, tip left |
| Clockwork tail | 744, 588 | 0.625 | Root right, key up |

Leave at least 40 transparent source pixels around new pieces at this resolution.
Keep enough painted material past the pivot to overlap the receiving print.
For a first fit, allow about 12 assembled pixels behind the wrist, 14 or more
beyond the tail root and a lower brim crossing the crown by several pixels.
Check these joins with the repairs hidden. The contact must survive mirroring,
Gather compression and the Hit tilt without covering the eyes or mouth.
Use the approved piece sizes and pivot positions as templates. If recropping,
move the pivot with the image. Never stretch a piece to the pose's bounding box.

## Compositing order

Use the pose array in Idle, Walk, Gather, Release, Swing, Hit order. In paired
arrays the natural piece comes first. The hats are postal then Airmail.
Mask strings use SVG path commands and describe the area to **keep**.

1. Work relative to the foot at (715, 934) on a 1480 × 1010 canvas. Draw the
   selected tail behind the body. Each pose's `tails` gives [x, y, angle] in
   assembled pixels from the foot. Gather supplies two extra scale values
   overriding the defaults. Clip both tail passes to `tailMask` in foot space
   before transforming the tail. This clears the legs in Gather, Release and Swing.
2. Place the base pose with its own `foot` at the canvas foot. For any native
   pose point P, the offset from the canvas foot is (P − pose.foot) × pose.scale.
   Repaint the clockwork key alone above the cape using `frontMask` in tail
   image pixels. Add its join at `clockworkJoin` [x, y, angle, length] in foot space.
3. Place Headwear at `crown` [x, y, angle] in native pose space. Add the piece
   angle. Use the piece scale in assembled space without multiplying it by
   pose scale again. No ear mask is required. For every Portrait, place the
   487 × 512 head at (117, 24), then use the same local crown (274, 172, −2°).
   Multiply the entire hat group including its join by 0.826.
4. Read `wrist` as [x, y, wrist angle, fox correction, hare correction].
   Convert its position like the crown. For Gather only, reflect the local
   x-axis. Draw the separate Fireball at the selected paw's `offsets` before
   wrist rotation. Its pivot is (69, 66) at 1.84 scale. Leave Release clear.
5. Rotate by the wrist angle and clip the paw to `wristMask` in that rotated
   space. Apply the chosen correction and scale. Negate the hare's vertical
   scale in Gather only. Restore the wrist frame before adding its join.
   Draw exactly one paw and one tail. No erasing of the old part is needed.

## Paper joins

Bare head and natural parts have no repairs. [The reference compositor](../../../../tools/art/fox_gear/preview.html)
defines exact offsets, angles, opacity and shadow settings in `draw`, `rip`,
`headwear` and `material`. Each detail is centred in its target rectangle.

| Join | Distinct | Exaggerated additions |
| --- | --- | --- |
| Hat | Fibres behind and over the brim. Two short strips follow the postal curve, one long strip follows the Airmail fold. | Thick layered edge, broader front fibres and 83 × 47 tape at 63°. |
| Hare wrist | 67 px torn strip across the cuff, centred at (3, 0) and turned 88°. | Layered edge and 66 × 26 staple at −23°. |
| Clockwork root | Follow the pose's seam angle and length. | Layered edge, glue across 87% of the seam and a 65 × 25 staple at 72°. |

The PNGs supply fibres, exposed layers, dried glue, tape and metal. The viewer
adds close contact shadows at assembly time. Distinct uses a 3 px blur on
the fibres. Exaggerated uses 6 px on the thicker layer. Match the local contact
in Godot and keep the outer Cut edge, backing, foot and world shadow separate.
Check at gameplay size before tuning the joins. A staple can reduce to a glint
at handheld scale, so the part silhouette must still carry the change.
