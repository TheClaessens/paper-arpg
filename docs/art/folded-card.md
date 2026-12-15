# Folded scenery at game scale

[Region brief](templates/region.md) · [Same camera, flat and folded](environments.md) · [Playable example](../../scenes/fishing_village.tscn)

![Blue cottage with projecting steps, overlapping tiles and a net shed with a dormer](references/coast/folds.webp)

Godot, Seed 87, cropped with the HUD hidden. Trace the chimney down to the
roof, the roof past the wall and the wall down to the pier. On the net shed,
the dormer breaks the plane of the roof. The net hangs as a single thin print.
Use these relationships in a different place with its own shapes and colours.

## Spend the first pass on one silhouette

Pick a landmark that belongs to the playable edge. Decide which face points
towards the path, which side the camera sees, and what carries the weight.
Make a body, a projecting top with a visible underside, and a support. Add
one feature that changes the silhouette or casts a small shadow. Check it
next to the fox in Godot before spending time on trim or variations.

| Place | Solid card | Thin paint or cutout | Quiet area |
| --- | --- | --- | --- |
| Quay | Cottage, tiled roof, piles, slatted crate | Hanging net, gull, flowers | Unbroken sea |
| Orchard | Press with a projecting beam, layered canopy on a trunk, fruit bin with a rim | Leaves and tufts | Dark wash of foliage |
| Quarry | Offset ledges with exposed strata, a capstone across two supports | Moss and painted cracks | Cool rock in shade |

Keep the fox and Enemies in their slotted feet. Reserve the strongest colour
contrast for them. If a form still looks like a flat sign when its painted
shading is hidden, change the geometry before adding more ink. A plane with
a thick outline still has no usable side wall.

## Map the paint onto the folds

1. Inspect the source at full size. For new art, plan a straight front and
   separate swatches for sides, tops, cut edges and trim. Leave clear margins
   and give Godot the cast shadows. When reusing a three-quarter drawing,
   separate the wall from the painted side and roof. Map those pieces to
   their own faces so the building has only one visible corner. Check repeated
   swatches for bits of trim, hardware and neighbouring colours.
2. Measure the sheet, the top-left pixel of the subject, and the foot of the
   front wall in that crop. A GridMap cell is one metre. Divide the desired
   height in metres by the visible height in pixels. The blue cottage uses
   0.00465 m per pixel, about 2.3 m high above the sill and 1.1 m deep.
3. Give each fold a crisp normal. Extend the top past the walls and close
   exposed edges. On wide roofs, stagger a few overlapping strips and sample
   short runs of tiles. Carry the base down to a visible surface. At the quay
   the rail supports the front and piles reach the water under the back.

## Use the working meshes

The [quay models](../../tools/art/quay_models.cjs) reproduce the four
[OBJ files](../../standin_art/coast/). Node is optional for authoring.
Godot imports the saved meshes directly. From the repository root, use a
new directory outside the project to inspect the output safely.

```sh
study=$(mktemp -d)
node tools/art/quay_models.cjs "$study/models"
node --test tests/folded_card.test.cjs
```

The [authoring checks](../../tests/folded_card.test.cjs) verify the roof normal
and compare all four generated meshes with the files Godot imports.

For a new design, adapt `blueCottage` for architecture or `fishCrate` for
props. The [small mesh builder](../../tools/art/folded_card.cjs) also works
on its own. This is the box under the slats, using the [tackle sheet](../../standin_art/coast/tackle.png).
Run the example with Node from the repository root to print its OBJ text.

```js
const foldedCard = require("./tools/art/folded_card.cjs")
const crate = foldedCard({
  sheet: [1536, 1024], crop: [562, 143], foot: [159, 310], metresPerPixel: 0.00182
})
crate.box(15, 141, -213, 302, 311, 0,
  [16,119, 302,199, 301,311, 16,235],
  [310,201, 420,119, 420,234, 308,306],
  [30,113, 176,35, 422,96, 301,185])
process.stdout.write(crate.obj("Crate study"))
```

- `box(left, top, back, right, bottom, front, facade, wall, cap)` takes local
  pixels. Positive X goes right, Y down, Z towards the path. Depth usually
  runs from a negative back to zero. Use positive Z for projecting trim.
- Paint a quad with a rectangle `[left, top, right, bottom]` or four pixel
  pairs in corner order. Use `face(points, paint, outward)` for a sloping or
  triangular piece. Its direction is also in drawing coordinates, so up is
  `[0, -1, 0]`. The builder flips Y and texture V and writes flat normals.
- For a shingled top, use `building` from the quay script with the same
  options. Its `roof` takes the ridge X and Y, half span, drop to the eave,
  back and front Z, row count, tile swatches, edge paint and lip thickness.
  Leave the waterfront supports out when the ground already meets the walls.

## Put it in Godot

Follow the [project conventions](../agents/godot-conventions.md). Inspect
`Folded/BlueCottage` in [the scene](../../rendering/coast/quay.tscn) and
`_place` in [Quay](../../rendering/coast/quay.gd). The OBJ origin rests at
the front foot. Local +Z points into the room. Keep depth behind the wall
and overhangs clear of the route. Repeated pieces can share a MultiMesh.
Keep decoration out of collision, navigation and the Dungeon's random draws.

Assign the full source sheet to a lit [folded material](../../rendering/coast/folded.gdshader).
Its UVs come from the mesh. The [print material](../../rendering/garden/paper.gdshader)
uses a per-instance crop and suits flat details. Keep roof highlights below
the fox's brightest colours. The quay materials enable `cool_base` for water
reflections. Leave it off on dry ground.

## A different region in one prop

![A market stall with a striped canopy and parcels beside the fox](references/market-stall.webp)

This Godot study tests a hilltop postal market in a copy of the garden.
The stall is 2.1 m wide. Four posts carry the sloping canopy, its scallops
fold down, and the parcels sit on a projecting counter. All the paint comes
from [one village sheet](../../standin_art/coast/village.png). The first ochre
stripe repeated a door hinge across the awning. Sampling the uninterrupted
patch from (277, 541) to (310, 598) fixed the pattern. No new texture or
permanent change to the garden was needed.

## Judge the result

Compare [the approach](references/coast/pier-folded.webp) and
[a cast](references/coast/battle-folded.webp) at gameplay size. Move past
the piece and inspect the [other wall direction](references/coast/west-folded.webp).
Can you see where it meets the ground, which face catches the sun, and
where the overhang ends? Does the shadow leave both feet and Aim readable?
Check for floating corners, a repeated painted side, stretched tiles and
white seams. Correct the cause and repeat the same shot. Keep the distant
field clear if the place already reads from the playable edge.

Use the [capture guide](production.md) and [quay settings](../../.scratch/folded-quay/spec.md#repeat-the-check).
For a quick study, one piece and a matched view are enough. For a playable
region, also check both Exits, combat and the HUD. Preserve the editable
source, paint measurements and in-engine comparison.
