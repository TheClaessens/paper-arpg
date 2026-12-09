# 04: HUD top row

**What to build:** The HUD's top row: the Pause button on its own at the top left, the status group beside it (Level badge, the player's Health with its number, the Experience bar), the Map button and the Minimap's place at the top right, and on a controller the START Pause and BACK Map hints in place of the two buttons, with the Minimap moving into the corner.

See `.scratch/ui-overhaul/spec.md`: "HUD by touch", "HUD on a controller", Q1 to Q7, Q19, Q41.

**Blocked by:** 01.

**Status:** needs-info

- [ ] New `ui/status_hud.tscn`, under `HUD` in `scenes/game.tscn`, showing the player's Health, Character level and Experience by signal from `Health` and `CharacterLevel`.
- [ ] Health: always shown (Q2), rounded up (Q3), the lost chunk white with a Red edge for 0.4 s, blinking under 25% (Q4).
- [ ] Experience bar: five pips and "0 / 5" (Q5, Q6). Level badge: "LV" and the Character level (Q7).
- [ ] The Pause button stands alone at the top left; the pause menu's corner button no longer turns into Back.
- [ ] The Map button shows while touch is in use (Q41); the Minimap sits 26 short of it, 274 × 172, and moves into the corner on a controller.
- [ ] `toggle_map` on the controller's Back button instead of L3 (Q19), in `project.godot`.
- [ ] `tests/test_status_hud.gd`: Health, its number and the lost chunk; Experience and the pips; the Character level. `tests/test_map_hud.gd`: the button and the Minimap's place follow the device.
- [ ] `GLOSSARY.md`: Minimap reworded for its place on a controller.
- [ ] `tools/check.sh` passes; screenshots of the touch and controller HUD.
