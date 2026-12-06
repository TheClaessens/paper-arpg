# 03: The pause menu, the System button and the focus rule

**What to build:**

- **System button.** The round brown corner button becomes a Button of type `SystemButton` top left inside the safe margin: Pause shows the pause icon, Back the arrow icon and the word "Back". At least 72 across.
- **Pause menu.** A `Panel` titled "Paused" in `TitleLabel` type, with "Skill bar" then "Resume" as Menu items (plain `Button`), each the panel's full width and at least 72 tall. The Kenney nine-patch panel and the hanging banner go.
- **Scrim.** The dim behind every view is Ink at 72%, the Theme's `scrim` colour. `HUD_BEHIND_MENU` and the Dim's own colour go.
- **No overrides.** Every `theme_override_*` in `ui/pause_menu.tscn` goes; each node picks a type variation instead, the Skill bar view's and drawer's nodes included (their layout changes in 05 and 06). The Hint's colour goes with them.
- **Focus.** `gui/common/show_focus_state_on_pointer_event` stays at its default. Where the menu moves focus after a tap or click (opening, changing view), it calls `grab_focus(true)`, so the first item has focus but hides it until a D-pad or key press. Opened from a controller or key, focus shows as today.
- **Icons.** The pause and back icons stay white on the neutral fill, as the sheet draws them; icons on a surface are modulated to ink (requirement 10).

Focus still starts on "Skill bar"; Back still sits on the pause menu (Out of scope). See `../spec.md` (requirements 5 to 8, 9 "System button", "Menu item", "Panel", 10, 11 "Pause menu").

**Files:** `ui/pause_menu.gd`; `ui/pause_menu.tscn`.

**Tests:** a new `test_ui_theme.gd`: no `.tscn` under `ui/` has a `theme_override_` line. In `test_pause_menu.gd`: the menu opened by a click gives "Skill bar" focus that is hidden (`has_focus(true)` is false while `has_focus()` is true); opened by the pause action, it isn't hidden; the Pause and Back buttons are at least 72 across.

**Blocked by:** 02.

**Status:** ready-for-agent

- [ ] No `HUD_BEHIND_MENU`, `panel_brown_dark`, `banner_hanging` or `round_brown_dark` is left in `ui/pause_menu.*`.
- [ ] The new tests pass; every other test passes.
- [ ] `tools/check.sh` passes.
