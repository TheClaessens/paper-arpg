# 07: Skill bar view and Skill drawer

**What to build:** The Skill bar view as a full-screen Menu screen: the five slots in a row on the tray, the Skill drawer under them always open for the chosen slot, the new rectangular Skill tiles with the "IN SLOT" tile, and the page button that opens a Skill's page.

See `.scratch/ui-overhaul/spec.md`: "Skill bar view and Skill drawer", Q31 to Q35.

**Blocked by:** 03, 06.

**Status:** ready-for-agent (Q31 to Q35 settled on 2026-12-09, as the spec's defaults)

- [x] New `ui/skill_bar_view.tscn` and `.gd`, opened from the pause menu's Skill bar tile.
- [x] Tags "MAIN", "SLOT 2" … "SLOT 5" (Q32). The chosen slot in its Well with the pointer.
- [x] Opens with the main slot chosen; picking keeps the drawer open; Back returns to the pause menu (Q31).
- [x] Skill tiles: Skill colour disc, title, Skill level line (Q33); the Skill in the slot white with "IN SLOT" (Q34).
- [x] The page button follows the focused tile and is hidden on the Empty tile; Y opens it (Q35).
- [x] `SkillBarHud` and `SkillSlotButton` lose their editing mode; their tests follow.
- [x] Tests: choosing slots and tiles by tap and controller, the page button's Skill, Back (`tests/test_skill_bar_view.gd`).
- [x] `GLOSSARY.md`: Skill tile, Skill bar view and Skill drawer reworded.
- [x] `tools/check.sh` passes; screenshots by touch and on a controller (`screenshots/07-*.png`).
