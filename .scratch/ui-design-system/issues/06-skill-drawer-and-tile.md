# 06: The Skill drawer and the Skill tile

**What to build:**

- **Skill drawer.** The Skill bar view's header strip stays, its hint now "Pick a Skill for this slot". The drawer is a `Panel` on the left under the strip, titled with the slot it changes: "Main slot", or "Slot 2" to "Slot 5" in fan order from the lowest small slot up, as the Console's `bar` command numbers them. It holds the Empty tile, then every Skill the player has. The drawer's banner and the floating hint go. It still opens on the left (Out of scope).
- **Skill tile.** `ui/skill_tile.tscn` drops the `hexagon_brown_dark` texture and draws its hexagon in `_draw()`, as `CooldownSweep` draws its pie: surface face, Cut edge, shadow 4 below, the icon in ink above the Skill's name in caption type, and the focus outline while `has_focus(true)`. A tile for the Skill already in the slot gets the check badge top right, not a tint: `CURRENT_TINT` goes. The Empty tile is surface dark with a clear icon and the word "Empty". Each tile is at least 72 across.

See `../spec.md` (requirements 6 to 9 "Skill tile", 11 "Skill drawer") and the GLOSSARY's Skill tile.

**Files:** `ui/pause_menu.gd`; `ui/pause_menu.tscn`; `ui/skill_tile.gd`; `ui/skill_tile.tscn`.

**Tests:** in `test_pause_menu.gd`: choosing the main slot titles the drawer "Main slot", and choosing the lowest small slot titles it "Slot 2"; the drawer's first tile is the Empty tile; the tile of the slot's current Skill shows the check badge and no other tile does.

**Blocked by:** 05.

**Status:** done

- [x] No `CURRENT_TINT` or `hexagon_brown_dark` is left in `ui/`.
- [x] The new tests pass; every other test passes.
- [x] `tools/check.sh` passes.

## Comments

- **The tile** is a flat Button that draws itself in `_draw()`: a pointy-topped hexagon as tall as the tile less its shadow, the white Cut edge, the face (surface, or surface dark for the Empty tile), the check badge on the top-right corner (an ink disc with a Cut edge and the Mobile Controls checkmark), and the focus outline while `has_focus(true)`. Godot redraws a control when its hidden focus is revealed, so the tile needs no signal for it. The icon and the name are still nodes (a TextureRect and a Label, under `Face`), so the name takes the Theme's caption type and trims a long name with an ellipsis. A press drops the face 4 onto its shadow, like every other piece.
- **Size.** 96 by 112, so the hexagon is about 94 across; the old tile was 66 by 88.
- **Theme additions.** `SkillTile` (a Button whose own focus style is empty, as the tile draws its own), `CaptionOnDark` (caption size in surface, for the Empty tile's word) and `Paper/styles/focus`, the focus style filed with the other tokens: asked for `Button`'s, a tile gets its own variation's empty one, so the tile reads the outline's widths and colours from `Paper`.
- **The Empty tile's icon** is the Mobile Controls cross, in surface.
- **Not caught by a test:** `_draw()` doesn't run headless, so the first version's missing focus style showed only in a screenshot. Checked by hand there, with a focused tile.
