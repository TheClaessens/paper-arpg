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

## Verification

`tools/check.sh` passed with 1,248 tests on Godot 4.7.2. The rendered smoke test ran all 21 Levels,
bought an upgrade and cleared Tower, Ferry, Floodgate and Overprint. It used direct kills to test
travel, rewards and persistence. Continue returned to the Depot with all three destinations cleared.
Separate combat tests exercise actual attack timing and damage.

The wave test checks 1,096 positions, directions and phases against the arena's collision shapes.
The early version missed 66 crossings. The revised pattern missed none in this sample. A fox
with Rapid carrots and no Gear beat the revised Cutter and Binder in about 40 and 49 seconds by
walking away from the next strike. This was scripted play with critical hits disabled.

Quitting the standalone game scene in a headless run left 147 resources loaded. The same probe on
`ce84739a` reported the same count. Inspect shutdown separately from play and Save tests.

The next playtest should time a new character through Act III and check controller and touch input
on a physical device. Record time spent in fights, travel and menus separately before tuning
the one-hour target. Begin that balance pass in a fresh session.
