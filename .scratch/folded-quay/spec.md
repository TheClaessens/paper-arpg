# Folded card on the quay

The developer chose the cottage study and asked for a section of the
[fishing village](../fishing-village/spec.md) to compare in Godot.

Rebuild the row of houses along the approach. Use the existing prints for
the painted faces. Give the buildings side walls, pitched roofs, thickness
at the eaves and projecting details. Seat them on the pier and let the scene's
sun pick out different faces. Keep the entrance, water and the clear playing
surface recognisable.

Run the same fishing village scene with F6. Start with the folded version.
In this study only, V switches between the original prints and the models
in place. Preserve the running encounter, camera, lighting, controls for play
and HUD. Leave the normal game, garden and Enemy art alone. No new gameplay
rules or glossary terms.

Compare matching views of the approach and the fight in Seed 87. Check
where each roof ends, where the base meets the rail, what the shadows cover
and whether the fox remains visible. Check the west Exit as well. Run the
project checks and compare the seven play checks with the original village.

## Selected direction for new regions

The developer selected the folded result. Use it as the construction
reference in the Paper Art Director skill. Retain the measured source
for the four meshes so a fresh session can start with one small model,
then judge it from the game camera. Allow a quick study to stop there.

Leave the water beyond the pier open. Remove both boats, the lighthouse
and their foam and shadows from both versions. Keep the painted waves,
glints, structures on the pier and all gameplay. Preserve the source sheets
and historical studies. Refresh the comparison captures in the guide.

## Try it in Godot

Open [fishing_village.tscn](../../scenes/fishing_village.tscn) and press **F6**.
Press **V** once for the old prints and again for the models. Walk up the pier
with **W+D** and compare the chimney, the shed roof and the shadow on the
deck beside the fox. The stair gate, postbox, smaller decorations and
Characters keep their original art in both versions.

| Original prints | Folded card |
| --- | --- |
| ![Prints at the pier](../../docs/art/references/coast/pier-prints.webp) | ![Solid cottages and crates](../../docs/art/references/coast/pier-folded.webp) |
| ![Fireball with prints](../../docs/art/references/coast/battle-prints.webp) | ![Fireball with models](../../docs/art/references/coast/battle-folded.webp) |

These are reduced captures from Godot 4.7.2 on Mac with open water in both
views. The first pair compares the starting position with and without V.
For the second pair, the capture script paused the game during one Fireball and
switched scenery between renders. Both use the normal camera and touch HUD.
The [west Exit](../../docs/art/references/coast/west-folded.webp) shows Seed 4
with controller hints in a wider window.

## How it fits

[Quay](../../rendering/coast/quay.gd) chooses the same wall cells as before.
It places the original picture and the matching model at the same time.
The [scene](../../rendering/coast/quay.tscn) groups them under two parents,
`Prints` and `Folded`. V only swaps their visibility. The gate and all
shared scenery stay outside those parents. Each model has its own MultiMesh
so both cottages of the same kind can share the geometry.

The [construction script](../../tools/art/quay_models.cjs) contains the
measured parts for all four Wavefront meshes. Follow the [folded card guide](../../docs/art/folded-card.md)
to rebuild them or adapt one for another region. Each uses metres, has
its origin at the foot of the front face and points along local +Z.
The walls run back over the water. The doorsteps project towards the path.
In each OBJ, `vt` records a position on the full original sheet, measured
from the bottom left in fractions of the image size. Keep the UVs when
editing. Moving a picture on its sheet requires updating both the UVs and
the [print rectangles](../../rendering/coast/quay.gd).

| Mesh | Paint | Where the depth matters |
| --- | --- | --- |
| [Blue cottage](../../standin_art/coast/blue_cottage.obj) | [Wharf](../../standin_art/coast/wharf.png) | Stepped gable, side window, flower boxes, porch and chimney |
| [Limewash cottage](../../standin_art/coast/limewash_cottage.obj) | [Village](../../standin_art/coast/village.png) | Projecting wing, tiled roof and two stacks |
| [Net shed](../../standin_art/coast/net_shed.obj) | [Village](../../standin_art/coast/village.png) | Dormers, eaves and raised lifebuoy |
| [Fish crate](../../standin_art/coast/fish_crate.obj) | [Tackle](../../standin_art/coast/tackle.png) | Slats and overlapping fish above the rim |

In the [first pass before clearing the water](../../docs/art/references/coast/first-fold.webp), long
strips stretched the roof paint, the fronts fell into deep shade and the
back corners hung in midair. The final meshes break each course into shorter
sections, stagger the seams and stand on piles. The [material](../../rendering/coast/folded.gdshader)
adds a little warm reflected light above the sill and darkens the wood below.
The mesh builder converts both position and normal from the drawing's downward
Y to Godot's upward Y. The paint on upward faces is toned down to keep the roof
detail visible in direct sun.
The existing sun still lights each face and casts the shadows. The backs
are designed for this fixed camera. The models have no collision or scripts.

## Repeat the check

Follow [the capture guide](../../docs/art/production.md#reproduce-a-gameplay-comparison)
with the fishing village scene, 1728 × 972 and 60 fixed frames per second.
Use `touch`, `tp 21 -36`, `tp 21 -37.65`, `tp 21 -39.6`, `tp 21.85 -44.12`,
`activate 2 1 -1` and `ui`. The review captures used eight frames per command.
For the west approach, run a copy of the scene with opening Seed 4, a
1920 × 884 window, `pad`, `tp -43 6.4`, `tp -46 6` and `ui`.

All six [village tests](../../tests/test_fishing_village.gd) passed headless
and in a window. The project checks passed with 664 tests and all seven
play checks matched the starting branch. Physical devices and mobile
frame times are still untested.
