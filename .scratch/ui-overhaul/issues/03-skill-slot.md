# 03: Skill slot

**What to build:** The Skill slot's new shapes and states: the main slot a rounded diamond, the small slots discs, each in its Skill colour; Ready, On cooldown (with the coloured wedge), Just came off cooldown, Held and Empty, told apart by shape; and the Button badge while a controller is in use.

See `.scratch/ui-overhaul/spec.md`: shared rules 9 to 11, "HUD by touch", "HUD on a controller", Q20, Q24, Q26 to Q29.

**Blocked by:** 01.

**Status:** ready-for-agent

The developer settled Q20, Q24, Q26, Q27, Q28 and Q29 on 2026-12-09, each as the spec's proposed default.

- [x] Skill colours read from the Theme (Q24), with the fallback for a Skill without one.
- [x] The main slot is a 108-unit diamond; its touch area stays a circle (Q29). The fan keeps `fan_radius` 190 and `fan_spread` 110°.
- [x] Each state as in the spec's table. The pencil shader draws the wedge, the share of the Cooldown left in the Skill colour (Q28), in place of `CooldownSweep`, so it follows the wobbling edge and the diamond; the seconds keep today's rounding.
- [x] Held follows the finger or the controller button holding the slot, at least `PRESS_TIME` (Q26). Just came off cooldown lasts `FLASH_TIME` (Q27).
- [x] The Button badge names the slot action's controller button from the input map (Q20) and shows only while `InputDevice` says controller (`SkillBarHud.show_device()`; the game scene hands it the device once step 04 has landed).
- [x] `tests/test_skill_slot_button.gd` and `tests/test_skill_bar_hud.gd`: each state, the badge text from the input map, the badge following the device.
- [x] `tools/check.sh` passes; `tools/play_check.sh` prints the same checksums as `master`.
