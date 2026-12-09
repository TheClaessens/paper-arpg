# 08: Skill page

**What to build:** The Skill page in the locked look, for one Skill, with everything it does today: Skill level up and down, Forks and Branches, Sockets and the Collection, and the Dungeon lock. The frame was redrawn on 2026-12-09 with that content; the spec's Skill page section follows it, and lists the stand-ins on it that never ship.

See `.scratch/ui-overhaul/spec.md`: "Skill page" (rewritten from the redrawn frame), Q36, Q37, Q46 to Q52.

**Blocked by:** 07.

**Status:** ready-for-agent (Q36, Q37 and Q47 to Q52 settled on 2026-12-09, as the spec's defaults)

- [x] Q47 to Q52 settled (Support tokens, the chosen mark, Collection tags, the column with no Socket chosen, Skill level and Points, the Dungeon lock), and Q37 and Q46 confirmed: the developer took every proposed default, refinements to come later.
- [x] No list of Skills, no Previous and Next (Q36).
- [x] The Skill panel (colour disc, title, slot chip, Skill level with − and +, Cooldown and Damage), the Sockets and Forks column, the Collection column with its scroll bar, the read-out line and the Points pill, as the frame draws them; no description (Q37).
- [x] The game's own Branch names and Support titles, never the frame's stand-ins.
- [x] `ui/theme/clean.tres` deleted; the page uses the project Theme; `docs/agents/godot-conventions.md` no longer names an exception.
- [x] `tests/test_skill_page.gd` still passes on every rule, updated for the layout, with tests for Q47 to Q52.
- [x] `tools/check.sh` passes; screenshots in and out of a Dungeon (`screenshots/08-*.png`).
- Built apart from the frame: Socket tiles are 124 tall and a Collection tile's title sits beside its token, so the longest Support title reads in full; a Branch title shows on two lines at most, the read-out line saying it in full. − and + are words, the Kenney pack having no minus or plus icon (Q46). The pause menu's header strip, scrim and corner Back go with the old page.
