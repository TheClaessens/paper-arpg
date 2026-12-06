# 05: The Skill bar view

**What to build:** The Skill bar view gets a `HeaderStrip` across the top: Back (the System button) on the left, "Skill bar" in `StripTitle`, and "Choose a slot to change its Skill" on the right in `StripHint`. Under it the scrim, and the five slots at full brightness above the scrim. Beside the cluster, a small label in a `Panel` shows the Skill name of the focused slot ("Empty" for an empty one), and follows focus as the D-pad moves it. While focus is hidden (touch), the label hides too. The old floating hint goes. See `../spec.md` (requirements 9 "Header strip", 11 "Skill bar view").

**Files:** `ui/pause_menu.gd`; `ui/pause_menu.tscn`; `ui/skill_bar_hud.gd` (only if the label needs the focused slot from it).

**Tests:** in `test_pause_menu.gd`: in the Skill bar view, moving focus from the main slot to a small slot changes the label to that slot's Skill name; the header strip's Back returns to the pause menu.

**Blocked by:** 03, 04.

**Status:** ready-for-agent

- [ ] The new tests pass; every other test passes.
- [ ] `tools/check.sh` passes.
