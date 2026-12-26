# Garden gate scenery

Status: ready-for-human. The developer chose the three packs on 25 December 2026, from before-and-after pictures
of a trial in the Garden gate, and asked for the Level to be rebuilt with them. Where each model stands, and
everything under "Rules", is Claude's own choice, to be judged by playing.

The developer liked the models but found that "they don't fit the world" (25 December 2026). Of three directions
shown in the game they picked painted models, "a bit more 'imperfect'". How that is done, under "The look", is
Claude's reading of it.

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

1. The Level is open ground, not three closed rooms. The garden and the camp run into each other through an opening
   ten tiles wide. A wall with the stone arch in it stands between the camp and the graves, from side to side. The
   outer walls step in and out, and a stone path leads from the garden to the Exit. The Enemies are the same five, a
   little farther apart; Entrance, Exit, Ribbon and Postbox stand where they stood.
2. The middle of each place stays free but for one tree and one rock to fight around. So does the right half of the
   garden, where the Previews are filmed, and the way from the Entrance to the first Enemy, where the Tips teach
   walking and throwing.
3. The camera looks from the south-east, so something tall hides the ground north-west of it. What is tall stands
   against the north and west walls or outside them. No tree stands outside a low wall, where its foot would show.
4. What looks solid is solid, for Characters and for what they throw. Lawns, paving slabs, flowers, plants and
   patches of grass can be walked on. The navmesh goes around all that is solid.
5. The models look painted and made by hand, as under "The look".
6. Marks on the ground (where a Skill lands, an Enemy's warning) show over a lawn or a paving slab.
7. A room's scenery draws in two goes, whatever is in it, and once more for its shadows. The packs' models and
   the single pieces don't go into the app.

## The look

1. Every model carries a painting in the style of the garden's prints: limestone in chipped blocks, brown wood with
   grain, teal, olive and lime leaves, moss and a few small flowers. No bare flat faces, no grey, no purple.
2. No cream Cut edge: only the fox, the Enemies and what they throw are cut out like that.
3. Nothing is straight. Posts lean, roofs sag, tiles have slipped, corners are chipped. It stays readable on a phone.
4. The outline is uneven: leaf tips and chips stick out past the model.
5. No two copies are alike: each is turned, tipped and stretched a little in the pieces scene. The hedges mix three
   paintings, and are mirrored for the other wall.
6. Orange things (pumpkins, autumn trees) are duller than the fox.

## How it is built

1. `blender -b --factory-startup -P tools/paint_scenery.py -- views garden_gate <folder>` bends the packs' models and takes a
   picture of each from the game's camera, `<folder>/<piece>/view.png`.
2. Codex paints over each picture and keeps its outline (`prompts.md`). The result is `<folder>/<piece>/painted.png`.
   The paintings of this Level are in `paintings/`, made smaller.
3. `... -- lay garden_gate <folder> standin_art/garden_gate` lays the paintings back on the models: `paint.png`, one sheet, and a
   `.glb` for each piece. The camera never turns, so one side of a piece is enough.
4. `scenes/first_act/garden_gate_pieces.tscn` places the pieces, one node per room, to be moved in the editor.
5. `tools/fold_scenery.gd` makes them into two meshes per room, in `garden_gate_scenery/`, which the Level shows: the
   models, and the fringe, cards that show what is painted past an outline and what lies flat on the ground.

The boxes that make things solid are in the Level, under `Scenery/Solid`. After moving something: fold, move its box,
and bake the navmesh (`tools/bake_navmesh.gd`, with 0.5 as the highest ground). A box wide enough to stand on or in
is 0.9 high, which leaves no ground on it or inside it.

## Measured

On a Mac at 1600x900, 8.5 units of ground from top to bottom, one frame in each room:

| | Before | The trial, model by model | Folded, cream edges | Painted | Now, opened up |
|---|---|---|---|---|---|
| Things drawn | 77 to 103 | 184 to 239 | 90 to 120 | 91 to 120 | 100 to 133 |
| Triangles | 13,000 to 24,000 | 95,000 to 154,000 | 82,000 to 131,000 | 55,000 to 90,000 | 71,000 to 91,000 |

Measured on an iPhone 17 Pro on 25 December 2026: 9% of the battery an hour at 60 frames a second, as in a Dungeon.
