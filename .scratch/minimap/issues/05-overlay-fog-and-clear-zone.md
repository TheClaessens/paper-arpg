# 05: Overlay polish: Fog at the exits and a clear zone

**What to build:** On the Map overlay, where the Explored cells end at an exit into cells not yet Explored, the walls and floor fade out smoothly into the game over about 3 m, with no end line, so a solid line is only ever a wall. No wall line is drawn across the Character or its Health bar: the lines stop at a clear zone around both.

See `.scratch/minimap/spec.md`, rule 6 ("Walls" and "Fog of war").

**Blocked by:** 03, 04.

**Status:** ready-for-agent

- [ ] Exits into cells not yet Explored fade over about 3 m with the Fog of war fade from 03, with no end line.
- [ ] Wall lines stop at a clear zone around the Character and its Health bar.
- [ ] Checked in a screenshot of the running game: a wall and an exit's fade never look alike.
- [ ] `tools/check.sh` passes.
