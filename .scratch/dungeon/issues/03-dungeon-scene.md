# 03: The Dungeon scene

**What to build:**

- Add the stairs to the tile library as item 4; items 0–3 keep their ids.
- Build `scenes/dungeon.tscn` with `scenes/dungeon.gd`: tiles, stairs, the Exit area, the Entrance marker and Packs, all from a `DungeonLayout`.
- Build the navmesh at runtime from the layout's floor faces.
- Add `dungeon [seed]`.
- Reaching the Exit starts a new Dungeon.
- The game starts in a Dungeon, and the pause menu shows its Seed.

See `.scratch/dungeon/spec.md`, rules 14–18 and 21–24, plus "Tests"; the research note covers the bake.

**Blocked by:** 01, 02.

**Status:** ready-for-agent

**Files:** `scenes/dungeon_tiles.tscn`, `scenes/dungeon_tiles.tres`, `scenes/dungeon.tscn` (new), `scenes/dungeon.gd` (new), `scenes/game.gd`, `scenes/game.tscn`, `tests/test_dungeon.gd` (new), `tests/test_game.gd`, `docs/agents/godot-conventions.md`.

- [ ] `tests/test_dungeon.gd` passes: the tiles match the layout, a path reaches the Exit, the navmesh lies at y 0.2, and the Exit signals once.
- [ ] The Dungeon's safe radius equals the zombie's Aggro radius, checked by a test.
- [ ] The game starts in a Dungeon, and `exit_reached` and `dungeon 42` change Levels as the spec says.
- [ ] The sandbox's tiles and navmesh are unchanged, and `tools/play_check.sh` matches `master`.
- [ ] `tools/check.sh` passes.
