# Fox Gear · MVP 1

Status: ready-for-agent

**Start condition.** Wait for Conversations with a Villager to merge into
`master` before starting any MVP 1 implementation. Bring that merge into
the Gear branch and verify the fox's six Expressions in a Conversation.
Then mark this spec `ready-for-agent`.

Prove in Godot that a single illustrated scrap can travel with the fox through a
Dungeon, the pause menu and a Conversation. Compare two ways of showing the
joins while the same fox is on screen. The Console is the only control for this
experiment. The player-facing [scrapbook is MVP 2](issues/01-scrapbook.md).

## What the fox wears

| Area | Nothing equipped | Available Gear | At launch |
| --- | --- | --- | --- |
| Headwear | Bare head | Postal cap, Airmail hat | Postal cap |
| Casting paw | Natural fox paw | Zombie hare paw | Natural fox paw |
| Back | Natural fox tail | Clockwork tail | Natural fox tail |

These choices are independent, giving 12 appearances. A replacement takes the
place of the previous piece in that area. Removing it immediately restores the
natural part. The fox can never lose its paw or tail. The other paw keeps the
satchel. Gear has no effect on the Weapon, Skills, timing, reach, collisions,
Health, targeting or random outcomes.

The choices belong to this play session. Keep them through Level changes,
defeat, a Dungeon restart and replacement of the player scene. Relaunching
the game restores the launch appearance. No save file.

## Compare the joins in-engine

Start with **Distinct** (`gear style distinct`). Equip the Airmail hat, zombie hare paw and clockwork
tail. Hold Aim on Fireball, open the Console and run `gear style toggle`.
Look at the wrist, the brim and the root of the tail. Toggle back. Repeat
with the pause menu open and on a Conversation Line with a raised eyebrow.
The comparison must work without leaving the current view or advancing play.
Ordinary input and pause rules still apply.

| Treatment | What the player should see |
| --- | --- |
| Distinct | A pale torn edge at the join, a small overlap and a close paper shadow. The scrap looks glued on at gameplay size. |
| Exaggerated | Keep the same scrap and placement. Widen the exposed fibres and deepen the overlap shadow. Add an obvious handmade repair such as a bead of dried glue, a short strip of tape or a staple at the join. |

Apply the treatment to equipped pieces, including the postal cap. A bare
head and natural parts have no repair marks. Keep repairs local to the join
and clear of the eyes, brow, mouth, casting effect and satchel grip. The
outer Cut edge still follows the assembled silhouette in both treatments.
Use the same Gear art for both. Reuse repair details wherever possible.
Keep the treatment for the session, independently of the appearance. After
comparing both in Godot, the developer chose **Exaggerated** (2026-12-18):
the fox launches with it, and `gear style` keeps Distinct for comparison.

## Console contract

| Command | Result |
| --- | --- |
| `gear` | Report the current three choices and treatment. |
| `gear hat postal\|airmail\|none` | Wear the selected hat or uncover the head. |
| `gear paw zombie\|none` | Replace or restore the casting paw. |
| `gear back clockwork\|none` | Replace or restore the tail. |
| `gear style distinct\|exaggerated\|toggle` | Set the treatment directly or switch to the other one. Report the resulting treatment. |
| `gear reset` | Restore the launch appearance and keep the treatment for comparison. |
| `gear random` | Select among the 12 appearances independently of gameplay randomness. Keep the treatment and report the choices. |

Each command takes one of the alternatives separated by a vertical bar.
Invalid input gives usage and changes nothing. Reapplying a choice has no
visible effect. A change updates visible views together without restarting a
pose, unpausing, dismissing a menu, changing an Expression or advancing a
Line. Rapid changes must end on the last valid choice.

## Artwork and views

Use temporary, replaceable AI-generated artwork for this fox experiment only,
as authorised by the developer. Follow the [character guide](../../docs/art/characters.md)
and record the sources, prompts, cuts and reuse in the [art inventory](../../standin_art/README.md)
when the artwork enters the project. This grants no production art approval.

- **Standee.** Start with a recognisable bareheaded fox. Preserve the russet
  and blue silhouette, satchel, expressive Fireball wind-up, release and
  satchel swing. Leave clear space at the crown, wrist and tail root. Use
  the same casting paw throughout. Show Idle, Walk, Gather, Release, Swing
  and Hit in both facing directions. Keep the fireball readable above the
  paw and the winding key visible beside the cape. The old part must never
  peek through. Keep the feet in the slot even when a piece extends beyond
  the old print. Preserve the existing backing, Cut edge, Blob shadow, rocking,
  flash, fall and sinking described in [ADR 0005](../../docs/adr/0005-briar-post.md).
- **Pause menu.** Use the current assembled fox for the existing crop.
  Show whatever falls within that crop. Keep the face and hat legible.
- **Conversation.** Use uncovered versions of the fox's six Expressions
  (neutral, smirk, angry, surprised, worried and laughing). One Headwear
  placement serves all six. Reuse the Standee's hat illustration at Portrait
  scale. Only Headwear appears in the head crop. Leave the Villager alone.
  Use the merged Portrait and Line behaviour. Do not build a second
  Conversation system.

### Settled with the developer before coding

- **Portrait canvas.** Each assembled Portrait is 512 × 512, the 487 × 512
  head centred on it, so the ConversationView keeps its layout and the head
  its size. The hat sits on the head exactly as on the approved 720 × 560
  frame; both hats fall inside the head's own area.
- **Pause crop.** One fixed crop of the Idle print that fits all 12
  Appearances. Nothing is cut, and the fox keeps its size on the card
  whatever it wears.
- **Words.** Appearance and Join join the glossary.

## Responsibilities and cost

1. The player's appearance holds the three choices and treatment. All views
   read the same selection. No scene keeps its own equipment decisions.
2. The fox artwork defines position, rotation, scale and drawing order at
   each join per pose, plus the shared Portrait placement. A piece supplies
   its illustration and where it meets the fox. Reuse each replacement
   illustration across poses. Keep the placement data separate from the
   Console and the Standee so another playable Character could supply its own.
3. Assemble the selected prints when a choice changes. First try supplying
   completed poses through the existing SpriteFrames interface. Keep pose
   changes independent of assembly and avoid rebuilding unchanged prints
   every frame. Leave ordinary Enemy and Villager prints on their current path.

Measure before choosing the final rendering approach. Record the device,
resolution, baseline and equipped memory, first assembly time, repeated swap
times and worst frame during swaps. Compare against the unmodified fox.
Repeat the cycle to check for accumulating textures. Document any hitch,
art exception or unavailable handheld check. Discuss a change to the shared
Standee contract before implementing it if the measurements require one.

## Acceptance

- Automate the 12 appearances in both treatments across all six poses
  (144 pose combinations before facing). Check all three Headwear choices
  across both treatments and six Expressions (36 Portrait combinations).
  Check valid commands, invalid input, reset, session transitions and
  isolation from gameplay randomness. Run the project checks.
- In Godot, compare matched views of both treatments at gameplay size.
  Inspect both facings, full and empty Gear, the pause crop and all six
  Expressions. Check walking, aiming, tapping Fireball, swinging, taking a
  Hit and falling. Confirm no clipping, double parts, detached scraps or
  shifted foot. Verify a switch during a paused view and a Level transition.
- After the first catalogue works, add a third hat using only illustration
  and configuration. Verify it in all poses and Expressions under both
  treatments without new pose drawings, command branches or renderer edits.
  Keep this a separate test fixture so the normal catalogue still has 12
  appearances. Record what the artist had to supply.
- Show the developer the matched comparison and measurements. Leave the
  visual choice open for their review.

## Measured on the first build

MacBook Pro, Apple M5 Pro, 64 GB, macOS, 3024×1986 Retina, game window
1728×972, Mobile renderer. Tools: `tools/gear_prints.gd -- measure` and
`tools/gear_play.gd`.

- Memory (process footprint): unmodified fox 673 MB; Gear at launch
  848–854 MB. After five rounds of every command, 876–949 MB, moving up and
  down without growth. Objects (3103), resources (380) and nodes (559) stay
  the same each round, so no textures accumulate.
- The 12 printed textures take 26.4 MB (the Briar sheets they replace took
  16 MB). The Gear source art is 61.5 MB uncompressed.
- A change shows 4 frames after its command (7 once): about 41 ms median,
  66–83 ms at worst, the first included. Building the prints takes 1–2 ms;
  the rest is waiting for the GPU readback, which runs without stalling a
  frame. The worst frame during changes is 23–24 ms; steady play averages
  8.2 ms with a worst of 9.2 ms.
- Eight changes in one frame end on the last choice.
- No handheld was available: phone sizes were only simulated through the
  window size.
- The Standee contract is unchanged: it still takes a SpriteFrames, now
  whole prints instead of atlas regions.

## Measured after the GPU copy (2026-12-18)

Same machine and tools, plus the renderer's video memory
(`Performance.RENDER_VIDEO_MEM_USED`) in the game scene.

- Each print's SubViewport is copied into a `DrawableTexture2D` on the GPU
  (straight_alpha.gdshader as a blit), which makes its own mipmaps there.
  Nothing is read back, mipmapped on the CPU or uploaded. The prints are
  pixel for pixel the same as the readback's.
- The pose, Gear and paper PNGs are imported VRAM compressed (BPTC on
  desktop, ASTC on phones; high quality). The Portraits stay lossless: they
  are drawn at full size. At gameplay size and at full print size the
  compressed prints look the same as the lossless ones.
- Video memory: unmodified fox 267 MB; Gear with the readback 402 MB; now
  305 MB. The readback's staging buffers took 50 MB and the source art went
  from 72 MB to 31 MB.
- A change shows 1 frame after its command (2 once): about 10 ms median,
  25 ms at worst. The worst frame during changes is 18 ms; steady play is
  unchanged at 8.3 ms.
- Not checked on a phone: ASTC there may look slightly different from BPTC.

## The third hat

The surprise hat lives in `tests/gear_fixture/`, outside the catalogue. The
artist supplied one cut-out PNG and one GearPiece resource (its word, pivot,
placement, scale and join scraps). Nothing else changed: no pose drawing,
command branch or print code. It shows in all six poses and six Expressions
under both treatments, and `gear` lists it with the others. No new
illustration was available, so the fixture reuses the archived emblem postal
cap from the source studies; it tests the pipeline, not a new silhouette.

## Later

No scrapbook interaction, loot, inventory, rarity, statistics, crafting,
progression, full head swaps, second interchangeable paw or additional
playable Characters in MVP 1. Revisit the scrapbook after the in-engine review.
