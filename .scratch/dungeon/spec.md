# The Dungeon: a test Level laid out from a Seed

Status: ready-for-human

The first "test gameplay" feature: a Level the game lays out by itself, where the player walks from an Entrance to an Exit past Packs of zombies. It stays in use for the rest of development as the place to playtest new Skills and systems. It sits between README steps and ships like one, on branch `dungeon`.

Settled in a grilling session on 2026-12-05 (four rounds), with a layout sketch (`.scratch/dungeon/sketch.html`, published as the "Dungeon layout sketch" artifact) and a research note (`.scratch/dungeon/research-dungeon-generation.md`). The sketch shows the layout rules, with two differences from this spec: it puts the stairs in a corner (rule 9 puts them in the middle of a wall), and its restarts have no cap (rule 13 adds one).

Words: **Dungeon**, **Seed**, **Entrance**, **Exit** and **Pack** are new glossary entries, committed with this spec. "The Dungeon's layout" is plain words for the data a Seed turns into, before any node exists (`DungeonLayout` in code). "Changing Levels" is plain words for the game scene freeing one Level and adding the next.

## What changes and why

Today the game scene instances one hand-built Level, the sandbox, and nothing changes Levels. The game-scene spec put off three things until "a session with a start and an end, or a Level not laid out by hand": changing Levels, a start marker in each Level, and Enemies placed by a spawner. This feature is that trigger, so all three come now, and nothing more.

After this feature:

- **The game starts in a Dungeon** with a random Seed. Reaching its Exit starts a new one at once, with a new Seed, so play loops. The player can't lose: Health stays at 0 without the player dying, as today.
- **The sandbox stays** the hand-built Level that the tools and play checks run on. They reach it with a new console command, `level <path>`.
- **The game scene gets a script** that changes Levels. The Dungeon signals up when the Exit is reached, and the game scene does the swap.

## The rules

### Layout (the Dungeon's layout, pure data)

1. **Same Seed, same Dungeon.** Every random draw comes from one `RandomNumberGenerator` with `seed` set to the Seed, in a fixed order. Never the global `randi()`, `randf()`, `Array.shuffle()` or `pick_random()`.
2. **Rooms.** A main path of 4–7 rooms runs from the Entrance room to the Exit room. Then 2–5 side rooms each join any room except the Exit room, including another side room, so a branch can run several rooms deep. Every room joins exactly one earlier room: the rooms form a tree, with no loops.
3. **Sizes.** A room is 5–9 floor cells a side, on the 1 m grid. A room's floor is at least 2 cells from any other room's floor.
4. **Corridors.** A room joins the room it hangs off by one straight corridor, 2 cells wide and 2–6 cells long. A corridor touches no room or corridor but its own two rooms.
5. **Walls.** Every cell next to a floor cell (diagonals included) that isn't floor is a wall. A wall cell with floor directly west of it, north of it, or north-west of it is a half wall, because it stands between that floor and the camera. Every other wall is a full wall. (This is the sandbox's own rule, found by reading its tiles.) The camera sees a wall's top, its south face and its east face, and the half wall's piece has bricks on its south face only. So a half wall with a wall south of it and none east of it is turned a quarter turn, so its bricks face east, and a half wall with no wall south or east of it is a corner half wall, a piece with bricks on both faces. Every other half wall stays as it is, its south and east faces hidden or bricked. (Added after a survey of 200 Seeds found brickless faces at outside corners and at corridor mouths: `.scratch/wall-corners/spec.md`.)
6. **Cracked floor.** Each floor cell is cracked floor with a chance of 1 in 8.
7. **Entrance.** The centre of the Entrance room.
8. **Packs.** Every room except the Entrance room gets 0–2 Packs, and the Exit room gets at least one. A Pack is 3–6 Enemies of the Dungeon's Enemy kind, within 1.5 m of the Pack's centre, at least 0.4 m inside the room's floor. Two Packs' centres are at least 3 m apart. Corridors get no Packs.
9. **Exit.** The stairs fill one cell of the Exit room, in the middle of its north or west side, whichever is farther from where its corridor comes in, against the wall, climbing toward it. The camera looks from the south-east, so the stairs always show it their steps, never their back (changed after the first hand check, when stairs on a near wall couldn't be seen). The stairs are solid: the player reaches the Exit by walking into them.
10. **A safe start.** No Enemy starts within 6.5 m of the Entrance. That clears the zombie's Aggro radius (6 m) plus the player's body radius (0.25 m), because Aggro notices the player's body, not their centre, so a new Dungeon never starts in a fight.
11. **A clear Exit.** No Enemy starts within 1.5 m of the stairs cell, so a Pack can't block the way in.
12. **Tuning.** The numbers in rules 2–4, 6, 8, 10 and 11 are the `@export`s of one `DungeonTuning` resource (`scenes/dungeon_tuning.gd`), with these values as its defaults. The Dungeon node exports it and hands it to its layout, which holds no numbers of its own. A new tuning value is one more export there.
13. **Retries, then a loud failure.** A room that can't be placed is tried again, up to 60 attempts. If the main path or a side room still can't be placed, the whole layout starts over with the RNG's next numbers, so the Seed still decides the result. After 100 restarts it fails with an error naming the Seed, and the Dungeon builds nothing from it: no tiles, no Packs, no bake.

### Building (the Dungeon's scene)

14. **The Dungeon is a Level.** `scenes/dungeon.tscn` has a `Node3D` root, `Dungeon`, built in the editor and holding:
    - the sandbox's `Sun` and `WorldEnvironment`;
    - a `NavigationRegion3D` with an empty `Tiles` GridMap that uses `scenes/dungeon_tiles.tres`;
    - an `Entrance` marker (`Marker3D`);
    - a `Packs` node.

    In `_ready` it lays out from its `seed` and builds from the layout: it sets the tiles, places the stairs and its Exit area, moves the Entrance marker, instances each Pack's Enemies under `Packs`, and bakes the navmesh.
15. **Tiles.** Floor, cracked floor, full wall and half wall use the tile library's items 0–3, as in the sandbox. The stairs become item 4, with a collision box like a wall's, turned with the GridMap orientation index that makes them climb toward the wall. Items 0–3 keep their ids and pieces. The corner half wall becomes item 5, with a collision box like a half wall's; a turned half wall is item 3 with the GridMap orientation index of a quarter turn about Y (rule 5). The sandbox's walls follow rule 5 too.
16. **The Exit area** is an `Area3D` over the stairs cell, 0.2 m wider than it on each side. Its mask is the `player` layer (2), so only the player's Character sets it off. The Dungeon emits `exit_reached` once, the first time the player's Character enters it. A warm `OmniLight3D` (`Exit/Light`) sits 1.4 m over the stairs, so the Exit reads from across the dark room. Banners beside the stairs wait until a hand check finds the light isn't enough.
17. **The navmesh is built from the layout, not from the tiles.** The Dungeon fills a `NavigationMeshSourceGeometryData3D` with two triangles per floor cell (the stairs cell is not floor) and bakes it with `NavigationServer3D.bake_from_source_geometry_data` into a `NavigationMesh` that copies the sandbox's settings but one: its `agent_max_climb` is 0.2, not the default 0.25 the sandbox's keeps. At a cell height of 0.1 the bake rounds 0.25 to 0.2 anyway, and warns that it did; 0.2 bakes the same navmesh without the warning. The bake runs synchronously, in `_ready`, before the Packs are placed. Floor tiles get no collision boxes.
18. **The navmesh lies where the sandbox's does.** Its floor bakes at y 0.2, so `path_height_offset` 0.2 on every `NavigationAgent3D` still holds. The faces go at whatever height gives that; a test checks it.

### Changing Levels (the game scene)

19. **Every Level has an `Entrance` marker.** The sandbox's sits at the origin, where the player's Character starts today. A Dungeon moves its own (rule 14).
20. **The game scene's script changes Levels**, in this order:
    1. It takes the old Level out of the tree with `remove_child`, then `queue_free`s it, so two Levels' navmeshes and colliders never overlap for a frame.
    2. It frees every other child of `World` except the player's Character: anything of the player's still in flight.
    3. It adds the new Level as `World`'s last child, after the player's Character, so the player still takes their physics step first.
    4. It puts the player's Character on the new Level's Entrance marker, with no velocity.
    5. It restores the player's Health to full, even from 0 (rule 30).
    6. It hands the pause menu the Seed, or no Seed for a Level that has none.

    The player's Skills, Skill bar and Cooldowns carry over unchanged.
21. **Reaching the Exit** starts a new Dungeon with a new random Seed (rule 20), deferred to the end of the physics step that noticed it.
22. **Console commands**, registered by the game scene's script in `_enter_tree`:
    - `level <path>` changes to the Level at that `res://` path. A Dungeon reached this way gets a random Seed.
    - `dungeon [seed]` changes to a new Dungeon with that Seed, a whole number of 0 or more, or with a random one when no Seed is given.

    Both answer with the Level and the Seed they changed to.
23. **The game starts in a Dungeon.** `scenes/game.tscn` no longer instances the sandbox. Its script changes to a Dungeon with a random Seed in `_ready`. A random Seed is a whole number from 0 to 999 999.
24. **The pause menu shows the Seed** as one line, `Seed 123456`, under its buttons, in the menu's own label style. In a Level with no Seed, the line is hidden. The HUD never reaches into a Level: the game scene hands the Seed down (rule 20).
25. **The tools keep the sandbox.** Every `tools/play_check.sh` case, and the examples in the headers of `tools/simulate.gd` and `tools/screenshot.gd`, start with `level res://scenes/sandbox.tscn`. `play_check.sh` prints the same checksums as on `master`: it compares only position lines.

### Names

26. **The sandbox's GridMap node `Dungeon` becomes `Tiles`**, because "Dungeon" is now a glossary term for something else. `scenes/dungeon_tiles.tres` and `.tscn` keep their names, which come from the art pack, Kenney Mini Dungeon. Finish with a search for the old node name across code, tests and docs.

### Player death

Settled in a fifth grilling round on 2026-12-05, after ticket 01 found that rule 20.5 couldn't heal a player at 0 Health.

27. **At 0 Health the player dies**, once, as an Enemy does. Their Controls and Skills stop entirely: no input is heard, no aim shows, the Cooldowns hold, and the Skill bar drops every press and hold and takes no new ones, so nothing sent while dead goes off once restored. Their body and Hurtbox come off every collision layer, their Health bar hides, and their Standee sinks. The player's Character is not freed: it carries over.
28. **Death restarts the current Level** 1.5 s after the sink ends. A Dungeon rebuilds from its own Seed, and any other Level from its scene file. The restart is a Level change by rule 20, so the player is restored and stands on the Entrance. A restart belongs to the death that set it going: if the player is restored first, by any change of Level, it is called off, so a second death waits for its own sink and 1.5 s.
29. **Enemies stand still while the player is dead.** An aggroed Enemy stops chasing and stays where it is until the Level restarts.
30. **Health can be restored**: back to full, even from 0, which ends death. It is the only way out of death; Damage and healing still do nothing to a dead Health.
31. **`immortal`** is a console command the Player registers, like `tp`. It toggles a mode where the player's Health never drops below 1, so a playtest of a Skill isn't cut short. It answers `immortal on` or `immortal off`.
32. **No death screen.** There is no text and no menu; the sink and the restart are the whole of it.

## Code shape

- **`scenes/dungeon_layout.gd`, `class_name DungeonLayout`, a `RefCounted` with no nodes.** It is made with the Dungeon's `DungeonTuning` and laid out from a Seed, and gives:
  - the floor cells, each marked cracked or not;
  - the wall cells, each marked full or half;
  - the rooms as `Rect2i`s, the main path's length, and the corridors;
  - the Entrance as a point in metres;
  - the stairs cell, and the side the stairs climb toward;
  - each Pack's spots: where its Enemies start, in metres.

  It has a `problems() -> PackedStringArray` that checks rules 2–11 on the result. The tests call it, and a debug build asserts it is empty after laying out.
- **`scenes/dungeon.gd`, `class_name Dungeon`, on `scenes/dungeon.tscn`'s root.** It exports its `tuning: DungeonTuning` (rule 12), plus `enemy_kind: PackedScene` (the zombie) and `seed: int`. It builds from a `DungeonLayout` in `_ready` and emits `signal exit_reached`. It reads only its own children.
- **`scenes/game.gd` on `scenes/game.tscn`'s root.** It exports `world`, `player` and `pause_menu`, and changes Levels (rules 20–23). It connects a Dungeon's `exit_reached` when it adds one.
- **`ui/pause_menu.gd`** gets `show_seed(seed: int)` and `hide_seed()`, and a `Seed` label in `ui/pause_menu.tscn`.

GridMap cell (x, z) covers [x, x+1] × [z, z+1] (conventions, "Levels and navigation"). The layout works in cells; positions it gives in metres use cell centres.

## Tests

- **`tests/test_dungeon_layout.gd`**, pure data, no scene tree:
  - 1000 Seeds each give a layout with no `problems()`. The test names the first failing Seed.
  - The same Seed gives the same layout twice: every cell, room and Enemy position.
  - Two different Seeds give different layouts.
  - `problems()` catches each broken rule, from a layout the test breaks by hand: a room too small, rooms too close, a corridor 1 wide, an Enemy within 6 m of the Entrance, an Exit room with no Pack, floor that isn't connected, and a half wall on the wrong side.
- **`tests/test_dungeon.gd`** builds `scenes/dungeon.tscn` with Seed 1 in the tree:
  - its tiles match its layout, cell for cell, the stairs and each half wall's turn and corner included;
  - the Entrance marker sits at the layout's Entrance;
  - it has one Enemy per spot in the layout;
  - after `NavigationServer3D.map_changed`, a path from the Entrance reaches the floor cell in front of the stairs, and the navmesh lies at y 0.2;
  - a body on the `player` layer entering the Exit area emits `exit_reached` once.
- **`tests/test_game.gd`** grows. The main scene starts in a Dungeon, and the pause menu shows its Seed. `level res://scenes/sandbox.tscn` leaves exactly one Level in `World`, the player on the sandbox's Entrance at full Health, no Projectile of the player's left in `World`, and the Seed line hidden. `dungeon 42` gives a Dungeon with Seed 42. `exit_reached` leads to a Dungeon with a new Seed.
- **The Dungeon's safe radius is at least the zombie's Aggro radius plus the player's body radius**, checked by reading the scenes, so changing one without the other fails.

The layout test is the only slow one. If 1000 Seeds take over 2 s, it runs 200.

## Checking by hand (the developer)

On the desktop and on the iPhone (`tools/deploy_ios.sh`):

- Walk five Dungeons, from the Entrance to the Exit.
- Check that the walls never hide the player.
- Check that Packs chase through the corridors.
- Check that the swap at the Exit feels right without a fade.
- Check that the Seed in the pause menu rebuilds the same Dungeon with `dungeon <seed>`.

On the iPhone, time the bake: an `--verbose` print around it is enough. It moves to a background thread only if the hitch shows (research note, Risks).

## Docs this reopens

- **`docs/agents/godot-conventions.md`, "Levels and navigation":**
  - every Level has an `Entrance` marker;
  - the game scene's script changes Levels, in rule 20's order;
  - a Dungeon bakes its navmesh at runtime from its layout, while the sandbox keeps its edit-time bake;
  - the tools start with `level res://scenes/sandbox.tscn`;
  - the layout draws only from its own RNG.
- **The same file, "Tests and checks":** the tool examples gain the `level` command.
- **`.scratch/game-scene/spec.md`, "Out of scope":** changing Levels, the start marker, a script on the game scene, and Enemies placed by a spawner are now built here. Leave that spec as it was; this one says so.

## Settled edge cases

Open rules A–D, settled by the developer as recommended on 2026-12-05.

- **A. A clear Exit (rule 11):** no Enemy within 1.5 m of the stairs, so a Pack can't block the Exit.
- **B. Random Seeds (rule 23)** run from 0 to 999 999, so they're short to read and type.
- **C. The layout test's size:** 1000 Seeds, dropping to 200 if it takes over 2 s.
- **D. `dungeon` with no Seed while in a Dungeon** gives a new random Seed, not the current one. `dungeon <current seed>` rebuilds the same Dungeon fresh, with its Enemies back in place.

## Out of scope

Each item below comes back when the trigger after its colon happens.

- **Props in rooms:** a test needs Enemies to path around things inside a room.
- **A Pack that takes Aggro together:** a playtest wants it.
- **A fade, or a "Dungeon cleared" screen, at the Exit:** polish.
- **Loops in the layout, room templates, more Enemy kinds per Dungeon, difficulty and pacing:** real content needs them.
- **A minimap, or a marker showing the way to the Exit:** a playtest finds Dungeons hard to navigate.
- **A death screen, lives, or a penalty for dying:** a playtest asks for them. A screen gets a design pass first.
- **A banner or other mark at the Entrance:** decoration.
- **Baking on a thread:** the iPhone shows a hitch.
- **A headless bake of the sandbox:** the sandbox is edited again. Its edit-time bake still needs a window.

## Known limits

- A Seed gives the same Dungeon on every platform with this engine version. Godot doesn't promise the same results in a future version (research note, Godot 4.7).
- Paths are empty for about 2 physics frames after a Dungeon's bake. Enemies re-path when the map changes, and an Enemy only paths once it has Aggro, which rule 10 keeps away at the start.
- The browser sketch's Seeds don't match the game's.

## Done when

- [ ] Rules 1–32 hold, and the tests above pass in `tools/check.sh`.
- [ ] `tools/play_check.sh` prints the same checksums on this branch as on `master`.
- [ ] The developer has walked Dungeons on the desktop and the iPhone, and reported the bake time.
- [ ] The docs this spec reopens say what it says.

## Tickets

1. `issues/01-changing-levels.md`: the Entrance marker, the `Tiles` rename, the game scene's script with `level <path>`, the pause menu's Seed line, and the tools. The game still starts in the sandbox at this point.
2. `issues/02-dungeon-layout.md`: `DungeonLayout` and `tests/test_dungeon_layout.gd`. Pure data, and independent of ticket 01.
3. `issues/03-dungeon-scene.md`: the stairs tile, `scenes/dungeon.tscn`, the runtime bake, the Exit, `dungeon [seed]`, and starting the game in a Dungeon. Blocked by 01 and 02.
4. `issues/04-hand-check.md`: the developer's hand check, and the editor's resave committed on its own. Blocked by 03 and 05.
5. `issues/05-player-death.md`: rules 27–32. Blocked by 03.
