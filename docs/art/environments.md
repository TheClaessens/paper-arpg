# Environments • One room at a time

[Art direction](ART_DIRECTION.md) · [Region brief](templates/region.md)

## Start a new region

Use the garden for composition and the folded quay for construction.
Compare the two Godot frames below. Look at the cottage beside the lobster
pots and the small crate across the path. Both use the same paint in each shot.

| Flat comparison | Target depth |
| --- | --- |
| ![Prints on the rail](references/coast/pier-prints.webp) | ![Solid cottages and crate](references/coast/pier-folded.webp) |

Keep the playable ground quiet. Build one local landmark as [folded card](folded-card.md)
and carry that construction into solid props close to the camera. Use thin
prints for foliage, hanging details and the Characters in their feet. Beyond
the play area, start with one continuous surface. Leave out freestanding
background illustrations such as boats and lighthouses. Let the place read
from its ground, architecture and materials.

## What to keep from the garden

![Original wide study with bright clear ground between darker layers of foliage](references/briar-post-room.png)

Squint at the room study. The path is one broad light shape. The canopy is the
darkest mass. Windows and flowers break up the edge. A new region can change
all three materials while keeping that relationship.

### How the original garden was layered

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

## Compare in play

Keep the same Seed, fox, Pack, HUD, light direction and camera. Check the
ground, landmark, edge details and lighting separately. Look at a narrow
passage as well as the open room. Can the fox still cross the Exit in full view?

| Garden | Fishing village |
| --- | --- |
| ![Fireball in the abbey](references/coast/garden.jpg) | ![Fireball on the quay](references/coast/battle-folded.webp) |

The [fishing village study](../../.scratch/fishing-village/spec.md) keeps the
Exit room of Seed 87 and its approach. Try [the playable scene](../../scenes/fishing_village.tscn)
with F6. Follow the postbox as the gate passes behind the Minimap. The gold fish
comes into view as the fox reaches the steps.

Press **V** to switch between [folded cottages and the prints](../../.scratch/folded-quay/spec.md).
Check the roof shadows as you move up the pier. For a new region, matching
captures work just as well as a live switch. Keep the comparison in the study.
