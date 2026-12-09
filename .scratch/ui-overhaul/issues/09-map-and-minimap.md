# 09: Map and Minimap

> **Overruled (2026-12-09):** the developer settled Q12 the other way: the Map overlay draws over play and doesn't pause. The Map screen below was undone on the `ui-map-overlay` branch; see the spec's "Map and Minimap".

**What to build:** Both maps in the locked look: an Indigo hatched floor with the current room lighter, a wobbled white Cut edge and Ink wall line, the white arrow and Red Enemy dots. The Map becomes a Menu screen with Back, title, Seed and legend (Q12); the Minimap keeps its Fog of war fade.

See `.scratch/ui-overhaul/spec.md`: "Map and Minimap", Q11 to Q19.

**Blocked by:** 04, 06 (and one at a time with 07 and 08: all change `ui/pause_menu.gd`).

**Status:** ready-for-agent

Q12 to Q18 settled on 2026-12-09: the developer took every proposed default, refinements to come later.

- [x] Q12 settled. With the default: the Map pauses the game, opens from the Map button, `toggle_map` and the pause menu's Map tile, and Back returns to where it opened from; the Map overlay and the latched button go.
- [x] Floors Indigo and hatched, the current room lighter, on both maps (Q17); the Minimap upright (Q18) and faded at Map reach (Q16).
- [x] Only Enemies within Map reach (Q14); no "?" markers (Q13); the legend "You" and "Enemy" (Q15).
- [x] `tests/test_map_hud.gd` updated for the screen and its ways in and out.
- [x] `.scratch/minimap/spec.md`'s open L3 question closed.
- [x] `GLOSSARY.md`: Map overlay reworded or replaced, per Q12.
- [x] `tools/check.sh` passes; screenshots of the Map and the Minimap.
