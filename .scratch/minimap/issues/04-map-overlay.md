# 04: The Map overlay on Tab and L3

**What to build:** Pressing Tab, or L3 on the controller, turns the Map overlay on and off. It draws over the whole game, centred on the Character and under the HUD's buttons. It shows every Explored cell: the room the Character is in and its corridors at full strength, every other Explored room and corridor at half. Play goes on beneath it. While it shows, the Minimap doesn't. A Level change turns it off.

See `.scratch/minimap/spec.md`, rules 6 (without the Fog of war and the clear zone), 7 and 9.

**Blocked by:** 01.

**Status:** ready-for-agent

- [ ] A new action, `toggle_map`, on Tab and the controller's L3, handled by the map HUD.
- [ ] The overlay uses the Minimap's drawing script at 16 units a metre: the current room and the corridors that leave it at full strength with an Ink floor at 14%, other Explored cells at half strength with no floor fill, 4-unit Surface walls with a solid Ink shadow 4 below.
- [ ] The marks at the overlay's sizes: a 17-unit arrow on the ground at the Character's feet, clear of the Standee, and 11-across Enemy dots, only within Map reach, even in an Explored room.
- [ ] It takes no input. The Minimap hides while it shows. It is off after `change_level`.
- [ ] `tests/test_map_hud.gd`: `toggle_map` turns the overlay on and off and the Minimap hides while it shows; the overlay is off after `change_level`; a dead Enemy is gone from the overlay.
- [ ] `tools/check.sh` passes.
