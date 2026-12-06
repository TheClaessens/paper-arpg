# 01: The Minimap shows the nearby Dungeon

**What to build:** In a Dungeon, the Minimap in the HUD's top-right corner shows the floor and walls around the player's Character, with the player's arrow at its centre, turning with the camera. Cells within Map reach become Explored as the Character walks, and the Explored cells start empty whenever the Level changes. In the sandbox, nothing shows. There is no Fog of war fade yet, and no Enemies.

Start by merging `master` into the `minimap` branch: the maps use the Theme from the UI design system (#35).

See `.scratch/minimap/spec.md`, rules 1–5 (without the Fog of war), 7 (the player's arrow) and 11.

**Blocked by:** None (can start immediately).

**Status:** ready-for-agent

- [ ] The map HUD sits under `HUD`. `Game.change_level()` gives it the new Level (a Dungeon, or nothing), and `Game` gives it the player and the camera.
- [ ] `Dungeon` keeps the layout it builds from, and the map reads its floor and wall cells from it.
- [ ] Explored: every floor and wall cell within Map reach (12 m, exported, straight line through walls) becomes Explored, checked each time the Character enters a new cell.
- [ ] One projection, along the camera's flattened right and back axes with the back axis squashed to 0.6. The Character is always at the map's centre.
- [ ] The Minimap: a fixed 218 × 137 box at 8.8 units a metre, with one joined Surface-dark floor piece, the 4-unit white Cut edge as its walls, the Ink shadow 4 below, and the 14-unit arrow along the Character's Facing. One drawing script with exports, so the overlay can reuse it.
- [ ] `tests/test_map_hud.gd`: cells within reach are Explored and cells beyond it aren't, through walls too; Explored is empty after `change_level`, for a new Dungeon and for a restart; the projection puts a cell straight up the screen above the centre and one straight right to its right; nothing shows in the sandbox.
- [ ] `tests/test_game.gd`: `HUD/MapHud` follows the Level after the `level` and `dungeon` commands.
- [ ] `tools/check.sh` passes.
