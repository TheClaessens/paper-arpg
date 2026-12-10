# The tests share one fixture for what they all set up

Status: ready-for-agent

Candidate 5 of the architecture review on 2026-12-10. Only tests change: no file outside `tests/` changes but `docs/agents/godot-conventions.md`.

## Today

Each test file sets up the same things in its own copy (counted on `master` at `bfdd744`):

| Piece | Files | The copies |
|---|---|---|
| A player in the tree with its physics switched off | 29 | the same three lines |
| Freeing every `Projectile` left in the test's node after a test | 11 | the same loop |
| A zombie at a spot (`_zombie_at`, `_zombie`) | 13 | the same core; six also record Hits, five make it stand still, one lowers its Health |
| A wall at a spot (`_wall_at`) | 3 | two identical, one takes a size |
| Raise a Skill one level and choose a Branch of its first Fork (`_choose`) | 6 | the same |
| A Skill found by its title (`_skill`) | 3 | the same |
| `_apart()`, which spreads a Skill's Forks over three Skill levels | 2 | identical |

The rules behind them ("physics off after `add_child`", "a ball lives beside its Character, so free it") are written in `docs/agents/godot-conventions.md` and remembered per file.

## What changes

1. **A new script, `tests/fixture.gd`**: static functions, preloaded as `const Fixture := preload("res://tests/fixture.gd")`, as `tests/floor.gd` is. No base script: every test file still extends `GutTest` and keeps its own `before_each` and `after_each`.
2. **What it offers**, each with a doc comment saying the rule it keeps:
   - `player(test) -> Player`: the player's scene, added to `test` with `add_child_autofree`, its physics switched off after that.
   - `free_thrown(test)`: frees every `Projectile` left in `test`.
   - `zombie_at(test, spot: Vector3, standing := false) -> Enemy`: a zombie added to `test` at `spot`; `standing` switches its physics off so it stays where it is put.
   - `wall_at(test, spot: Vector3, size := Vector3.ONE) -> StaticBody3D`: a box on the world layer.
   - `choose(test, player, skill, index)`: one more point, the Skill raised one level (asserted, as today), and Branch `index` of its first Fork chosen.
   - `skill_titled(player, title) -> Skill`.
   - `apart(player, skill)`: today's `_apart()`.
3. **Every test file that has one of these pieces calls the fixture for it, in this one step.** A file's copy is replaced only where it does exactly what the fixture's does. Where a file adds something of its own, it keeps a short helper that calls the fixture and adds it: a recorder connected to the zombie's Hurtbox, a lowered Health, `drops.chance = 0.0`, freeing `Burst`, `Drop` or `TeleportAnimation` nodes.
4. **A copy that turns out to differ** in a way the table above does not name (a different order that matters, another layer, another height) stays in its file and is reported, not bent to fit.
5. **`docs/agents/godot-conventions.md`, "Tests and checks"**, names the fixture where it now tells each file to do these by hand.

## Settled with the developer (2026-12-10)

1. What moves: the pieces that are the same in three or more files, and `_apart()`. The click and focus helpers of the Menu screen tests stay (they go with candidate 6), as does everything used in fewer than three files.
2. Static functions in `tests/fixture.gd`, not a base script.
3. The fixture's zombie is plain; recorders and a lowered Health stay in their files.
4. Every file adopts it now, in one PR.
5. The 96 `get_node("Skills/…")` paths stay as they are.

"Test fixture" is plain words for this script; it is no part of the game and gets no glossary entry.

## Tests

- No test is added, removed or renamed: `tools/check.sh` is green with the same 766 tests, and the list of test names is the same before and after (compared by a script).
- No assertion changes. A test's body changes only where it called a helper that moved.
- `git diff master --stat` shows only `tests/`, this folder and `docs/agents/godot-conventions.md`.

## Out of scope

- Any change to game code. New tests. A fixture for the Menu screens. The `Skills/…` paths. Helpers shared by two files other than `_apart()`.
