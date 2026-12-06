# 02: Enemies on the Minimap

**What to build:** The Minimap shows each living Enemy within Map reach as a red dot with an Ink edge. A dot goes when its Enemy dies, and no Enemy beyond Map reach shows.

See `.scratch/minimap/spec.md`, rules 5 ("What"), 7 (an Enemy) and 11 (`enemies()`).

**Blocked by:** 01.

**Status:** ready-for-agent

- [ ] `Dungeon.enemies()` gives its living Enemies.
- [ ] A red dot, 8 across with an Ink edge, for each Enemy within Map reach, kept at least 7 inside the Minimap's box.
- [ ] `tests/test_map_hud.gd`: the Minimap shows no Enemy beyond Map reach, and a dead Enemy is gone from it.
- [ ] `tools/check.sh` passes.
