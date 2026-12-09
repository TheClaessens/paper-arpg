# 08: Skill page

**What to build:** The Skill page in the locked look, for one Skill, with everything it does today: Skill level up and down, Forks and Branches, Sockets and the Collection, and the Dungeon lock. The Paraframe frame left that content out, so this step starts from a redrawn frame.

See `.scratch/ui-overhaul/spec.md`: "Skill page", Q36, Q37.

**Blocked by:** 07.

**Status:** needs-info

- [ ] The developer has had the Skill page frame redrawn with the real content and has settled its layout (Q36); this issue then gets its own rules in the spec.
- [ ] No list of Skills, no Previous and Next (Q36).
- [ ] The Skill card's head, Cooldown and Damage boxes, Level up with its point badge and the Points pill, as the frame draws them; no description (Q37).
- [ ] `ui/theme/clean.tres` deleted; the page uses the project Theme; `docs/agents/godot-conventions.md` no longer names an exception.
- [ ] `tests/test_skill_page.gd` still passes on every rule, updated only for the layout.
- [ ] `tools/check.sh` passes; screenshots in and out of a Dungeon.
