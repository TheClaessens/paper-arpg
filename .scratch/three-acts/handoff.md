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

## Verification

`tools/check.sh` passed with 1,269 tests on Godot 4.7.2. The rendered smoke test ran all 21 Levels,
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

In 22 scripted Act I fights, a moving fox with Rapid carrots alone beat the Warden in 35–47 s
and the Heron in 24 s. It beat the Undelivered once in four attempts, in 140 s. With three
rare pieces it won twice in four attempts. A stationary geared fox beat the Warden. More
Health alone did little to change that, so Health stays at 420, 480 and 1,300. The tests
kept summons, removed other Enemies and allowed 0.2 s to react.

Quitting the standalone game scene in a headless run left 147 resources loaded. The same probe on
`ce84739a` reported the same count. Inspect shutdown separately from play and Save tests.

The next playtest should time a new character through Act III and check controller and touch input
on a physical device. Record time spent in fights, travel and menus separately before tuning
the one-hour target. Begin that balance pass in a fresh session.
