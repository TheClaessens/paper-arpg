# 06: The Map button

**What to build:** On touch, a Map button in the top-right corner, mirroring Pause, toggles the Map overlay. It is hidden until the first touch of a launch, then shown for the rest of it. A second finger can press it while the thumb holds the Touch stick. While the overlay shows, the button is latched: down onto its shadow with a Surface-dark fill.

See `.scratch/minimap/spec.md`, rules 1, 8 and 10.

**Blocked by:** 04.

**Status:** ready-for-agent

- [ ] A System button with a map icon, on both safe-area margins in the top-right corner, a `TouchScreenButton` underneath, as the Skill slots are.
- [ ] Hidden until the first touch of a launch, then shown. Hidden outside a Dungeon.
- [ ] Latched while the overlay shows: down 4 units onto its shadow, which disappears, its fill Surface dark, the white Cut edge and icon kept. It never turns amber.
- [ ] `.scratch/ui-design-system/spec.md` and the Theme record the latched System button.
- [ ] The Minimap's box sits 16 left of the button, as rule 5 says.
- [ ] `tests/test_map_hud.gd`: the Map button turns the overlay on and off; it stays hidden until the first touch, then shows; it is hidden in the sandbox.
- [ ] `tools/check.sh` passes.
