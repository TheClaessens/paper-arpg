# 08: Skill page

**What to build:** The Skill page in the locked look, for one Skill, with everything it does today: Skill level up and down, Forks and Branches, Sockets and the Collection, and the Dungeon lock. The frame was redrawn on 2026-12-09 with that content; the spec's Skill page section follows it, and lists the stand-ins on it that never ship.

See `.scratch/ui-overhaul/spec.md`: "Skill page" (rewritten from the redrawn frame), Q36, Q37, Q46 to Q52.

**Blocked by:** 07.

**Status:** needs-info

- [ ] Q47 to Q52 settled (Support tokens, the chosen mark, Collection tags, the column with no Socket chosen, Skill level and Points, the Dungeon lock), and Q37 and Q46 confirmed.
- [ ] No list of Skills, no Previous and Next (Q36).
- [ ] The Skill panel (colour disc, title, slot chip, Skill level with − and +, Cooldown and Damage), the Sockets and Forks column, the Collection column with its scroll bar, the read-out line and the Points pill, as the frame draws them; no description (Q37).
- [ ] The game's own Branch names and Support titles, never the frame's stand-ins.
- [ ] `ui/theme/clean.tres` deleted; the page uses the project Theme; `docs/agents/godot-conventions.md` no longer names an exception.
- [ ] `tests/test_skill_page.gd` still passes on every rule, updated only for the layout.
- [ ] `tools/check.sh` passes; screenshots in and out of a Dungeon.
