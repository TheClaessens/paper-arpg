# 08: The docs this step reopens

**What to build:** A "Theme" paragraph under "Input and UI" in the conventions: the project Theme is `ui/theme/paper.tres`; a scene picks a type variation and never sets a `theme_override_*`; a script draws with `get_theme_color(..., &"Paper")` and the `Paper` constants, never a colour literal; focus moved after a tap or click uses `grab_focus(true)`, and a piece that draws its own focus checks `has_focus(true)`; the Health bar's shader is the one exception, its colours copied by hand. Then search the living docs for the Kenney UI pieces, `corner_margin`, `edge_margin` and the old colours, and fix what they say. No code changes.

**Files:** `docs/agents/godot-conventions.md`; any living doc the search finds.

**Tests:** none.

**Blocked by:** 03 to 07.

**Status:** ready-for-agent

- [ ] The paragraph reads as above, and the paragraphs around it are not reflowed.
- [ ] The search finds nothing stale outside closed specs.
- [ ] `tools/check.sh` passes.
