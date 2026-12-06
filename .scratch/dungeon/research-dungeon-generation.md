# Research: how procedural dungeons are built, and what that means for our Dungeon

Researched 2026-12-05. Sources are linked per claim; **[secondary]** marks a claim that rests only on a write-up by someone other than the developer. Godot source is quoted at tag `4.7-stable`. Claims marked **[measured]** come from a throwaway headless script run in the scratchpad (not in the repo) on this Mac with Godot 4.7.2.stable: a 60×40 GridMap of 2400 cells, box-shaped floor and wall items, NavigationMesh cell size 0.1, agent radius 0.3. TinyKeep's own Reddit post and gamedev.net thread refused a fetch, so TinyKeep comes from a third-party write-up.

## Summary and recommendation

- **Our algorithm is a known one.** Picking a room, trying a feature beside it, and rejecting on overlap is Mike Anderson's "Dungeon-Building Algorithm" ([RogueBasin][anderson]), Diablo 1's room "budding" **[secondary]** ([Boris the Brave][diablo]) and the rejection step in Nystrom's generator ([Rooms and Mazes][nystrom]). It builds a tree by construction and gives an explicit main path, which is what we want. None of the other families fits a tree with a main path better (table below).
- **Lay out first, build second.** Data first, nodes second is the usual shape: Spelunky picks room templates on a 4×4 grid, then "the level map is scanned" for monster spots ([PCG book ch. 3, p. 51][pcg3]). Anderson adds stairs and monsters after the layout ([RogueBasin][anderson]). Diablo works on an abstract "predungeon" before it picks tiles **[secondary]** ([Boris the Brave][diablo]).
- **The shape for us:** a pure `RefCounted` class turns a Seed into data (cells, rooms, main path, Entrance, Exit cell, Pack spots) with its own `RandomNumberGenerator`. A `Dungeon` scene built in the editor (GridMap, NavigationRegion3D, light, a Packs node) has a script that reads that data and sets cells, places the stairs and instances the Packs. The tuning ranges are `@export`s on the Dungeon node. The class needs a name: propose a glossary entry first (for example "Layout"), or use plain words.
- **Two parts of the navmesh plan break as written** (details under Godot 4.7):
  1. A bake made in the same call as `set_cell_item` finds **no colliders**, because GridMap builds its physics shapes in a deferred call. Wait one frame first.
  2. The NavigationMesh default `PARSED_GEOMETRY_BOTH` makes GridMap give **meshes only**. Set `PARSED_GEOMETRY_STATIC_COLLIDERS` explicitly.
- **Biggest risks:** paths stay empty for about 2 physics frames after the bake; the sketch's retry loop has no cap; side rooms can fail without anyone noticing; bake time on the iPhone is unmeasured (26 ms here).

## Layout algorithms

| Family | Good at | Costs | Fits a tree with a main path? |
|---|---|---|---|
| **Rejection-sampled attachment** (ours) | Tree and main path by construction; simple. Tyrant tries "300 or so features" and "only 40 or so" fit ([Anderson][anderson]) | Placement can fail, so it needs retries; Nystrom caps the attempts ([Nystrom][nystrom]) | **Yes** |
| **BSP** | "guarantees that no two rooms will be overlapping"; a structured look ([PCG ch. 3, p. 34][pcg3]) | Fills a rectangle; the main path is not explicit | Partly |
| **Random rooms, separation, Delaunay + MST** (TinyKeep) | Organic layouts; loops from re-added edges **[secondary]** ([Adonaac][tinykeep]) | A physics simulation to separate rooms, a triangulation library; floats snapped to the grid | Overkill: we want the MST and no loops |
| **Graph first** (Dormans' mission → space; Gungeon "flows") | Pacing, locks and keys. Mission to space is "one of the hardest steps" ([PCG ch. 5, pp. 85–88][pcg5]). Gungeon authors its flows and backtracks "up to 3 times" **[secondary]** ([Boris the Brave][gungeon]) | Grammar authoring | We already do the light version: Dormans' strategy 2, a mission as "building instructions", which "works best for very linear games" ([PCG ch. 5, p. 88][pcg5]) |
| **Templates / prefabs** (Spelunky rooms, Gungeon rooms) | Authored quality inside rooms ([PCG ch. 3, pp. 49–51][pcg3]) | Content to author | Later, for furnished rooms |
| **Cellular automata** | Caves; very fast | "not possible to create a map that has specific requirements, such as a given number of rooms" ([PCG ch. 3, p. 44][pcg3]) | No |
| **Drunkard / digger agents** | Organic tunnels | "much more unpredictable"; "no guarantee" against overlap ([PCG ch. 3, p. 39][pcg3]) | No |
| **Wave Function Collapse** | Local similarity to an example | Can hit a contradiction and stop; no global connectivity unless constrained ([WFC README][wfc]) | No |

## Determinism, validation and tests

- Deterministic PCG "allows the regeneration of the same content given the same starting point" ([PCG ch. 1, §1.6.5][pcg1]). Constructive generation runs in one pass; generate-and-test loops "until a satisfactory solution is generated" (§1.6.6). Rejection sampling with a restart is generate-and-test.
- "The most reliable generators are the ones where you can concretely describe constraints": list the deal-breakers, check them in code, and regenerate on failure ([Compton][compton]). Diablo throws a level away when it has too little floor, when the stairs fail, or when its walkability check fails **[secondary]** ([Boris the Brave][diablo]).
- **For us:** a validation pass on the layout data checks room counts, corridor lengths, that the floor is connected (flood fill), the Exit room's Pack, and that no Pack is within 6 m of the Entrance. One GUT test runs it over about 1000 Seeds, and another checks that the same Seed gives the same layout. Both are pure data, so they need no scene tree.

## Godot 4.7

**RandomNumberGenerator.** PCG32 (XSH RR) ([pcg.cpp L6–15][pcg-c]). A Seed "will give a reproducible sequence" ([class ref][rng-doc]). `randi_range` is integer-only, unbiased bounded PCG ([random_pcg.cpp L79–94][pcg-int]), so it gives the same results on every platform. `randf` uses `CLZ32`, which is defined for GCC/Clang and MSVC ([random_pcg.h L38–48][pcg-clz]); without it there would be a lower-quality fallback (L96–120). A new instance calls `randomize()` in its constructor ([random_number_generator.h L61][rng-h]), so always set `seed`. The global `randi()`, `Array.shuffle()` and `pick_random()` share "a common, global random seed" ([Array][array-doc]), and the engine randomizes that seed at startup ([@GlobalScope.randomize][global-doc]). Never use them in the layout. The docs make no promise that a Seed gives the same Dungeon in a future engine version. Similar Seeds can give similar streams, because there is no avalanche ([class ref][rng-doc]). A different Seed per Dungeon is all we need. **[measured]** The same Seed gave the same draws on two runs.

**GridMap.** `set_cell_item` is a hash insert that marks its octant dirty, and every change in a frame is batched into one deferred `_update_octants_callback` ([grid_map.cpp L383–470, L1150–1157][gm-set]). **[measured]** 2400 calls took 0.6 ms. Collision shapes come from the MeshLibrary item's `shapes` and are added to each octant's static body only in that deferred update ([L746–753][gm-shapes]). Orientation is one of 24 indices, from `get_orthogonal_index_from_basis` ([GridMap][gm-doc]). Our `cell_center_y = false` and the rule "cell (x, z) has its centre at x + 0.5" both stay.

**Runtime navmesh.**
- Godot recommends colliders for a runtime bake. "For runtime (re)baking prefer using physics shapes as parsed source geometry" ([navmesh docs][nav-docs]). The engine warns when a bake reads visual meshes at runtime and suggests collision shapes or "geometry data procedurally in scripts" ([source_geometry_data_3d.cpp L200–212][geo-warn]).
- `NavigationRegion3D.bake_navigation_mesh(on_thread)` parses on the main thread, then calls `bake_from_source_geometry_data`, or its `_async` variant when `on_thread` is true. `bake_finished` is emitted on the main thread ([navigation_region_3d.cpp L227–250][reg-bake]). Parsing needs the root node inside the tree (godot_navigation_server_3d.cpp L1196).
- **GridMap under BOTH parses only meshes**: the collider branch is an `else if` behind the mesh branch ([grid_map.cpp L1740–1751][gm-parse]), and BOTH is the NavigationMesh default ([NavigationMesh][nm-doc]). **[measured]** With BOTH, the bake ignored the colliders and gave 2 polygons. With STATIC_COLLIDERS it gave 346. Godot's own chunk demo sets STATIC_COLLIDERS ([demo L28–31][demo]).
- **[measured]** A STATIC_COLLIDERS bake in the same call as `set_cell_item` gave 0 polygons. One `await process_frame` later, it baked in **26 ms** headless. A bake from procedural floor faces (`NavigationMeshSourceGeometryData3D.add_faces` with no parsing) took 20 ms. Collider parsing **works under `--headless`**. The project's headless failure is specific to its imported visual meshes: a headless bake of `BoxMesh` items did read the meshes. The exact cause is unverified.
- **Map sync.** "On the first frame the NavigationServer map has not synchronized region data and any path query will return empty" ([3D intro][nav-intro]). `navigation/world/map_use_async_iterations` defaults to true and "adds an additional delay" ([ProjectSettings][ps-async]). **[measured]** The iteration id first changed 2 physics frames after the bake. `NavigationAgent3D` reloads its path when its map changes ([navigation_agent_3d.cpp L818–819][agent-reload]), so Packs can be placed right away. Tests that ask for a path should wait for `NavigationServer3D.map_changed` or a new `map_get_iteration_id`. `map_force_update` is deprecated ([NavigationServer3D][ns-doc]).
- **A navmesh straight from the grid** (`NavigationMesh` vertices and polygons) is possible, but then agent radius erosion is ours to write. The middle way is to feed procedural faces from the layout data and bake: the docs say it can then run "entirely … on a background thread" ([navmesh docs][nav-docs]).

**Changing Levels.** `queue_free` deletes "at the end of the current frame"; until then the node stays in the tree ([Node][node-doc]). A NavigationRegion3D leaves its map on `NOTIFICATION_EXIT_TREE` ([L184–186, L401–402][reg-exit]). Calling `remove_child(old)` and then `queue_free()` before `add_child(new)` keeps two Levels' regions and colliders from overlapping for a frame. Both region changes take effect at the next sync.

## What to change in the plan

1. Set `geometry_parsed_geometry_type = STATIC_COLLIDERS` on the Dungeon's NavigationMesh.
2. Bake after `await get_tree().process_frame`, not in the same call as `set_cell_item`. Packs need no navmesh to be placed.
3. Floor collision boxes are only there for the bake. If they disturb Movement, feed floor faces from the layout data instead (20 ms, no frame wait, no floor colliders).
4. Cap the sketch's `for(;;)` restarts and fail loudly. Retry a side room that fails to attach (today `attach()`'s `false` is dropped, so a Dungeon can end up with fewer than 2 side rooms).

## Risks

- **Bake time on device:** 26 ms on a desktop, headless; the iPhone is unmeasured. Bake on a thread, or behind a loading moment, if it shows up as a hitch.
- **Rejection sampling:** a given Seed is deterministic as long as every draw comes from the one RNG in a fixed order. That breaks if the order depends on anything else (iterating `Dictionary` keeps insertion order, which is safe). A restart count without a cap is a hang waiting for a bad Seed.
- **Test speed:** layout tests are pure data and run in milliseconds. A build-and-bake test costs about 30 ms plus 2 or more physics frames. Keep it to one or two tests.
- **Unverified:** why the imported tile meshes bake no floor headless; whether the docs promise a stable RNG across engine versions.

[anderson]: https://www.roguebasin.com/index.php/Dungeon-Building_Algorithm
[nystrom]: https://journal.stuffwithstuff.com/2014/12/21/rooms-and-mazes
[diablo]: https://www.boristhebrave.com/2019/07/14/dungeon-generation-in-diablo-1/
[gungeon]: https://www.boristhebrave.com/2019/07/28/dungeon-generation-in-enter-the-gungeon/
[tinykeep]: https://www.gamedeveloper.com/programming/procedural-dungeon-generation-algorithm
[pcg1]: https://pcgbook.com/chapter01.pdf
[pcg3]: https://pcgbook.com/chapter03.pdf
[pcg5]: https://pcgbook.com/chapter05.pdf
[wfc]: https://github.com/mxgmn/WaveFunctionCollapse
[compton]: https://galaxykate0.tumblr.com/post/139774965871/so-you-want-to-build-a-generator
[pcg-c]: https://github.com/godotengine/godot/blob/4.7-stable/thirdparty/misc/pcg.cpp#L6-L15
[pcg-int]: https://github.com/godotengine/godot/blob/4.7-stable/core/math/random_pcg.cpp#L79-L94
[pcg-clz]: https://github.com/godotengine/godot/blob/4.7-stable/core/math/random_pcg.h#L38-L48
[rng-h]: https://github.com/godotengine/godot/blob/4.7-stable/core/math/random_number_generator.h#L61
[rng-doc]: https://docs.godotengine.org/en/4.7/classes/class_randomnumbergenerator.html
[array-doc]: https://docs.godotengine.org/en/4.7/classes/class_array.html#class-array-method-shuffle
[global-doc]: https://docs.godotengine.org/en/4.7/classes/class_%40globalscope.html#class-globalscope-method-randomize
[gm-set]: https://github.com/godotengine/godot/blob/4.7-stable/modules/gridmap/grid_map.cpp#L383-L470
[gm-shapes]: https://github.com/godotengine/godot/blob/4.7-stable/modules/gridmap/grid_map.cpp#L746-L753
[gm-parse]: https://github.com/godotengine/godot/blob/4.7-stable/modules/gridmap/grid_map.cpp#L1740-L1751
[gm-doc]: https://docs.godotengine.org/en/4.7/classes/class_gridmap.html
[nav-docs]: https://docs.godotengine.org/en/4.7/tutorials/navigation/navigation_using_navigationmeshes.html
[nav-intro]: https://docs.godotengine.org/en/4.7/tutorials/navigation/navigation_introduction_3d.html
[geo-warn]: https://github.com/godotengine/godot/blob/4.7-stable/scene/resources/3d/navigation_mesh_source_geometry_data_3d.cpp#L200-L212
[reg-bake]: https://github.com/godotengine/godot/blob/4.7-stable/scene/3d/navigation/navigation_region_3d.cpp#L227-L250
[reg-exit]: https://github.com/godotengine/godot/blob/4.7-stable/scene/3d/navigation/navigation_region_3d.cpp#L184-L186
[nm-doc]: https://docs.godotengine.org/en/4.7/classes/class_navigationmesh.html#class-navigationmesh-property-geometry-parsed-geometry-type
[demo]: https://github.com/godotengine/godot-demo-projects/blob/281a99f02178db944bcddef39aa694e3bfbe354a/3d/navigation_mesh_chunks/navmesh_chhunks_demo_3d.gd#L28-L31
[ps-async]: https://docs.godotengine.org/en/4.7/classes/class_projectsettings.html#class-projectsettings-property-navigation-world-map-use-async-iterations
[agent-reload]: https://github.com/godotengine/godot/blob/4.7-stable/scene/3d/navigation/navigation_agent_3d.cpp#L818-L819
[ns-doc]: https://docs.godotengine.org/en/4.7/classes/class_navigationserver3d.html#class-navigationserver3d-method-map-force-update
[node-doc]: https://docs.godotengine.org/en/4.7/classes/class_node.html#class-node-method-queue-free
