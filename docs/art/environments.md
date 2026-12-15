# Environments • One room at a time

[Art direction](ART_DIRECTION.md) · [Region brief](templates/region.md)

![Original wide study with bright clear ground between darker layers of foliage](references/briar-post-room.png)

Squint at the room study. The path is one broad light shape. The canopy is the
darkest mass. Windows and flowers break up the edge. A new region can change
all three materials while keeping that relationship.

## Build the view in layers

| Stone and shade | Architecture | Foliage |
| --- | --- | --- |
| ![Stone stairs and the open path](references/layer0.png) | ![Arch, postbox and windows added](references/layer1.png) | ![Vines and flowers added](references/layer2.png) |

These are three views of one paused Godot frame in Dungeon seed 87. The camera
was shifted to include the arch. Only the visibility of the Abbey and Plants
batches changes between pictures.

1. **Ground.** The [tile materials](../../scenes/dungeon_tiles.tres) carry the
   paving and shade mask. The [stone shader](../../rendering/garden/stone.gdshader)
   uses world coordinates so the grain and dapple cross tile boundaries. Keep
   tile seams quiet. Check Drops, Aim and the shadow under each foot.
2. **Landmarks.** The [architecture sheet](../../standin_art/briar/garden/abbey.png)
   supplies the windows, arch and postbox. Straight full walls can carry tall
   windows. Low walls keep the player visible. Inspect both stair orientations.
   An early postbox hid a passing Character at north-facing stairs. Placing it
   against the wall and reserving the neighbouring cells fixed the problem.
3. **Edges.** The [plant sheet](../../standin_art/briar/garden/garden.png) holds
   six cutouts. Flowers sit on wall caps. Vines hang over exposed sides. The
   [placement script](../../rendering/garden/garden.gd) derives choices from
   cell coordinates, leaving the Dungeon's random sequence alone. Each
   MultiMesh instance carries a crop origin and size for the [paper shader](../../rendering/garden/paper.gdshader).

The [Garden scene](../../rendering/garden/garden.tscn) holds the sun, environment,
canopy and two batches. [SceneryPrints](../../rendering/scenery_prints.gd)
reads the sheet size, places each crop by its bottom edge and keeps the postbox
clear of the route. Measure new sheets. Keep decoration out of collision and navigation.
The [garden prompts](../../.scratch/briar-post/garden.md) show how to separate
tileable textures, a shadow mask, flat cutouts and individual props.

## A second region

Start with the same seed, fox, Pack, HUD, light direction and camera. Try the
floor and backdrop first. Then add one local landmark, a small family of edge
shapes and a lighting pass. Compare after each change. Look at a narrow passage
as well as the open room. Can the fox still cross the Exit in full view?

| Garden | Fishing village |
| --- | --- |
| ![Fireball in the abbey](references/coast/garden.jpg) | ![Fireball on the quay](references/coast/quay.jpg) |

The [fishing village study](../../.scratch/fishing-village/spec.md) keeps the
Exit room of Seed 87 and its approach. Try [the playable scene](../../scenes/fishing_village.tscn)
with F6. Follow the postbox as the gate passes behind the Minimap. The gold fish
comes into view as the fox reaches the steps.

Press **V** in that scene to compare [folded cottages and the original prints](../../.scratch/folded-quay/spec.md).
Start with an object whose top and side are both visible. Give it a footprint,
an overhang and something that visibly meets the ground. Reuse the printed
art on those faces. Check where its shadow crosses the path and whether a
passing Standee stays readable. The near fish crate makes a small test of
the same idea. A flower or a hanging net can stay a single cutout.

Once two rooms work, decide which varying materials, sheet rectangles, lighting
and placement settings belong in an editor-configurable Godot resource. Keep
shared placement and rendering rules together.
