# 10: Drops

**What to build:** The Drop's look in the world: a small square token with an Ink line and white Cut edge, tilted, on a hatched shadow, with its Support's title on a Well pill above.

See `.scratch/ui-overhaul/spec.md`: "In the world: Health bars over Enemies, and Drops", Q25, Q44, Q47 (the redrawn fight frame draws white tokens, each title above its own Drop).

**Blocked by:** 01.

**Status:** ready-for-human (Q25 and Q44 settled on 2026-12-09, each as its proposed default; built, waiting on the developer's look in play)

- [x] The token's colour settled: white (Q25, settled 2026-12-09), each title above its own Drop (Q44, settled 2026-12-09). Q47 still decides the Skill page's tokens, not the ground's.
- [x] `props/drop.tscn` and `drop.gd` draw the token, shadow and title pill; the placeholder note in the scene goes.
- [x] `tools/check.sh` passes; a screenshot of two Drops (`.scratch/ui-overhaul/screenshots/two_drops_close.png`).
