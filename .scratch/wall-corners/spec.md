# Wall corners: no brickless wall faces

Status: ready-for-agent

At some wall corners in a Dungeon, and in the sandbox, walls show the camera a flat, dark face with no bricks. This fixes it with a quarter turn for some half walls and one new piece for the rest. Settled with the developer on 2026-12-06, after a survey and renders from the game camera. No new glossary entries: "half wall", "full wall" and "corner half wall" are plain words, explained in rule 5 of `.scratch/dungeon/spec.md`.

## What changes and why

The camera looks from the south-east, so it sees each tile's top, its south (+z) face and its east (+x) face. Kenney's `wall.glb` has bricks on all four sides. `wall-half.glb`, the cut-away wall, has bricks on its south face only and plain dark on the other three. Every wall is placed unturned, so a half wall whose east face is open shows a dark face.

A survey of Seeds 1–200 sorted every half wall by whether the cell south of it and the cell east of it hold a wall (a face against a wall is hidden; the full wall is 1.1 m tall and the half wall 1.0 m, so a full wall covers the half wall's face). With the turn below, one shape still shows a dark face: the outside corner, where both faces are open (about 6 a Seed). No one-sided piece covers both, so it gets a piece of its own.

## The rules

1. **Turned half wall.** A half wall with a wall south of it and none east of it is turned a quarter turn about Y, so its bricks face east. This covers a run of half walls on a room's east side and the half wall at a corridor's mouth whose east face looks onto floor.
2. **Corner half wall.** A half wall with no wall south or east of it is a corner half wall: a piece with bricks on both its south and its east face.
3. **Every other half wall** stays unturned: its east face is hidden by a wall.
4. **The sandbox** follows rules 1–3 too.

## The piece

`assets/kenney/kenney_mini-dungeon/Models/GLB format/paper-wall-half-corner.glb`, named so it can't be taken for one of Kenney's. Built in Blender from `wall-half.glb`: cut along the diagonal from the outside corner to the back corner, keeping the half with the brick face, joined to that half mirrored across the diagonal. The two stone frames, the top rail and the dark top meet in a mitre, as a picture frame's do. Same UVs, same `Textures/colormap.png`, same 1 × 1 m footprint and 1.0 m height. The mirrored brick face reads reversed, which doesn't show at the game's scale.

## Code shape

- `scenes/dungeon_tiles.tscn` gets the piece as its last node, and `scenes/dungeon_tiles.tres` gets it as item 5, `paper-wall-half-corner`, with the half wall's collision box.
- `Dungeon.set_wall()` (static, in `scenes/dungeon.gd`) sets one wall's tile in a GridMap, full or half, from whether a wall lies south of it and east of it. `Dungeon._set_tiles()` calls it for each wall cell of the layout; the sandbox's tiles were set once with it.

## Tests

- `tests/test_dungeon.gd`: the tiles match the layout cell for cell, each item with its orientation.
- `tests/test_walls.gd`: `set_wall()` on each shape (full wall; half wall with a wall south only, east only, both, neither), and the sandbox's walls follow rules 1–3.

## Out of scope

- **A full wall's corner:** it has bricks on every side already.
- **The cut-away top of a half wall:** dark by design, so the player behind it stays in view.

## Done when

- [ ] Rules 1–4 hold, and the tests above pass in `tools/check.sh`.
- [ ] The developer has looked at outside corners and corridor mouths in a few Dungeons and in the sandbox.
