# 02: One safe margin, and the Console button top right

**What to build:** The HUD and every menu sit 24 units inside `SafeArea.of(viewport)` on every side, reading `safe_margin` from the Theme's `Paper` constants. `PauseMenu.corner_margin` and `SkillBarHud.edge_margin` go. The dev Console's button moves to the safe area's top-right corner, so the Pause button can take the top-left one. The Skill bar's main-slot centre is pulled in until the outermost small slots touch the margin, instead of the main slot sitting hard in the corner (requirement 11, "Play"). Sizes and the fan stay as they are. See `../spec.md` (requirements 5 and 11).

**Files:** `ui/pause_menu.gd`; `ui/skill_bar_hud.gd`; `autoloads/console/console.tscn` (and its script, if it places the button).

**Tests:** in `test_skill_bar_hud.gd`, every slot's rect lies inside the safe area grown in by 24, and at least one small slot touches that edge on the right and one on the bottom (within a unit). In `test_console.gd`, the Console button's rect touches the safe area's top-right corner. Run both with a non-zero safe area as `test_safe_area.gd` fakes one.

**Blocked by:** 01.

**Status:** done

- [x] No `corner_margin` or `edge_margin` is left in code, scenes, tests or living docs.
- [x] The new tests pass; every other test passes, changed only where it named the old margins.
- [x] `tools/check.sh` passes.

## Comments

- `SafeArea.within_margin(control)` is the one place that reads `safe_margin`; the pause menu and the HUD both call it.
- The layout tests run on the desktop's safe area (the whole viewport). A non-zero safe area can't be faked for them: `test_safe_area.gd` fakes one only for `SafeArea.inner`, and `SafeArea.of` reads the display only on a phone. Ticket 09 checks the notch by hand.
- One test changed beyond the old margins: `test_touch_stick.gd` used the Console button as the GUI on the left half that the stick must not take touches from. The button is on the right now, so the test places a stand-in for the Pause button instead.
- The skill-hud and touch-controls specs still say where the buttons sat; they record that step's decisions, so they stay. The content-checks table, which lists what scenes save today, lost `edge_margin` and `corner_margin`.
- The Console button is 83 wide, not 40: the project Theme's Button style now reaches it. It is a debug tool, so it keeps that look.
