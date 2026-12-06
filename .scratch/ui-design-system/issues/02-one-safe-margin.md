# 02: One safe margin, and the Console button top right

**What to build:** The HUD and every menu sit 24 units inside `SafeArea.of(viewport)` on every side, reading `safe_margin` from the Theme's `Paper` constants. `PauseMenu.corner_margin` and `SkillBarHud.edge_margin` go. The dev Console's button moves to the safe area's top-right corner, so the Pause button can take the top-left one. The Skill bar's main-slot centre is pulled in until the outermost small slots touch the margin, instead of the main slot sitting hard in the corner (requirement 11, "Play"). Sizes and the fan stay as they are. See `../spec.md` (requirements 5 and 11).

**Files:** `ui/pause_menu.gd`; `ui/skill_bar_hud.gd`; `autoloads/console/console.tscn` (and its script, if it places the button).

**Tests:** in `test_skill_bar_hud.gd`, every slot's rect lies inside the safe area grown in by 24, and at least one small slot touches that edge on the right and one on the bottom (within a unit). In `test_console.gd`, the Console button's rect touches the safe area's top-right corner. Run both with a non-zero safe area as `test_safe_area.gd` fakes one.

**Blocked by:** 01.

**Status:** ready-for-agent

- [ ] No `corner_margin` or `edge_margin` is left in code, scenes, tests or living docs.
- [ ] The new tests pass; every other test passes, changed only where it named the old margins.
- [ ] `tools/check.sh` passes.
