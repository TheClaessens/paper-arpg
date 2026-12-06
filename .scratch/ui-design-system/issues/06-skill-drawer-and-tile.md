# 06: The Skill drawer and the Skill tile

**What to build:**

- **Skill drawer.** The Skill bar view's header strip stays, its hint now "Pick a Skill for this slot". The drawer is a `Panel` on the left under the strip, titled with the slot it changes: "Main slot", or "Slot 2" to "Slot 5" in fan order from the lowest small slot up, as the Console's `bar` command numbers them. It holds the Empty tile, then every Skill the player has. The drawer's banner and the floating hint go. It still opens on the left (Out of scope).
- **Skill tile.** `ui/skill_tile.tscn` drops the `hexagon_brown_dark` texture and draws its hexagon in `_draw()`, as `CooldownSweep` draws its pie: surface face, Cut edge, shadow 4 below, the icon in ink above the Skill's name in caption type, and the focus outline while `has_focus(true)`. A tile for the Skill already in the slot gets the check badge top right, not a tint: `CURRENT_TINT` goes. The Empty tile is surface dark with a clear icon and the word "Empty". Each tile is at least 72 across.

See `../spec.md` (requirements 6 to 9 "Skill tile", 11 "Skill drawer") and the GLOSSARY's Skill tile.

**Files:** `ui/pause_menu.gd`; `ui/pause_menu.tscn`; `ui/skill_tile.gd`; `ui/skill_tile.tscn`.

**Tests:** in `test_pause_menu.gd`: choosing the main slot titles the drawer "Main slot", and choosing the lowest small slot titles it "Slot 2"; the drawer's first tile is the Empty tile; the tile of the slot's current Skill shows the check badge and no other tile does.

**Blocked by:** 05.

**Status:** ready-for-agent

- [ ] No `CURRENT_TINT` or `hexagon_brown_dark` is left in `ui/`.
- [ ] The new tests pass; every other test passes.
- [ ] `tools/check.sh` passes.
