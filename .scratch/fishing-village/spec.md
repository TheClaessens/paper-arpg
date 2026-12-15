# A fishing village in one room

A playable visual prototype requested by the developer. Permission covers temporary artwork for
this room. Keep [Briar Post](../briar-post/spec.md) as the normal game. No changes to the
[glossary](../../GLOSSARY.md), input, balance, sound or progression.

## Region brief

Try the feel of a sunlit fishing quay at high tide. The stepped roofline and fishing tackle
should identify the village before the fox appears. Keep the red postbox at the stairs, the
postal HUD, slotted feet and hand-painted paper of the [room study](../../docs/art/references/briar-post-room.png).

| Layer | Garden | Village | Check |
| --- | --- | --- | --- |
| Ground | Pale limestone | Silvery planks with warm worn edges | Navy and plum feet, Aim and Drops |
| Backdrop | Dense canopy | Dark teal water with broken reflections | Outline of the pier |
| Architecture | Abbey windows and arch | Cottages, net shed and open timber gate | Steps and postbox from both approaches |
| Edges | Flowers and vines | Moorings, floats and fishing gear | A clear walk along the near edge |
| Light | Dappled afternoon | Open coastal sun, cool shade | Cape, flaming letter and hare silhouettes |

## In play

Open one scene directly with Godot. Use the existing game and the last room of Dungeon Seed 87
with its approach, Pack and stairs. Start on the approach. Use the same walls, navigation bake,
combat, maps, death and Exit behaviour. The stairs lead on to a normal Dungeon. Keep the prototype
out of normal play. Give scenery no collision or influence on layout or random draws.

## Comparison

Compare the game before and after at 1728 × 972, 60 fps, same camera, Seed 87, touch controls,
`tp 21.85 -44.12` and `activate 2 1 -1`. Change surfaces, landmarks, edge prints and light separately.
Check the corridor, a close Pack, both stair directions and a wide landscape view with controller hints.
Keep source prints, prompts, crop measurements and representative game captures. Run the project
checks and compare play checks with the starting branch.

## Playing the room

![The fox on the pier, folded cottages beside open water](../../docs/art/references/coast/pier-folded.webp)

In Godot open [fishing_village.tscn](../../scenes/fishing_village.tscn) and run the current scene
with **F6**. If the editor was open during the branch change, reload the project first.
The [folded cottage comparison](../folded-quay/spec.md) starts with solid buildings
and crates. Press **V** to see the printed buildings and crates, and again to switch back.
Both versions leave the water open.
From the checkout, the equivalent command is

```sh
"${GODOT:-godot}" --path . res://scenes/fishing_village.tscn
```

Walk up and right along the pier with **W+D** or the left stick. On a mouse, aim with the
pointer, hold left click for the Attack and use right click for Fireball. On touch, drag
Fireball and lift to throw. The existing Enemy kind still uses the three hare prints. Dying
restarts on the pier. The stairs by the postbox continue into a normal garden Dungeon.
F6 reopens the study. There is no region selector or change to the main scene.

## Earlier studies with flat buildings

The [first version of the pier](../../docs/art/references/coast/pier.jpg) and the
captures below record the experiment before the change to folded buildings and open water.
For current scenery, follow the [folded card guide](../../docs/art/folded-card.md).

All images here are captures from Godot 4.7.2 on Mac, reduced or JPEG-compressed for review.
The [original illustration](../../docs/art/references/briar-post-detail.png) guided the
paper and paint. The [five temporary prints](prints.md) are the actual game sources.

| Original garden | Quay |
| --- | --- |
| ![Seed 87 in the garden](../../docs/art/references/coast/garden.jpg) | ![The same cast in the fishing village](../../docs/art/references/coast/quay.jpg) |

The two screenshots above use the same camera, fox position, Pack, HUD and cast timing. The
Minimap only has the excerpt to draw in the study. The crop preserves the Pack's starting
positions. Avoidance can move the hares slightly between runs. The lower steps and postbox
remain visible at the cast, while the Minimap partly covers the gate. The fish sign clears it
when approaching the stairs. The low rail leaves the fox and both colours of foot readable.

| Boards and water | Buildings | Early approach |
| --- | --- | --- |
| ![Bare pier](../../docs/art/references/coast/boards.jpg) | ![Cottage row](../../docs/art/references/coast/houses.jpg) | ![Repeated boats and gulls](../../docs/art/references/coast/crowded.jpg) |

Both boats in the first approach were identical. A row of gulls put one on the mast, and
repeated fish crates competed with the route. The next pass spaced out the prints and
varied the boats. The selected version drops both boats and the lighthouse, along
with their foam and contact shadows. The posts and painted waves remain.

| North, touch HUD, Seed 87 | West, controller hints, Seed 4 |
| --- | --- |
| ![North gate](../../docs/art/references/coast/north.jpg) | ![West gate](../../docs/art/references/coast/west.jpg) |

For a repeatable comparison use [the screenshot tool](../../tools/screenshot.gd) with
`--resolution 1728x972 --fixed-fps 60`. The shots above used a temporary copy with
`COMMAND_FRAMES = 8` and a separate output directory. The regular ten-frame delay can
catch the first Hit instead of the letter in flight.

```sh
# Append these arguments after --script <screenshot script> -- for the garden
res://scenes/game.tscn "dungeon 87" "tp 21 -36" "tp 21.85 -44.12" "activate 2 1 -1" "tp 23 -46" "tp 22.4 -46.4" ui
# For the fishing village
res://scenes/fishing_village.tscn touch "tp 21 -36" "tp 21.85 -44.12" "activate 2 1 -1" "tp 23 -46" "tp 22.4 -46.4" ui
```

For the other orientation set the Game instance's opening Seed to 4 for the check.
Use 1650 × 760, `pad`, `tp -43 6.4`, `tp -46 6`, then `tp -46.6 6.4` to cross the Exit.
The delivered scene opens Seed 87.

## How it works

- [Game](../../scenes/game.gd) accepts the opening Level and Seed from the scene. The
  [quay Level](../../scenes/quay.tscn) and the standard Dungeon both instance the same
  [ground and navigation](../../scenes/dungeon_ground.tscn) and [Exit](../../scenes/dungeon_exit.tscn).
- [DungeonLayout.keep_exit_room](../../scenes/dungeon_layout.gd) runs after normal generation
  and validation for the study alone. Keep the 5 × 9 room, its 2 × 6 approach and its Pack.
  Close the cut end with the usual wall rule and put the Entrance halfway along the approach.
  The same cells drive the tiles, navigation bake and maps. No extra random draws.
- [SceneryPrints](../../rendering/scenery_prints.gd) reads each sheet's pixel size. It places
  a unit quad by its bottom edge, scales it by the crop aspect ratio and height and passes
  the normalised crop to the existing paper shader. Both regions use the same visibility
  checks, gate position and postbox. Three cells behind the steps stay clear.
- [Quay](../../rendering/coast/quay.gd) copies the tile library and its meshes locally to
  change materials without changing collision or the garden. It places houses on straight
  full walls and smaller prints on the caps and exposed faces. The [timber shader](../../rendering/coast/timber.gdshader)
  projects one print across a 5.5 × 4.2 m patch. The visible wall multipliers remain 0.62 and
  0.34. Posts extend down to −0.46 m with the [harbour](../../rendering/coast/harbour.gdshader)
  at −0.38 m. No leaf mask. The [lighting](../../rendering/coast/quay.tscn) keeps the garden
  direction, changes sun energy from 0.90 to 0.96, shadow opacity from 0.78 to 0.71 and
  cool ambient energy from 0.62 to 0.57. The warm Exit light is shared.

## Verification

A continuous 1536 × 864 playthrough used movement actions and simulated screen touches to
[aim](../../docs/art/references/coast/aim.jpg), cast, hold the Attack, defeat the Pack,
[see a Drop](../../docs/art/references/coast/drop.jpg) and walk out. Only the test set the
Drop generator's seed to 2. All seven play checks matched the starting build `75b21d6`.
The [room tests](../../tests/test_fishing_village.gd) also check death, restart, the route
and return to the garden. Run the file with a window to read back the actual gate and
postbox transforms. Hardware touch, a physical controller and handheld frame time remain
untested.
