# 08: The docs this step reopens

**What to build:** A "Theme" paragraph under "Input and UI" in the conventions: the project Theme is `ui/theme/paper.tres`; a scene picks a type variation and never sets a `theme_override_*`; a script draws with `get_theme_color(..., &"Paper")` and the `Paper` constants, never a colour literal; focus moved after a tap or click uses `grab_focus(true)`, and a piece that draws its own focus checks `has_focus(true)`; the Health bar's shader is the one exception, its colours copied by hand. Then search the living docs for the Kenney UI pieces, `corner_margin`, `edge_margin` and the old colours, and fix what they say. No code changes.

**Files:** `docs/agents/godot-conventions.md`; any living doc the search finds.

**Tests:** none.

**Blocked by:** 03 to 07.

**Status:** done

- [x] The paragraph reads as above, and the paragraphs around it are not reflowed.
- [x] The search finds nothing stale outside closed specs.
- [x] `tools/check.sh` passes.

## Comments

- **The Theme bullet** sits under "Input and UI", after the HUD-size bullet. It also names the `Paper` `focus` style, which a piece drawing its own focus outlines with.
- **Two sentences no longer matched the code.** The HUD-size bullet said to keep HUD elements inside `SafeArea.of(viewport)`; it now says `SafeArea.within_margin(control)`, the safe area less `safe_margin`. "Assets" said art comes from Kenney packs; it now also names Fredoka in `assets/fonts/fredoka/`.
- **The search.** No living doc (the conventions, the ADRs, the glossary, the README) names the UI Pack Adventure, `corner_margin`, `edge_margin` or the old Health bar colours, and no code loads the UI Pack Adventure any more. They remain in the skill-hud and factions-health specs and their tickets, which record those steps, so they stay. No `theme_override_*` is left in the game's scenes or scripts.
