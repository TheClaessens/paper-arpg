# 05: Health bars over Enemies

**What to build:** Health bars over Enemies become small, upright and Red with an Ink line and no white Cut edge, so they never look like the player's Health in the HUD. The player's Character no longer shows one.

See `.scratch/ui-overhaul/spec.md`: "In the world: Health bars over Enemies, and Drops", Q1, Q38.

**Blocked by:** 01 (only for the colour values; the shader copies them by hand).

**Status:** ready-for-agent (Q1 and Q38 settled on 2026-12-09, each as its proposed default)

- [x] `characters/health_bar/health_bar.gdshader` draws the new look, about 44 × 8 on screen, its colours commented with their Theme names.
- [x] The lost chunk white and the blink under 25% kept (Q38).
- [x] `characters/player/player.tscn` has no `HealthBar` (Q1); nothing in the player's code still reaches for it.
- [x] `GLOSSARY.md`: Health bar reworded (over an Enemy's Standee).
- [x] `tools/check.sh` passes; a screenshot of a fight.
