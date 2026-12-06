# 02: The Dungeon's layout

**What to build:** `scenes/dungeon_layout.gd` (`DungeonLayout`, a `RefCounted` with no nodes) turns a Seed and the tuning values into the Dungeon's layout. `problems()` checks the result. `tests/test_dungeon_layout.gd` covers it. See `.scratch/dungeon/spec.md`, rules 1–13 and "Code shape"; the research note covers RNG pitfalls and retry caps.

**Blocked by:** None. Independent of 01.

**Status:** done

**Files:** `scenes/dungeon_layout.gd` (new), `tests/test_dungeon_layout.gd` (new).

- [x] 1000 Seeds (or 200, by settled edge case C) lay out with no problems, and the same Seed gives the same layout.
- [x] `problems()` catches each hand-broken rule the spec's Tests list.
- [x] No global random calls in the layout.
- [x] `tools/check.sh` passes.
