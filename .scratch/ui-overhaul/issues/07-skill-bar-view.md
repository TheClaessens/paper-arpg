# 07: Skill bar view and Skill drawer

**What to build:** The Skill bar view as a full-screen Menu screen: the five slots in a row on the tray, the Skill drawer under them always open for the chosen slot, the new rectangular Skill tiles with the "IN SLOT" tile, and the page button that opens a Skill's page.

See `.scratch/ui-overhaul/spec.md`: "Skill bar view and Skill drawer", Q31 to Q35.

**Blocked by:** 03, 06.

**Status:** needs-info

- [ ] New `ui/skill_bar_view.tscn` and `.gd`, opened from the pause menu's Skill bar tile.
- [ ] Tags "MAIN", "SLOT 2" … "SLOT 5" (Q32). The chosen slot in its Well with the pointer.
- [ ] Opens with the main slot chosen; picking keeps the drawer open; Back returns to the pause menu (Q31).
- [ ] Skill tiles: Skill colour disc, title, Skill level line (Q33); the Skill in the slot white with "IN SLOT" (Q34).
- [ ] The page button follows the focused tile and is hidden on the Empty tile; Y opens it (Q35).
- [ ] `SkillBarHud` and `SkillSlotButton` lose their editing mode; their tests follow.
- [ ] Tests: choosing slots and tiles by tap and controller, the page button's Skill, Back.
- [ ] `GLOSSARY.md`: Skill tile, Skill bar view and Skill drawer reworded.
- [ ] `tools/check.sh` passes; screenshots by touch and on a controller.
