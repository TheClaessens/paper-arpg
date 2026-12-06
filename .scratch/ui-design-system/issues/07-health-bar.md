# 07: The Health bar

**What to build:** The Health bar stays a quad in the pixelated world, on every Character; its shader draws the new look. A white Cut edge in whole world pixels, like the Standee's own; a red fill (`#E5484D`) on a surface-dark track (`#2A2940`). When Health drops, the lost chunk shows in surface (`#F2E6C9`) for 0.4 s, then drops. Under 25% the fill blinks twice a second. The Theme doesn't reach the shader, so its colours are copied from the Theme by hand, each with a comment naming its role. See `../spec.md` (requirement 9 "Health bar").

**Files:** `characters/health_bar/health_bar.gd`; `characters/health_bar/health_bar.gdshader`.

**Tests:** in `test_health_bar.gd`: after a Hit, the lost-chunk fraction holds the old Health for 0.4 s, then matches the new one; under 25% the blink is on, at 25% and over it is off. (The script keeps these as instance shader parameters, so the test reads them there.)

**Blocked by:** 01.

**Status:** done

- [x] No `#d8473a` or `#1b1512` is left.
- [x] The new tests pass; every other test passes.
- [x] `tools/check.sh` passes.

## Comments

- **The Cut edge is one rendered pixel, from `fwidth(UV)`.** The world renders at a row count that depends on the screen (`PixelatedView` shrinks by a whole factor: 216 rows in a 648-tall window, about 241 on the iPhone), so a quad sized in whole world pixels on one screen isn't on another. Measured with the derivative, the edge is one pixel wherever the bar stands.
- **The quad is taller:** 100×15 viewport units (0.926×0.139 in the world) instead of 100×9. At 9 the inside of the Cut edge was a single pixel row; at 15 it is three.
- **The lost chunk** (`HealthBar.lost`) keeps the Health from before the first drop, and shows until 0.4 s after the last one, so a quick second hit doesn't cut it short. Healing shows none. It counts in `_process`, so a hitstop stretches it.
- **The blink** is the shader's: `low` is set under a quarter of the maximum, and the fill shows the track for every other quarter second.
- The old colours are left only in the factions-health spec and its ticket 04, which record that step.
