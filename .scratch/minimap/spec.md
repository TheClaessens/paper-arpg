# Minimap

Status: done

A **Minimap** in the HUD's top-right corner and a **Map overlay** that Tab, L3 or the Map button turns on and off (see GLOSSARY.md: Minimap, Map overlay, Map reach, Explored, Fog of war). Both draw the **Dungeon** simply: floor, walls, the player's **Character** as an arrow and **Enemies** as red dots, the way popular action RPGs do. It follows the Paraframe board "Paper ARPG UI" (https://paraframe.app/boards/01m93dr3h50rsw118qegj2agnd): the frames "Minimap · Corner" and "Minimap · Overlay". Workshopped with the developer on 2026-12-06: the "no panel" Minimap, where the Dungeon's own shape is the cut-out piece, over a framed panel or a paper sheet; solid walls and a faded Fog of war; no door markers until there are doors.

It is drawn in the Paper cut-out look (`.scratch/ui-design-system/spec.md`) and uses its Theme, so its code waits until the UI design system's PR (#35) is merged.

## Requirements

Sizes are in viewport units, the base viewport being 648 tall, as everywhere else in the HUD. The frames are 738 tall, so a frame's pixel is 0.88 units.

1. **Only in a Dungeon.** In any other Level, such as the sandbox, the Minimap, the Map button and the Map overlay don't show, and the overlay is off.
2. **Map reach**: 12 m, exported on the map's scene. It is a straight-line distance on the ground from the Character's position to a cell's centre, through walls.
3. **Explored.** Every floor and wall cell within Map reach of the player's Character becomes Explored, checked each time the Character enters a new cell. The Explored cells start empty whenever the Level changes: a new Dungeon, and the restart after the player's death too.
4. **One projection for both maps.** Each map turns the same way as the camera, so up on the map is up on the screen: a ground offset from the Character goes to the screen along the camera's flattened right and back axes (as `Controls.ground_axes()` reads them), and the back axis is squashed to 0.6, as the camera's tilt foreshortens the floor. The map reads the camera it is given, so it still matches if the camera turns. The Character is always at the map's centre.
5. **Minimap** ("Minimap · Corner"):
   - **Where**: a fixed box, 218 × 137, whose top sits on the safe-area margin and whose right side is 16 left of the Map button. It doesn't move as the Character walks.
   - **Scale**: 8.8 units a metre.
   - **What**: every cell within Map reach (all of them Explored, by rule 3), the Enemies within Map reach, and the player's arrow.
   - **No panel**: the floor is one joined dark piece (Surface dark), with no seams where a corridor meets a room. Walls are the 4-unit white Cut edge around the floor, with the Ink shadow 4 below, as on every piece.
   - **Fog of war**: where Map reach ends, the map has no edge. The floor fades out smoothly over its last 15% of reach, and the walls let go a little earlier (from 79% to 97% of reach), so the last thing to dissolve is the dark floor, not a white line. The fade is smooth, with no visible steps or pixels.
6. **Map overlay** ("Minimap · Overlay"):
   - **Where**: over the whole game, centred on the Character, under the HUD's buttons. It takes no input, so play goes on beneath it.
   - **Scale**: 16 units a metre.
   - **What**: every Explored cell, the Enemies within Map reach (no Enemy outside it, even in an Explored room), and the player's arrow.
   - **Two steps**: the room the Character is in, and the corridors that leave it, at full strength, with a floor of Ink at 14%. Every other Explored room and corridor at half strength, with no floor fill. When the Character is in a corridor, that corridor and the rooms it joins are at full strength.
   - **Walls**: a 4-unit Surface line with a solid Ink shadow 4 below. No wall line is drawn across the Character or its Health bar: they stop at a clear zone around both.
   - **Fog of war**: where the Explored cells end, at an exit into cells not yet Explored, the walls and floor fade out smoothly into the game over about 3 m, with no end line. A solid line is only ever a wall.
   - While it shows, the Minimap doesn't. It turns off whenever the Level changes, so every Dungeon starts with it off.
7. **The marks**, the same on both maps:
   - **The player**: a white arrowhead pointing along the Character's Facing, with a 2-unit Ink edge outside the white: 14 units long on the Minimap, 17 on the overlay. On the overlay it sits on the ground at the Character's feet, clear of the Standee.
   - **An Enemy**: a red dot with an Ink edge, 8 across on the Minimap and 11 on the overlay, kept at least 7 inside the Minimap's box. It goes when the Enemy dies.
   - No door markers, no Exit and no Pack markers.
8. **Map button**: a System button with a map icon, in the top-right corner on both safe-area margins, mirroring Pause. It shows only once touch is used: hidden until the first touch of a launch, then shown for the rest of it. It toggles the Map overlay. It is a `TouchScreenButton` underneath, so a second finger can press it while the thumb holds the Touch stick, as the Skill slots do.
   - **On**: while the overlay shows, the button is latched: down 4 units onto its shadow, which disappears, its fill Surface dark, the white Cut edge and icon kept. It never turns amber: amber stays "selected".
9. **Controls**: a new action `toggle_map`, on Tab and the controller's L3 (pressing the left stick). L3 is for now: the controller's button isn't settled. Pressing it, or the Map button, turns the Map overlay on or off.
10. **Two additions to the design system**, to add to its spec and the Theme with this feature:
    - The latched System button (rule 8).
    - The Fog of war fade (rules 5 and 6) is the one gradient in the UI. Everything else stays flat with hard edges.
11. **Where the code goes**:
    - `ui/map_hud.tscn`, under `HUD` in `scenes/game.tscn`, holds the Minimap, the Map overlay and the Map button. It keeps the Explored cells and the overlay's on/off state, and handles `toggle_map`.
    - `Game.change_level()` hands it the new Level (call down): a Dungeon, or nothing for another Level. `Game` also hands it the player and the camera.
    - `Dungeon` keeps the layout it builds from (`layout`), and gives its living Enemies (`enemies()`), so the map reads the floor and wall cells and the Enemies from it.
    - Both maps draw with one script, exported for each (units a metre, which cells, the fade), from the layout's cells in `_draw()`, with colours from the Theme.

## Tests

- **`tests/test_map_hud.gd`**:
  - Cells within Map reach of the Character become Explored, and cells beyond it don't, through walls too.
  - The Explored cells start empty after `change_level`, for a new Dungeon and for a restart.
  - The projection puts a cell straight up the screen from the Character above the map's centre, and one straight right to its right.
  - `toggle_map` and the Map button each turn the overlay on and off, and the Minimap hides while it shows.
  - In the sandbox, the Minimap, the Map button and the overlay are hidden.
  - The Map button stays hidden until the first touch, then shows.
  - The overlay is off after `change_level`.
  - The Minimap shows no Enemy beyond Map reach, and a dead Enemy is gone from both maps.
- **`tests/test_game.gd`** grows: `HUD/MapHud` follows the Level after `level` and `dungeon` commands.

## Hand check

On the iPhone, in a Dungeon:
- The Minimap reads at a glance at arm's length: rooms, corridors, the arrow, the red dots.
- A wall and the Fog of war never look alike, on either map.
- The Map button opens and closes the overlay while the other thumb walks, and the overlay doesn't hide what matters to a fight.

## Out of scope

- Doors and their markers, the Exit's stairs, Pack or loot markers, Enemy rarities in colour.
- Zooming or panning the overlay, a separate full-screen map screen, a map in the pause menu.
- Line of sight: cells become Explored through walls.
- Remembering Explored cells between Dungeons or between launches, or across the restart after the player's death (left for later, 2026-12-06).

## Open

- ~~**L3 and the Console**~~: settled 2026-12-09 by `.scratch/ui-overhaul/spec.md` Q19: `toggle_map` is on the controller's Back button, so L3 is free and pressing both sticks for the Console opens nothing else. The same spec's Q12 first made the Map overlay the **Map**, a Menu screen that pauses the game, and dropped the latched button and the clear zone (rules 6, 8 and 10); the developer has since overruled that (below). Both maps now share the overhaul's drawing (its "Map and Minimap" section): an Indigo Hatched floor with the current room lighter, walls as a Cut edge outside an Ink line, and larger marks, in place of rule 5's floor and walls and rule 7's sizes.
- **Refinement after the iPhone test** (2026-12-09, `ui-refine-minimap` branch): the Minimap's white edge vanished over the light world, so the walls gain a thin Ink rim outside the Cut edge (the HUD frames draw one). The Minimap's fade at Map reach (rule 5) spares the room or corridor the Character is in, out to 1 to 2 m beyond it, so a big room never fades under the Character; the Minimap draws only Explored cells and that room. An Enemy's dot (rule 7) shows only where the floor under it is drawn at full strength: on a floor cell, inside the Minimap's fade, and on the Map on an Explored cell. Rule 6's fade where the Explored floor ends goes: it left stray faded wall pieces at the Dungeon's far ends. The Map draws every Explored cell at full strength and nothing else, and its floor simply stops where the Explored cells end, with no line, so a solid line is still only ever a wall. Cells Explored through walls (rule 3) now show as small pieces at full strength.
- **The overlay again** (2026-12-09, `ui-map-overlay` branch): the developer overruled Q12: "the map was always supposed to be overlay". The Map overlay draws over play and doesn't pause, as rules 6, 8 and 9 have it, in the overhaul's drawing (its "Map and Minimap" section). Rule 8's latched button comes back with a Well face, as it was built, not Surface dark and pressed down. Rule 6's clear zone comes back, now over the floor as well as the walls, since the floor is a solid Indigo piece. Its two strengths become one: the floor and walls are drawn whole at half strength, with the current room lighter. No title, Back, legend or Seed.
