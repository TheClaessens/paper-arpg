# 03: Fog of war on the Minimap

**What to build:** Where Map reach ends, the Minimap has no edge. The floor fades out smoothly over its last 15% of reach, and the walls fade earlier, from 79% to 97% of reach, so the dark floor is the last thing to go and no white line is left at the edge. The fade is smooth, with no visible steps or pixels.

The design system gets the fade as its one gradient: everything else in the UI stays flat with hard edges.

See `.scratch/minimap/spec.md`, rules 5 (Fog of war) and 10.

**Blocked by:** 01.

**Status:** ready-for-agent

- [ ] The floor and walls fade as rule 5 says, set by the drawing script's exports.
- [ ] `.scratch/ui-design-system/spec.md` and the Theme record the Fog of war fade as the one gradient.
- [ ] A wall and the fading edge never look alike, checked in a screenshot of the running game.
- [ ] `tools/check.sh` passes.
