# 10: Drops

**What to build:** The Drop's look in the world: a small square token with an Ink line and white Cut edge, tilted, on a hatched shadow, with its Support's title on a Well pill above.

See `.scratch/ui-overhaul/spec.md`: "In the world: Health bars over Enemies, and Drops", Q25, Q44, Q47 (the redrawn fight frame draws white tokens, each title above its own Drop).

**Blocked by:** 01.

**Status:** needs-info

- [ ] The token's colour settled (Q25 and Q47: white by default, as the frames now draw it).
- [ ] `props/drop.tscn` and `drop.gd` draw the token, shadow and title pill; the placeholder note in the scene goes.
- [ ] `tools/check.sh` passes; a screenshot of two Drops.
