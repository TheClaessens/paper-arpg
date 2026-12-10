# Where everything on the Skill page's line stands moves out of the Skill page

Status: ready-for-agent

Candidate 2 of the architecture review on 2026-12-10. This is a move: nothing a player sees changes, to the pixel.

## Today

`ui/skill_page.gd` (904 lines) works out where everything on a Skill's line stands in the same functions that create its buttons and connect their presses: `_build_line()`, `_build_fork()`, `_marks()`, `_height()`, `_rows()`, `_sources()`, `_sooner_in_lane()`, `_lane()`, `_offering()`, `_splits()`, `_next()`, `_leads_on()`, `_taken()`, `_offered_at()`, with `_curve()` and `_stroke_points()`. That arithmetic reads only the Skill and the room on the page, but it can only be run, and tested, by building the pause menu with a player and a HUD: `tests/test_skill_page.gd` reads the page's private `_strokes`, `_ticks`, `_ends` and `_stroke_points()` in ten places.

## What changes

1. **A new script, `ui/skill_page_line.gd` (`class_name SkillPageLine`)**: where everything on the Skill page's line stands. It is given a Skill and the room (the content's size, and how far down the line may reach: today `_content.size.y + _readout.offset_top - TREE_CLEAR`), and hands back plain values. It creates no node, reads no node and no theme, and is not a node itself.
2. **What it hands back**, each a small typed value in place of today's untyped arrays and the `Vector3` that carries a tick:
   - the stretches of the line, in today's order: each with its points and whether it is lit, open or closed (the `Stroke` enum moves with it);
   - the ticks, in today's order: each with its spot, its Skill level and whether that level is reached;
   - where each path ends;
   - each Socket's spot;
   - each Branch's Fork, spot, look (taken, untaken, closed), the Skill level its Fork opens at, and the Branch its Fork follows when it is not offered;
   - the cost pills, none or several (every path shows one while no Branch is chosen): for each, the tick it stands by, how far right it may reach, and whether it goes under the tick's number;
   - the points along every stretch (`_stroke_points()` today), which the Branch caption's placing reads.
3. **The 14 functions above move into it, with `_curve()` and `_stroke_points()`**, and with the constants only they use. A constant both scripts need has one home, in `SkillPageLine`, and the page names it from there. Nothing is added to `Skill`.
4. **The page keeps everything that is a node, a press or a drawing**: it asks `SkillPageLine` once per refresh, creates the Socket and Branch buttons, the tick numbers and the cost pill at the spots it is given (in today's order under `%Tree`, so focus order and node names stay), connects them, places the Branch caption, and draws the stretches, ticks and ends in `_draw_lines()`.
5. **The arithmetic itself does not change**: same numbers, same order, same floating-point steps. No rule is tidied, renamed in meaning or fixed in this step. Anything that looks wrong is reported, not changed.

## Settled with the developer (2026-12-10)

1. One move: the lane facts stay with the line, nothing goes to `Skill`.
2. The split in 2 and 4 above.
3. The name `SkillPageLine`, with no new glossary entry: the Skill page's entry already says "line", and lists "Skill tree" under Avoid.
4. The bar is pixels: the Skill page for each of the player's nine Skills, at Skill level 1 and at its highest Skill level with a Branch chosen in every Fork on one path, screenshot on `master` and on the branch and compared pixel for pixel by a script.
5. The ten places where `tests/test_skill_page.gd` reads `_strokes`, `_ticks`, `_ends` and `_stroke_points()` move to a new `tests/test_skill_page_line.gd` that asks `SkillPageLine` directly, with no menu. The other page tests stay. No new layout rule is tested in this step.

## Tests

- New `tests/test_skill_page_line.gd`: what those ten places check today, asked of `SkillPageLine` with the player's real Skills (or a stand-in Skill where the test builds its own), and a room of the game's size.
- `tests/test_skill_page.gd` loses only those reads; a test that checked both the line and a node keeps its node half.
- `tools/check.sh` is green.
- The pixel comparison of 4 above finds no differing pixel. The screenshot script is throwaway, kept out of the repository.

## Out of scope

- Any change to how the line looks or is laid out. New layout tests. The Socket picker and the Branch caption's placing, which read nodes. Tree facts on `Skill`.
