# Hurtbox in sight

Status: ready-for-agent

Candidate 4 of the architecture review on 2026-12-10. "Which hostile Hurtboxes are In sight of this point" is written out three times: in `Burst.land()` (`skills/burst/burst.gd`), in `Projectile._next_after()` (`skills/projectile/projectile.gd`) and in `Ally.pick_target()` (`characters/ally/ally.gd`). It moves to `Hurtbox`, beside `around()`. **Behaviour doesn't change.**

## Why nothing changes

The three copies already agree:

- **Height.** `Burst.SIGHT_HEIGHT`, `Ally.EYE_HEIGHT` and the literal in `Hurtbox.around()` are all 0.5. A ball flies at `Projectile.FLIGHT_HEIGHT`, also 0.5, and looks from where it is.
- **Ray.** Level: from the point at that height to the Hurtbox's spot at that height.
- **What blocks.** `LandingSpot.WORLD`.

## What moves where

1. **`Hurtbox` gets one named body height**, 0.5, used by `around()` and by the sight ray.
2. **`Hurtbox` gets one static beside `around()`**: every Hurtbox on the layers in a mask, with any part within reach of a point on the ground, and In sight of it. It is `around()` plus one ray each, and returns them in no order, as `around()` does.
3. **Burst, the projectile and the Ally call it** and keep only what is their own:
   - Burst: its skip list and its pushes.
   - Projectile: asks from the ground under it (as it already does for `around()`), drops what its Hit already landed on, takes the one nearest the Hurtbox it just hit.
   - Ally: keeps its current target while that holds, otherwise takes the one nearest itself.
4. **`Burst.SIGHT_HEIGHT` and `Ally.EYE_HEIGHT` are deleted.** `Projectile.FLIGHT_HEIGHT` stays: how high a ball flies is the projectile's to say. It is no longer used for sight.

## Settled with the developer (2026-12-10)

1. The Attack's swing and Auto-aim keep calling `around()` with no sight check. Whether they should respect walls is a game rule, not part of this step.
2. One function, not two. "Nearest In sight" would have one caller (the Ally): the projectile measures from the Hurtbox it hit, not from where it looks.
3. One body height on `Hurtbox`; `Projectile.FLIGHT_HEIGHT` stays its own constant.
4. `GLOSSARY.md` gains **In sight**, and the Ally entry says it walks to the nearest Enemy In sight.
5. The code is written and reviewed in an Opus session.

Decided by the agent, not objected to: the blocking layer stays `LandingSpot.WORLD`, and the function takes no skip list (callers filter what it returns).

## Tests

- New, in `tests/test_hurtbox.gd`, for the new function: a wall between blocks; a low prop (a table, 0.31 high) doesn't; a Hurtbox out of reach isn't found; a Hurtbox on another layer isn't found.
- Untouched, as the proof nothing changed: `test_a_burst_doesnt_reach_behind_a_wall` and `test_a_balls_burst_at_a_wall_doesnt_reach_behind_it` (`test_burst.gd`), `test_a_chain_skips_an_enemy_out_of_sight` (`test_projectile.gd`), `test_picks_no_enemy_behind_a_wall` (`test_ally.gd`).
- `tools/check.sh` is green.

## Out of scope

- Sight for the Attack's swing and for Auto-aim.
- Renaming or moving `LandingSpot.WORLD`.
- A shared test fixture (candidate 5 of the review).
