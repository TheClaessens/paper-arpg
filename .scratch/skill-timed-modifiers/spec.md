# Timed Modifiers

> Since `.scratch/skill-triggers/spec.md`: the tags `Burst at end`, `Burst on kill`, `Burst on landing`, `Burst on departure` and the Modifier fields `after_activation`, `after_kill` are Triggers on a Modifier (`Modifier.triggers`). This spec keeps the words of its step.

Status: **settled** (edge cases 1 to 14; see "Settled by Claude in the autonomous run").

The next step of the skill system: a **Timed Modifier**, a Modifier a Character is given for a while, so a Support or a Branch can say "after Teleport, your Skills do X for N seconds" or "after a kill, Y for N seconds". This step builds the smallest version and wires exactly two hand-written sources, **after an activation** and **after a kill**, as fields on a Modifier, the way Burst's places are wired as tags. A general trigger system ("when X, do Y" as data) is the next step, by another session; these two fields are its first two cases. The two placeholders it adds prove the rule and are easy to see in the sandbox; names, numbers and flavour are the developer's to write (README, the AI column).

The code facts below were checked against `master` at `45151c8`.

## Settled by the developer (binding here)

- **A Branch must change how the player uses the Skill**; a number change passes only when it is tied to such a change (glossary, Branch).
- **A Support adds something that makes sense on any Skill with the tag its filter names** (glossary, Support).
- **A Snapshot is fixed per activation** (glossary, Snapshot; ADR 0004): what an activation causes reads its numbers and tags from the Snapshot made when it was activated, even after its Skill and Character are gone.
- **Each entry in the list counts** (ADR 0003); numbers stack flat, then Increased, then More (ADR 0002).

## Fit with the code as it is

- **A Character's Modifiers are one exported list**, `Character.modifiers` (`characters/character.gd`). The `modifier <name> on|off` Console command switches proof Modifiers in and out of it.
- **The player's activation list is built when asked.** `Player.modifiers_with_synergies()` (`characters/player/player.gd`) is `modifiers` plus the Synergies of the slotted Skills. `_on_activation_requested()` hands it to `Skill.try_activate()`, aiming reads the Range through it (`_range_of()`), and the `modifier` listing makes each Skill's Snapshot with it. A Modifier added to that list is in every activation from then on, and gone from the next once taken out.
- **A Snapshot doesn't say which Modifiers applied**, only each one's `why` line. `Snapshot.of()` (`skills/snapshot.gd`) asks the tag pass `applies()` for each.
- **"After an activation" has one place**: `Skill.try_activate()` (`skills/skill.gd`) makes the Snapshot, pays, starts the Cooldown and calls `_activate()`. Every Character's activation goes through it.
- **"A kill" has one place**: `Character._on_hit_taken()` (`characters/character.gd`) lowers Health and, when that Hit killed, bursts for Burst on kill. Only the killing Hit gets there with the Character dead. The Hit names its dealer (`Hit.dealer`), or null once that Character is freed.
- **Time that stops with the game**: a Skill runs its Cooldown on internal physics processing (`Skill._notification()`), so it holds while the game is paused and while a hitstop sets `Engine.time_scale` to 0 (every `delta` is 0; godot-conventions, "Frozen frames").
- **No Enemy activates a Skill today** (`enemy.tscn`'s `Skills` is empty).
- **Teleport has one Fork with two placeholder Branches** (arrival and departure burst). A Fork offers two or more (`skills/fork.gd`, `tests/test_content.gd`); nothing caps it, and the Skill page lays any number out in its grid (`ui/skill_page.gd`).
- **`tests/test_content.gd` reads every Modifier file** and every Branch's Modifiers, and checks the tags and numbers they name.

## Rules

1. **A Timed Modifier is a Modifier a Character is given for a while.** Every activation of the Character's Skills made meanwhile is made with it, as with the Character's own Modifiers; once its time is up it is gone, and the next activation is made without it.
2. **How long it lasts is the Modifier's own, `lasts`, in seconds.** It is not a number of a Skill, and Modifiers don't change it (settled 4).
3. **Given again while it lasts, its time starts over** at its full `lasts`: it is held once, never stacked, and time is never added up (settled 1).
4. **Two sources, each a field on a Modifier**, read from the Snapshot of the activation:
   - **`after_activation`**: a Timed Modifier given to the Character each time a Skill this Modifier applies to activates, after the Skill does what it does. The Snapshot of that activation is already made, so it is not made with it (settled 6).
   - **`after_kill`**: a Timed Modifier given to the Character that dealt a Hit, from a Skill this Modifier applied to, that killed a Character. A ball in flight gives it by its Snapshot, even if the Support that put it there has been taken out since (settled 7).
5. **It applies by its own filter to every Skill of the Character**, as a Synergy does, whichever Skill gave it.
6. **It counts only from the next activation.** A Skill already in flight keeps its Snapshot, so a ball thrown before the Timed Modifier was given flies on without it (settled 8).
7. **Its time runs with the game**: not while the game is paused, nor during a hitstop (settled 2).
8. **Death ends it.** A Character that dies loses every Timed Modifier it has, and a dead Character is given none (settled 3).

## The data

- **`Modifier`** gains three exports:
  - `lasts := 0.0`: how long it lasts, in seconds, when a Character is given it.
  - `after_activation: Modifier`: what it gives after an activation, or null.
  - `after_kill: Modifier`: what it gives after a kill, or null.
- **`Snapshot.applied`**: the Modifiers that applied, in list order, read-only like its other lists. `Snapshot.new()` takes it as a fourth argument, empty by default, so hand-made Snapshots in tests stay as they are.
- **`Character.timed`**: its Timed Modifiers, each with the seconds it has left. `Character.give(modifier)` gives one (rules 3, 8); `Character.wear_off(delta)` runs their time on and drops those that are up. A Character runs `wear_off()` on internal physics processing, as a Skill runs its Cooldown, so `Player`'s and `Enemy`'s own `_physics_process()` can't stop it.
- **`Player.modifiers_with_synergies()` is renamed `activation_modifiers()`**: its Modifiers, then its Timed Modifiers, then the Synergies, since it is no longer only Modifiers and Synergies.

## Fit with the code

- `Skill.try_activate()`: after `_activate()`, gives the Character the `after_activation` of each Modifier in the Snapshot's `applied`.
- `Character._on_hit_taken()`: when the Hit killed, gives the Hit's dealer, if it still exists, the `after_kill` of each Modifier in the Snapshot's `applied`. A Burst's kill counts (settled 7).
- `Character._die()`: clears `timed`.
- `Player._on_activation_requested()` makes its list once and uses it both to activate and to read the activation's tags (no squash for a Movement Skill), so the Timed Modifier the activation itself gives can't change which squash it shows.
- `Player`'s `modifier` listing adds one line per Timed Modifier: its title and the seconds left (settled 9).
- `tests/test_content.gd`: a Modifier's `after_activation` and `after_kill` must last above 0 s.

## Files

- `skills/modifier.gd`: the three exports.
- `skills/snapshot.gd`: `applied`.
- `skills/skill.gd`: after an activation.
- `characters/character.gd`: `timed`, `give()`, `wear_off()`, the tick, after a kill, death clears.
- `characters/player/player.gd`: the rename, the one list per activation, the listing, `after-kill` in `PROOF_MODIFIERS`.
- `skills/branch.gd`, `tests/test_forks.gd`: the rename.
- New `skills/teleport/branches/placeholder_swing_all_round.tres`, `skills/modifiers/placeholder_swing_all_round.tres`; `skills/teleport/teleport.tscn` offers the Branch.
- New `skills/modifiers/placeholder_after_kill.tres`, `skills/modifiers/placeholder_fan_for_a_while.tres`.
- Tests: new `tests/test_timed_modifiers.gd`; `tests/test_snapshot.gd` (`applied`); `tests/test_content.gd` (`lasts`); `tests/test_player.gd` (usage strings).
- `GLOSSARY.md`: Timed Modifier; Modifier and Snapshot mention it.

## Placeholders

- **After Teleport: a third Branch in Teleport's Fork 1, "Placeholder: after Teleport, Melee Skills swing all round for 3 s"** (`branch teleport 1 3`). Its own Modifier gives, after each Teleport, the Timed Modifier "Placeholder: Melee Skills swing all round" (filter Melee, Sweep +240, so the Attack's 120° becomes a full circle; lasts 3 s). It changes how Teleport is used: from a way out or a burst at either end, it becomes the way in, Teleport into a crowd and swing all round. The Sweep is the number tied to that change.
- **After a kill: a Support, "Placeholder: kills give Projectiles +2 Projectile count for 4 s"** (`after-kill` in `PROOF_MODIFIERS`), filter Damaging. Its `after_kill` is the Timed Modifier "Placeholder: Projectiles fan out" (filter Projectile, Projectile count +2, lasts 4 s). It makes sense on any Damaging Skill, since any of them can kill (the Support rule). Taken as a Support (`support after-kill`, `socket attack 1 after-kill`), a kill with the Attack makes Fireball throw three balls for 4 s; switched on the player (`modifier after-kill on`), every Damaging Skill's kills do.

## Tests

- `give()` adds a Timed Modifier with its `lasts`; `wear_off()` counts it down and drops it at 0; given again it starts over; a `delta` of 0 (a hitstop) changes nothing.
- It wears off on its own as physics frames pass, and not while the game is paused.
- Death clears every Timed Modifier, and a dead Character is given none.
- A Skill whose Snapshot applied a Modifier with `after_activation` gives it to its Character; its own Snapshot is not made with it, the next activation's is.
- A Modifier that doesn't apply gives nothing.
- A killing Hit gives its dealer the `after_kill`; a Hit that doesn't kill gives nothing; a Hit whose dealer is gone gives nothing and doesn't fail.
- The player's activation list holds its Timed Modifiers, and they are gone once their time is up.
- The Teleport Branch: after a Teleport, the Attack's Sweep is 360; the Support: after a kill, Fireball's Projectile count is 3.
- `Snapshot.applied` lists only the Modifiers that applied, and is read-only.
- The content check: a Modifier whose `after_activation` or `after_kill` lasts 0 is a problem.
- The Console: `modifier`'s listing shows a Timed Modifier and its seconds left, and the usage strings name `after-kill`.

## Done when

- In the sandbox, with Teleport's Branch 3 chosen, a Teleport into the zombies followed by the Attack swings a full white ring for 3 s.
- With `after-kill` socketed on the Attack, a kill with the Attack makes the next Fireballs, for 4 s, throw three balls.
- `tools/check.sh` passes.

## Settled by Claude in the autonomous run

The developer asked for this run to settle every edge case without asking. Each is the simplest rule that fits the existing specs and ADRs; overrule any of them later.

1. **Given again: the time starts over, no stacking, no added time.** A Timed Modifier is held once (`Character.timed` is keyed by the Modifier), so two kills in a row keep it going without doubling it. Stacking would make one Support's numbers grow without a bound the Support's file shows; adding time would make a long chain of kills last forever. Because `lasts` belongs to the Modifier (2, 4), "starts over" and "the longer of the two" are the same rule.
2. **Its time runs on physics time, as a Cooldown does**: it holds while the game is paused and during a hitstop (`delta` is 0). A Timed Modifier shouldn't run out while the player reads the pause menu, nor during the freeze of the kill that gave it.
3. **Death ends it; a Level change doesn't.** Death clears every Timed Modifier, and a dead Character is given none: the restarted Level starts clean. Changing Levels without dying keeps them, as Cooldowns carry over (godot-conventions, "Levels and navigation"); a Level change takes one frame.
4. **`lasts` is not a number Modifiers change.** Skill numbers belong to a Skill's Snapshot, and a Timed Modifier belongs to the Character, not to one activation. A "longer buffs" Modifier would need a number of the Character, which doesn't exist; out of scope.
5. **Where the sources live: fields on a Modifier, not Skill tags.** A tag can say *that* something is given but not *what*; the field names the Modifier given. `after_activation` and `after_kill` are read from the activation's Snapshot (`Snapshot.applied`), so they follow the filter and the tag pass like any effect, and a Support or a Branch's own Modifier, which change only their own Skill, give only when that Skill activates or kills.
6. **After an activation: given after the Skill does what it does**, so the activation that gives it is not made with it (its Snapshot is already made). A refused activation (on Cooldown, not paid for, no direction) gives nothing. Teleport's own Cooldown isn't touched by the placeholder.
7. **After a kill: any killing Hit counts, a Burst's included,** and the dealer is given it if the dealer still exists and is alive. A Burst's kills don't burst again (that rule is about recursion of Bursts); a Timed Modifier given twice in one step is simply given once more (1), so nothing loops.
8. **Skills already in flight don't count it**: their Snapshot was fixed when activated (ADR 0004, glossary Snapshot). Likewise a ball in flight gives `after_kill` by its own Snapshot, whatever the player has socketed since.
9. **How the player sees it: the `modifier` Console listing only**, one line per Timed Modifier, "Timed: <title>, <seconds> s left", and the effect itself (a full ring, a fan of balls). A HUD line is UI work, which gets a design pass first (CLAUDE.md); out of scope here, as Health cost settled for the Skill bar.
10. **Aiming follows it**: the aim marker reads the Range through the same list (`_range_of()`), as it does for Modifiers that come and go.
11. **Enemies can be given Timed Modifiers too** (an Enemy's killing Hit would give its dealer one); the code is `Character`'s. No Enemy activates a Skill today, so nothing reads them yet, as with the Health cost.
12. **Order in the list: the Character's Modifiers, its Timed Modifiers, then the Synergies.** Order changes only the `why` lines; numbers stack the same in any order (ADR 0002).
13. **A Timed Modifier can itself have `after_activation` or `after_kill`**: it gives while it lasts, by its own filter, like any Modifier in the list. Nothing forbids one giving itself, which keeps it going while its trigger keeps happening; with `lasts` above 0 that ends the moment the trigger stops. The content check asks only that what is given lasts above 0.
14. **The Teleport Branch sits beside the two burst Branches** in Fork 1: a Fork offers two or more, and nothing caps it, so the Fork has room. Its Sweep number is tied to the usage change (Teleport becomes the way into a crowd), as the arrival burst's Damage is tied to bursting.

## Out of scope

- A trigger system ("when X, do Y" as data): the next step.
- Showing Timed Modifiers on the HUD (settled 9).
- A number that changes how long Timed Modifiers last (settled 4).
- Stacks, charges or "the next N activations" instead of seconds.
- A `tools/play_check.sh` case: no Modifier the cases use gives anything, so play doesn't change.

## Glossary entries

- **Timed Modifier** (new).
- **Modifier**: can be given to a Character for a while, as a Timed Modifier.
