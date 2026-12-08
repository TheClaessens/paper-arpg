# Kenney packs as preliminary VFX for Teleport and Fireball

Research only: nothing downloaded, no game code changed.

Since then (2026-12-08): the Particle Pack is vendored in `assets/kenney/kenney_particle-pack/` (PR #43), and Teleport uses `circle_03` and `dirt_02` from it. Fireball's VFX are still to do.

## What is vendored today

None of the four packs under `assets/kenney/` has effect sprites:

| Pack | Useful for VFX? |
|---|---|
| `kenney_mini-dungeon` | No: 3D props and walls. |
| `kenney_mobile-controls` | No: buttons, joysticks, icons (`icon_fire.png` is already Fireball's icon). The `Spritesheets/highlights-*` are button glows. |
| `kenney_toon-characters` | Only the Standee art itself. `Parts/back.png` is a torso back, not a blank card. |
| `kenney_ui-pack-adventure` | `minimap_icon_star_{white,yellow,red}.png` are small flat stars. A stand-in sparkle at best. |

The biggest find is in our own code. The Standee can already draw most of what the Teleport idea needs, with no art at all (see Teleport below).

## Free Kenney packs that would fit (all CC0, "VFX" series on kenney.nl)

| Pack | Assets | Notes |
|---|---|---|
| [Particle Pack](https://kenney.nl/assets/particle-pack) | 80, 512×512 | The one to get. From memory (to check once downloaded): white-on-transparent sprites for tinting, in families `fire_`, `flame_`, `smoke_`, `spark_`, `star_`, `magic_`, `twirl_`, `circle_`, `scorch_`, `slash_`, `trace_`, `light_`, `dirt_`, `muzzle_`. There are no animated sheets: single frames. |
| [Smoke Particles](https://kenney.nl/assets/smoke-particles) | 70 | Puffs and explosion frame sequences, pre-coloured and soft (painterly). They clash with flat paper. Skip it. |
| [Splat Pack](https://kenney.nl/assets/splat-pack) | 30 | Splats for the ground. Could give a scorch mark later. Not needed now. |
| [Light Masks](https://kenney.nl/assets/light-masks) | n/a | Soft gradients for lights. The Standee is unshaded, so skip it. |

The kenney.nl pages list only counts and licences. I filled in the Particle Pack file families from memory: confirm them in the zip before relying on a name.

## The style question

The art style is flat cut-outs with a hard white Cut edge, unshaded, then pixelated. Most Particle Pack sprites are soft, glowing gradients, which are the opposite. They fit only when drawn like paper:

- **alpha scissor, not alpha blend or additive**: hard edges, no glow, the same way `standee.gdshader` uses `ALPHA_SCISSOR_THRESHOLD = 0.5`;
- **a flat tint** (one colour per sprite), unshaded;
- ideally **a white Cut edge**: run the sprite through the same dilation as `standee.gdshader`. Its `tex`, `pad_px` and `cut_edge_px` uniforms take any texture, so this could mean reusing the shader rather than writing a new one.

Sprites with crisp shapes keep their shape after scissoring: `flame_`, `star_`, `spark_`, `twirl_`, `magic_`, `circle_`. Soft ones like `smoke_` and `light_` lose it, turning into blobs.

## Fireball (`skills/fireball/`)

Today the projectile is an orange unshaded `SphereMesh` (`projectile.tscn`). Candidates:

| Part | Sprite | How in Godot | Paper fit |
|---|---|---|---|
| Body | Particle Pack `flame_0x` or `fire_0x`, tinted orange | A quad drawn with the Standee card shader (Cut edge, scissor), facing the camera's yaw like a Standee, flipped with the flight direction. Replaces the sphere. | Good. It reads as a paper flame cut-out. |
| Trail | `spark_0x` / `star_0x`, tinted yellow-orange | `GPUParticles3D`, few particles, short lifetime, billboard quads with an unshaded alpha-scissor material. | Fair. Keep particles few and big, or they read as digital sparkle. |
| Impact | `star_0x` burst, and later `scorch_0x` | Burst: one-shot `GPUParticles3D`. Scorch: a `Decal` on the floor (or a Splat Pack splat). | Burst good. Scorch optional: wait until a Hit needs it. |

**Recommendation:** download Particle Pack. Swap the sphere for one `flame_` sprite drawn as a cut-out with a Cut edge, plus a small `spark_` trail. Add the impact burst only if the Hit's feedback (flash, squash, shake) feels thin without it. Skip Smoke Particles.

## Teleport (being designed)

The current idea: a paper pop-up entrance with paper scraps, and a blank cut-out tipping over at the start spot. Most of it needs **no sprites**, because the Standee already does it:

| Part | Source | How in Godot | Paper fit |
|---|---|---|---|
| Blank cut-out at the start | None needed. `standee.gdshader`'s `flash` uniform already turns the whole cut-out white (`Standee.flash()`). | Leave a copy of the card at the start spot with `flash` on, and tween its rotation around its feet until it lies flat, then fade or `sink()` it. | Exact: it *is* the paper style. |
| Pop-up at the Landing spot | None needed. `Standee.sink()` drops the card through the ground line, so the pop-up is the same motion run backwards (from below the ground up to standing, with a `squash()` at the end). | A tween on the card's height, as in `sink()`. `stand_up()` today snaps back at once, so it would need a timed version. | Exact. |
| Paper scraps | None needed: plain white rectangles. Kenney has no paper-scrap sprites. Particle Pack `dirt_` or `slash_` are the closest, but they are not paper. | `GPUParticles3D` with a `QuadMesh`, white unshaded material, random spin, falling with gravity. A flat white quad is the Cut edge colour, so it reads as a paper snip. | Good, and no new art is needed. Plain shapes are not generated art, so the README's no-AI-art rule is not touched. |
| Optional magic accent | Particle Pack `twirl_0x` / `star_0x`, or the vendored `minimap_icon_star_white.png` for a first try | A few billboard quads at the Landing spot, scissored. | Fair. Only if the pop-up alone doesn't read as magic. |
| Optional ground mark at the Landing | Particle Pack `circle_0x` | `Decal`, or a flat quad on the floor, fading in 0.2 s. | Fair. It helps the player find where they landed. |

**Recommendation:** build Teleport's first VFX from the Standee's own `flash`, `sink` and `squash`, plus white quad scraps. That needs no download. Add Particle Pack `twirl_`/`circle_` only if playtesting says the move is hard to follow. If Particle Pack is downloaded for Fireball anyway, it's there to try.

## Open points for the developer

- Approve downloading Particle Pack (CC0) into `assets/kenney/`.
- The glossary's **Standee** means a Character's cut-out. A flame or a left-behind blank card drawn the same way needs either plain words ("drawn like a Standee") or a new glossary term before code names it.
