# Three Acts in Godot

Start at the title screen. Act I still ends with the letter delivery. Choose **Go to the depot**.
Walk to **Routes** to depart, trade or talk. The other stairs open the **Workbench**.
Defeat the Blind Press and leave the arena to unlock the **Map device**.

## How it fits together

- `scenes/game.gd` owns the current Level. `scenes/campaign/campaign.gd` pairs the six approaches
  with their arenas. The saved step is the next encounter. The scene path identifies a replay.
- `scenes/save_game.gd` removes versions 1 and 2 when first read. Version 3 saves the Character,
  current Level, Act, step, cleared destinations and Overprints. Act 4 denotes the endgame.
- `ui/depot_screen.gd` and `ui/depot_counter.gd` show choices. `loot/workbench.gd` checks the Satchel
  before spending anything. Gear owns its ranks. The Satchel applies only the worn pieces.
- `skills/enemy/arena/` drives the warnings and hits. `scenes/campaign/map_run.gd` sets the Boss
  modifiers and clear rewards. Game checks the Dungeon layout and saves the entry before travel.
  An interrupted map resumes at the Depot. Only a living player leaving the cleared arena earns a clear.

## Playtest revision

- `skills/skill_bar.gd` holds one early Carrot Throw for up to 0.15 s. Cooldown and Health cost
  still gate activation. A pause or change of Level drops the pending Aim. A quick Burrow can
  turn back while the fox still faces its last throw.
- `skills/enemy/arena/` checks contact where the moving tip crosses the fox. It plans a wave gap
  at walking speed, gives the Binder a way to catch a retreat and shows two upcoming folds.
  `ui/boss_bar.gd` reads the same phase thresholds and Recovery clock the Skills use.
- `rendering/garden/garden_look.gd` puts the folded quay on the same tiles for Act II and Ferry
  Basin. The sea covers the whole Level. Water gaps keep their collision. The tower uses warm
  lanterns and the Floodgate uses blue ones.
- `sounds/README.md` lists the source and build steps for eight attack cues. The Satchel reports
  where an item came from so a purchase or map payout does not also play a pickup.

## Garden and tower

- `Enemy.recovery_fraction()` reads the time after a Skill in Act I and the time between strikes
  in an arena. Hits, the gold ring and the Boss bar use that share. A Boss's Guard covers the
  Skills listed on its Guard node. Roll, Crumple and Swoop have it. Slam and Thorns do not.
- The Heron and the Hedge Warden draw the next volley with the same directions they fire.
  Stab, Slam and the moving Bosses test the fox's feet. A bounce has to clear the fox before
  another pass can hit. The camera shows more of the Hedge Maze and Mill Pond.
- `ArenaFolds.press()` chooses the order of the rows separately from the columns and clamp.
  When the fox is behind the corner pillars, the first row starts across the room.
- `tools/art/post_models.cjs` folds the existing paintings into cabinets, parcels and signal
  lamps. `WallPieces` batches the two sizes for each Level. The Tower map uses the same scene.
  Run `node --test tests/folded_card.test.cjs` to compare all eight meshes with their sources.

## Standing still

- The Hedge Warden locks a circle at the target's feet before each ring. Step out of the
  circle and through a gap in the ring. The next circle appears when the previous one hits.
- Each of Hookjaw's four harpoons locks separately. Snag one for 2.7 s of Recovery.
  The spent post stays down until the other post takes a harpoon. Hookjaw changes sides
  between volleys so one spot cannot keep lining up both posts.
- Breakwater marks the second gap only after the first wave clears. Even with an Ally
  drawing Aggro, the gap stays within walking distance of the fox.
- Run `tools/test.sh boss_balance` for seed 2026. A stationary fox throws Rapid carrots
  from five units away, with +20% Damage, −5% Cooldown, +15 Health, +5% Armour and
  +5% Speed. It targets nearby summons during Roll. The test removes unrelated Enemies.
  A timeout, an untouched Boss or a dead Boss fails the check.

## Verification

`tools/check.sh` passed with 1,287 tests on Godot 4.7.2. The rendered smoke test ran all 21 Levels,
bought an upgrade and cleared Tower, Ferry, Floodgate and Overprint. It used direct kills to test
travel, rewards and persistence. Continue returned to the Depot with all three destinations cleared.
Separate combat tests exercise actual attack timing and damage.

The wave test checks 1,096 positions, directions and phases against the arena's collision shapes.
The early version missed 66 crossings. The revised pattern missed none in this sample. A fox
with Rapid carrots and no Gear beat the revised Cutter and Binder in about 40 and 49 seconds by
walking away from the next strike. This was scripted play with critical hits disabled.

The corner tests walk 48 Blind Press routes and 16 Cutter and Binder routes at normal and
Express speed. They include the arena's pillars but omit the moving Boss. The five recorded
Sound mixes peaked between −1.2 and −1.0 dBFS with Music off.

Before this pass the stationary fox beat the Warden, Hookjaw and Breakwater on all eight
seeds (2026, 2027, 42, 623, 99, 717, 1001, 15). It now loses all 152 fights across nine
campaign Bosses and ten map and seal combinations. At seed 2026 the three Bosses had
74/420, 127/400 and 137/540 Health left. Health and Damage per Hit stayed the same.
All three also won from eight more starting spots per seed, including behind a post.

In 96 separate fights against those three, a walking fox won in both directions on each
seed with and without the three rare pieces. It waited 0.2 s to react and never used Burrow.
These are scripted routes. In the earlier Act I tests a fox with Rapid carrots alone beat
the Heron in 24 s and the Undelivered once in four tries, in 140 s. With Gear it beat the
Undelivered twice in four tries.

Quitting the standalone game scene in a headless run left 147 resources loaded. The same probe on
`ce84739a` reported the same count. Inspect shutdown separately from play and Save tests.

The next playtest should time a new character through Act III and check controller and touch input
on a physical device. Record time spent in fights, travel and menus separately before tuning
the one-hour target. Begin that balance pass in a fresh session.
