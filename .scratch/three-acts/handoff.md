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

## Verification

`tools/check.sh` passed with 1,217 tests on Godot 4.7.2. The rendered smoke test ran all 21 Levels,
bought an upgrade and cleared Tower, Ferry, Floodgate and Overprint. It used direct kills to test
travel, rewards and persistence. Separate combat tests exercise actual attack timing and damage.
The independent review found a disappearing wave and a shared Floodgate arena. Both were corrected.

The next playtest should time a new character through Act III and check controller and touch input
on a physical device. Record time spent in fights, travel and menus separately before tuning
the one-hour target. Begin that balance pass in a fresh session.
