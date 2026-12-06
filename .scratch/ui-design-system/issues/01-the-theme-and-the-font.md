# 01: The Theme and the font

**What to build:** Fredoka in `assets/fonts/fredoka/` with its licence, and `ui/theme/paper.tres` with the sheet's values, set as `gui/theme/custom`. It holds the colour roles, the four font sizes, the spacing steps, the safe margin, the touch target, and the StyleBoxes and type variations the later tickets pick: `Button` (the Menu item), `SystemButton`, `Panel`, `HeaderStrip`, `TitleLabel`, `CaptionLabel`, `StripTitle`, `StripHint`. Colours a script draws with are under the `Paper` theme type, read with `get_theme_color(&"amber", &"Paper")`. See `../spec.md` (requirements 1 to 5 and 7).

**Files:** `assets/fonts/fredoka/`; `ui/theme/paper.tres`; `project.godot`.

**Tests:** none: tickets 03 to 06 test what the scenes take from it.

**Status:** done (commit 891140e)

- [x] The Theme loads, and a Button, a SystemButton, a Panel and the focus outline render with hard shadows and Fredoka.
- [x] `tools/check.sh` passes.
