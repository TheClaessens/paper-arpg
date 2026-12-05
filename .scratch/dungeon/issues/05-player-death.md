# 05: Player death

**What to build:**

- The player dies at 0 Health, as an Enemy does.
- Enemies stand still while the player is dead.
- 1.5 s after the sink ends, the current Level restarts: a Dungeon from its own Seed.
- `Health` gets one way back from 0: restoring it to full, which ends death. Changing Levels uses it for rule 20.5.
- The Player registers an `immortal` console command.

See `.scratch/dungeon/spec.md`, rules 20.5 and 27–32, and `.scratch/factions-health/spec.md` for how an Enemy dies today.

**Blocked by:** 03.

**Status:** ready-for-agent

**Files:** `characters/health/health.gd`, `characters/player/player.gd`, `characters/enemy/enemy.gd` (standing still), `scenes/game.gd`, and their tests (`tests/test_health.gd`, `tests/test_player.gd`, `tests/test_enemy.gd`, `tests/test_game.gd`), plus `docs/agents/godot-conventions.md` if it names the player at 0.

- [ ] A test brings the player to 0: they die once, and the Level restarts with the same Seed, with the player on the Entrance at full Health.
- [ ] Restoring Health works from 0 and from alive; Damage and healing still do nothing while dead.
- [ ] An aggroed Enemy stops chasing while the player is dead.
- [ ] `immortal` keeps Health at 1 or above, and toggles off.
- [ ] `tools/play_check.sh` matches master (the cases don't kill the player), and `tools/check.sh` passes.
