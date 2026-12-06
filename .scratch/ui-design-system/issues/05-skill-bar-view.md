# 05: The Skill bar view

**What to build:** The Skill bar view gets a `HeaderStrip` across the top: Back (the System button) on the left, "Skill bar" in `StripTitle`, and "Choose a slot to change its Skill" on the right in `StripHint`. Under it the scrim, and the five slots at full brightness above the scrim. Beside the cluster, a small label in a `Panel` shows the Skill name of the focused slot ("Empty" for an empty one), and follows focus as the D-pad moves it. While focus is hidden (touch), the label hides too. The old floating hint goes. See `../spec.md` (requirements 9 "Header strip", 11 "Skill bar view").

**Files:** `ui/pause_menu.gd`; `ui/pause_menu.tscn`; `ui/skill_bar_hud.gd` (only if the label needs the focused slot from it).

**Tests:** in `test_pause_menu.gd`: in the Skill bar view, moving focus from the main slot to a small slot changes the label to that slot's Skill name; the header strip's Back returns to the pause menu.

**Blocked by:** 03, 04.

**Status:** done

- [x] The new tests pass; every other test passes.
- [x] `tools/check.sh` passes.

## Comments

- **The strip** is a full-width `Panel` of type `HeaderStrip`, under the Back button (the corner button, which stays one node for every view). It reaches as far below Back as Back is from the top. `_layout()` puts the title 16 after Back and ends the hint at the margin; the hint's text is right-aligned, so a shorter hint after a longer one still ends there. The drawer now opens 16 under the strip; ticket 06 restyles it.
- **The name tag** lives in the HUD (`ui/skill_bar_hud.tscn`), which knows its slots and where they sit: a `PanelContainer` of the new type `NameTag` (surface, Cut edge, shadow, 16 by 8 inside), left of the whole bar and level with the main slot. `SkillBarHud._process()` looks for the slot that shows its focus (`SkillSlotButton.shows_focus()`, which is `has_focus(true)`) each frame: hidden focus shows on the next key press without a signal. While the drawer is open focus is on a tile, so the tag hides.
- In a debug build the Console's button sits over the strip's top-right corner, above the hint. Release builds have no button.
