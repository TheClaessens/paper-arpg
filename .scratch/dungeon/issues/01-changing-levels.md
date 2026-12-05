# 01: Changing Levels

**What to build:** The game scene can change Levels, still starting in the sandbox:

- The sandbox gets an `Entrance` marker at the origin.
- The sandbox's GridMap node `Dungeon` becomes `Tiles`. Search for the old name afterwards.
- `scenes/game.gd` changes Levels in rule 20's order and registers `level <path>`.
- The pause menu gets `show_seed`/`hide_seed` and a `Seed` line, hidden in the sandbox.
- The tools' cases and examples start with `level res://scenes/sandbox.tscn`.

See `.scratch/dungeon/spec.md`, rules 19, 20, 22 (`level` only), 24, 25 and 26, plus "Code shape" and "Docs this reopens".

**Blocked by:** None.

**Status:** ready-for-agent

**Files:** `scenes/game.gd` (new), `scenes/game.tscn`, `scenes/sandbox.tscn`, `ui/pause_menu.gd`, `ui/pause_menu.tscn`, `tools/play_check.sh`, `tools/simulate.gd`, `tools/screenshot.gd`, `tests/test_game.gd`, `docs/agents/godot-conventions.md`.

- [ ] `level res://scenes/sandbox.tscn` swaps Levels by rule 20, and `tests/test_game.gd` checks each step.
- [ ] The pause menu's Seed line is hidden in the sandbox.
- [ ] `tools/play_check.sh` prints the same checksums as on `master`.
- [ ] `tools/check.sh` passes.
