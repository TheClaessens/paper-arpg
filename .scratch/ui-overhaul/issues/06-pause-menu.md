# 06: Pause menu

**What to build:** The Pause menu as a full-screen Menu screen: "PAUSED", the Seed, the Character card (Level badge, Character level, Experience, Points), and the Resume, Skill bar and Map tiles, with Controller hints.

See `.scratch/ui-overhaul/spec.md`: "Pause menu", Q6 to Q11, Q46.

**Blocked by:** 01, 04.

**Status:** ready-for-agent (Q8 to Q11 and Q46 settled on 2026-12-09, each as its proposed default)

- [x] An opaque Ground and a Well band behind the title (Q11).
- [x] The Character card replaces the one-line Character level text; its numbers are read each time the menu opens, as today.
- [x] Resume, Skill bar and Map tiles; no Skill page tile (Q8). The Map tile faded and skipped by focus outside a Dungeon (Q9); in a Dungeon it opens today's Map overlay until step 09.
- [x] Focus starts on Resume (Q10); A opens, B, Start and Esc resume.
- [x] `tests/test_pause_menu.gd` updated for the tiles, focus and the card.
- [x] `tools/check.sh` passes; screenshots of the menu by touch and on a controller.
