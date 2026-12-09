# 09: Map and Minimap

**What to build:** Both maps in the locked look: an Indigo hatched floor with the current room lighter, a wobbled white Cut edge and Ink wall line, the white arrow and Red Enemy dots. The Map becomes a Menu screen with Back, title, Seed and legend if Q12 holds; the Minimap keeps its Fog of war fade.

See `.scratch/ui-overhaul/spec.md`: "Map and Minimap", Q11 to Q19.

**Blocked by:** 04, 06 (and one at a time with 07 and 08: all change `ui/pause_menu.gd`).

**Status:** needs-info

- [ ] Q12 settled. With the default: the Map pauses the game, opens from the Map button, `toggle_map` and the pause menu's Map tile, and Back returns to where it opened from; the Map overlay and the latched button go.
- [ ] Floors Indigo and hatched, the current room lighter, on both maps (Q17); the Minimap upright (Q18) and faded at Map reach (Q16).
- [ ] Only Enemies within Map reach (Q14); no "?" markers (Q13); the legend "You" and "Enemy" (Q15).
- [ ] `tests/test_map_hud.gd` updated for the screen and its ways in and out.
- [ ] `.scratch/minimap/spec.md`'s open L3 question closed.
- [ ] `GLOSSARY.md`: Map overlay reworded or replaced, per Q12.
- [ ] `tools/check.sh` passes; screenshots of the Map and the Minimap.
