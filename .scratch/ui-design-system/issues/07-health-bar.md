# 07: The Health bar

**What to build:** The Health bar stays a quad in the pixelated world, on every Character; its shader draws the new look. A white Cut edge in whole world pixels, like the Standee's own; a red fill (`#E5484D`) on a surface-dark track (`#2A2940`). When Health drops, the lost chunk shows in surface (`#F2E6C9`) for 0.4 s, then drops. Under 25% the fill blinks twice a second. The Theme doesn't reach the shader, so its colours are copied from the Theme by hand, each with a comment naming its role. See `../spec.md` (requirement 9 "Health bar").

**Files:** `characters/health_bar/health_bar.gd`; `characters/health_bar/health_bar.gdshader`.

**Tests:** in `test_health_bar.gd`: after a Hit, the lost-chunk fraction holds the old Health for 0.4 s, then matches the new one; under 25% the blink is on, at 25% and over it is off. (The script keeps these as instance shader parameters, so the test reads them there.)

**Blocked by:** 01.

**Status:** ready-for-agent

- [ ] No `#d8473a` or `#1b1512` is left.
- [ ] The new tests pass; every other test passes.
- [ ] `tools/check.sh` passes.
