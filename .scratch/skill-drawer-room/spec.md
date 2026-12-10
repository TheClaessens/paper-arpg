# Skill drawer room: the drawer scrolls

Status: spec written 2026-12-10, waiting for the developer to settle the open rules. No code yet.

Finding 3 of the Skill systems review on 2026-12-10. Designed in three stages, and the developer picked at each:

- **Sketches** on the Paraframe board "Paper ARPG UI, bold arcade pencil". `frame:okn8al4r8k` is today's drawer. The three answers were: the drawer scrolls (`frame:8xdzafe47g`), smaller tiles six by three (`frame:5mk8gu9h2d`), and pages of ten (`frame:isp8z9dpaa`). The developer chose scrolling.
- **Design canvas:** `frame:g0yjyhrvii`, scrolling at iPhone width, opened on Slot 2 at the tile already in that slot.
- **Clickable prototype:** https://claude.ai/artifact/3Vsy4vXjhnFAnU2s3uxMPv, with 16 Skills and a switch for each choice below. The developer took the first setting of every switch.

## Why

The Skill drawer holds ten Skill tiles: Empty plus nine Skills, in two rows of five that fill its plate exactly. With a tenth Skill the grid's bottom edge moves from 578 to 696, so the eleventh tile hangs below the plate and off the screen. More Skills are planned.

The two answers the developer turned down: smaller tiles shrink to about 43 pt on an iPhone and run out of room again at 17 Skills. Pages need page buttons too small for a thumb, LB and RB, and a crowded head line.

## The rules

This replaces the "Skill drawer: every Skill in view" rule of `.scratch/skill-drawer/spec.md`. Everything else in that spec stands: tile size, page button, Controller hints, positions, height budget.

1. **Two rows in view.** The drawer keeps its plate (276–566), its five columns and its 196 × 110 tiles, 16 apart across and 8 apart down. Two rows show at a time, and the tiles below scroll into view. A row is never shown cut in half once the drawer has settled.
2. **Focus is followed a whole row at a time.** When focus moves to a tile in a row out of view, the drawer scrolls by whole rows until that row is in view: down so it becomes the lower row, up so it becomes the upper row.
3. **The drawer opens at the tile already in the slot.** Choosing a slot (and opening the view, which chooses the main slot) puts focus on the tile of what is in the slot, as today (Q31). The drawer scrolls so that tile's row is in view, as low in the list as the last two rows allow. An empty slot opens at the Empty tile, at the top.
4. **Up moves to the row above.** From any row but the drawer's first, Up moves focus to the row above, and the drawer scrolls if that row is out of view. Only from the first row does Up go to the slots. The drawer keeps its scroll while focus is up in the slots.
5. **A drag scrolls the drawer and settles on a whole row.** On touch, dragging the drawer up or down moves the tiles with the finger, within the first and last rows. When the finger lifts, the drawer settles on the nearest whole row. A drag doesn't pick the tile it started on, and doesn't move focus.
6. **The scroll track.** A slim track at the drawer's right edge, inside its plate, shows which two rows are in view out of how many. It shows only when the drawer holds more than two rows. It is a mark, not a control: it can't be dragged or tapped.
7. **Five columns at every width.** On an iPhone in landscape the game is 1409 units wide against 1152 at 16:9. The slots and the drawer keep their 1104-unit width, centred, and the extra width stays empty beside them, so each column stays under its slot.

## Glossary

The **Skill drawer** entry changes from "in rows of five and all in view" to "in rows of five with two rows in view, scrolling a row at a time to follow focus". The entry's page button moves "at the right of its head line" to "at the top right of the screen", where `.scratch/skill-drawer/spec.md` already put it. The class comment of `ui/skill_bar_view.gd` still says both old things and changes with the code.

## Open rules, with the recommended answer

The prototype doesn't settle these. Each needs the developer's answer before code.

1. **Down from the slots lands on the top row in view, in the slot's column.** The prototype does this: a slot's column is its place in the tray, so the main slot goes to column 1. The alternative is landing on the tile already in the chosen slot, which can be off-screen and makes the drawer jump.
2. **Down from a tile with no tile below goes to the last tile.** This happens on the last row when that row has fewer than five tiles. The alternative is that Down does nothing there.
3. **The first press after a touch scrolls back to focus.** Focus stays hidden after a tap, and a drag can scroll the focused tile out of view. The prototype's first press only shows focus, wherever it is. The recommendation is that it also scrolls the focused tile's row into view, so focus is never shown off-screen.
4. **The scroll animates for about 0.16 seconds,** as in the prototype, and doesn't animate when the device asks for reduced motion. The alternative is an instant jump.
5. **A drag starts after the finger moves 8 units.** Below that, a touch is a tap and picks the tile. The prototype uses 8; the number is to be tried on the phone.
6. **The mouse wheel scrolls one row per notch.** For keyboard-and-mouse play.
7. **Coming back from the Skill page scrolls to the Skill whose page was open.** `come_back()` already puts focus on that tile (rule 2 then scrolls to it). Listed so the test covers it.
8. **Nine Skills or fewer: no scrolling and no track.** Today's drawer, unchanged.

## Open questions

1. **How many Skills should the drawer plan for?** Suggested: 20, which is 21 tiles in five rows. Scrolling works for any number, so nothing about the rules depends on it. What depends on it is how small the track's thumb gets (2 of 5 rows at 20 Skills, 2 of 9 at 40), and whether a list that long wants a different way in, such as grouping or sorting, which is out of scope here.

## Out of scope, with what brings each back

- **Shrinking the row of slots** to show a third row in the drawer. Brought back if two rows feel too few in play.
- **The tile order.** It stays Empty, then the Skills in the player's order. Brought back with the answer to open question 1.
- **The cleaner UI look.** A separate task.
