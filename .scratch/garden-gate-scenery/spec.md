# Garden gate scenery

Status: ready-for-human. The developer chose the three packs on 25 December 2026, from before-and-after pictures
of a trial in the Garden gate, and asked for the Level to be rebuilt with them. Where each model stands, and
everything under "Rules", is Claude's own choice, to be judged by playing.

The Levels look alike: all are made of the same six floor and wall models, and only the drawings and the light
differ. Models from three free packs give the first Level's three rooms a place each.

## The packs

All three are CC0, so their files may be in a public repo. Each folder has its licence. Only the glTF models are in
the project, without the packs' characters and weapons.

| Pack | Folder | Scale to our 1 m tile |
|---|---|---|
| Kenney Mini Forest | `assets/kenney/kenney_mini-forest/` | 1 |
| KayKit Halloween Bits | `assets/kaykit/halloween-bits/` | 0.42 |
| Tiny Treats Pretty Park | `assets/tiny_treats/pretty-park/` | 0.5 |

## The rooms

From the Entrance to the Exit:

1. **The garden**: hedges on the back walls, two lawns with the path between them, a fountain, a bench, a lamp.
2. **The camp**: a lookout, a tent and a flag among rocks, a practice target, pines behind the wall.
3. **The old graves**: a crypt, gravestones, an iron railing, pumpkins, autumn trees behind the wall, and a stone
   arch to walk in by.

## Rules

1. The Level plays as before: the same tiles, Enemies, Entrance, Exit, Ribbon and Postbox. Only the first zombie of
   the last room stands half a step further from the crypt, and a pot moved to the other corner.
2. The middle of each room stays free, so does the right half of the first room, where the Previews are filmed,
   and so does the way from the Entrance to the first Enemy, where the Tips teach walking and throwing.
3. The camera looks from the south-east, so something tall hides the ground north-west of it. What is tall stands
   against the north and west walls or outside them. Trees in the gaps between rooms stand lower than the floor.
4. What looks solid is solid, for Characters and for what they throw. Lawns, paving slabs, flowers, plants and
   patches of grass can be walked on. The navmesh goes around all that is solid.
5. The models are printed card like the rest: grey stone becomes the garden's limestone and the greens its teal and
   olive, with the grain of the paving, the shadow of the leaves and a Cut edge.
6. Marks on the ground (where a Skill lands, an Enemy's warning) show over a lawn or a paving slab.
7. A room's scenery draws in two goes, whatever is in it, and once more for its shadows. The packs' models and
   pictures don't go into the app.

## How it is built

`scenes/first_act/garden_gate_pieces.tscn` holds the models, one node per room, to be moved in the editor.
`tools/fold_scenery.gd` makes them into two meshes per room, in `garden_gate_scenery/`, which the Level shows. The
boxes that make them solid are in the Level, under `Scenery/Solid`. After moving something: fold, move its box, and
bake the navmesh (`tools/bake_navmesh.gd`, with 0.5 as the highest ground). A box wide enough to stand on or in
is 0.9 high, which leaves no ground on it or inside it.

## Measured

On a Mac at 1600x900, 8.5 units of ground from top to bottom, one frame in each room:

| | Before | The trial, model by model | Now |
|---|---|---|---|
| Things drawn | 77 to 103 | 184 to 239 | 90 to 120 |
| Triangles | 13,000 to 24,000 | 95,000 to 154,000 | 82,000 to 131,000 |

Not measured on the iPhone yet.
