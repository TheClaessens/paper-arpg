# Triggers

Status: **settled** (edge cases 1 to 13; see "Settled by Claude in the autonomous run").

The next step of the skill system: a **Trigger**, a "when this happens, do that" a Modifier carries. Until now each pair was hand-wired: four Skill tags made a Burst at four moments, and two Modifier fields gave a Timed Modifier at two others. This step puts all six on one rule, without changing how any of them plays, and proves it with one pair the old wiring could not express: **when a ball ends, give a Timed Modifier**. Names, numbers and flavour of the placeholder are the developer's to write (README, the AI column).

The code facts below were checked against `master` at `c2ead03`.

## Settled by the developer (binding here)

- **A Branch must change how the player uses the Skill**; a number change passes only when it is tied to such a change (glossary, Branch).
- **A Snapshot is fixed per activation, and a Hit lands itself** (ADR 0004): what an activation causes reads the Snapshot made when it was activated, even after its Skill and Character are gone.
- **Each entry in the list counts** (ADR 0003).
- **A Burst's kills never burst** (glossary, Burst).

## What exists: the whens and the dos

Every "when" is a moment in one place in the code, and each already has what its "do" needs:

| When | Where in the code | Its point (for a Burst) | Who is given (for a Timed Modifier) | Wired today |
|---|---|---|---|---|
| **An activation** | `Skill.try_activate()`, after `_activate()` | none: the Skill makes its Hit inside `_activate()` | the Skill's Character | `Modifier.after_activation` |
| **A kill** | `Character._on_hit_taken()`, the killing Hit | where the killed Character stood | the Hit's dealer | tag `Burst on kill`, `Modifier.after_kill` |
| **A ball's end** | `Projectile._end()` | the ground under the ball | the Hit's dealer | tag `Burst at end` |
| **A departure** (Teleport) | `Teleport._activate()` | where its Character stood | the Hit's dealer (its Character) | tag `Burst on departure` |
| **A landing** (Teleport) | `Teleport._activate()` | the Landing spot | the Hit's dealer (its Character) | tag `Burst on landing` |

The dos:

- **Burst**: `Burst.land(hit, beside, point, along, skip)` lands the moment's Hit again around a point. Needs a Hit, a point, a node to put its ring beside, a push direction for one at the point, and what to skip.
- **Give a Timed Modifier**: `Character.give(modifier)`. Needs a Character.

So the table has eight empty cells' worth of pairs the old wiring couldn't make without a new tag or a new field and a new `if` in that place: a ball's end, a departure and a landing can't give; an activation can't burst.

## The rule

1. **A Trigger is a "when this happens, do that" a Modifier carries**: `when` is one of the moments above, and it does one or both of two things: **burst** there, and **give** a Timed Modifier.
2. **A Modifier's Triggers fire from the Snapshot**: at each moment, the Triggers for that moment of every Modifier the activation's Snapshot applied, in list order. They follow the filter and the tag pass like any effect, so a Support's or a Branch's own Modifier fires only for its own Skill.
3. **At one moment, the Skill bursts once at most**, however many of its Triggers burst there (settled 1), and **each Trigger that gives gives**, in list order.
4. **A Burst goes where the moment is** (its point) with the moment's Hit; **a Timed Modifier goes to whoever dealt the Hit**, which is the Skill's Character at an activation (settled 3).

## What moves and what stays

Moves onto the rule:

- The four tags `Burst at end`, `Burst on kill`, `Burst on landing`, `Burst on departure` go away (`skills/skill_tag.gd`); each is now a Trigger that bursts, on the four placeholder files that added them.
- The two fields `after_activation` and `after_kill` go away (`skills/modifier.gd`); each is now a Trigger that gives, on the two placeholder files that set them.
- `Modifier` gains `triggers: Array[Trigger]`; `Snapshot` gains `triggers(when)`.
- The five places each call the rule in one line: `Trigger.fire()` at a kill, a ball's end, a departure and a landing; `Trigger.give_all()` after an activation.

Stays as it is, and why:

- **The moments stay where they are in the code.** No event bus, no signal per moment: each moment is one place that already has its point, its Hit and its receiver at hand, so one call there is shorter and easier to read than a moment travelling to a listener that has to be handed all of that. The rule unifies what happens at a moment, not how the moment is found.
- **An activation doesn't burst** (settled 2). It has no Hit of its own: each Skill makes its one Hit inside `_activate()`, and making a second one in `try_activate()` would break "one activation, one Hit" and get a ball's freeze wrong. The content check refuses an activation Trigger that bursts.
- **A Burst is still `Burst.land()`**, and giving is still `Character.give()`: the Trigger only decides when they run.

## The data

- **`Trigger`** (`skills/trigger.gd`, a Resource):
  - `enum When { ACTIVATION, KILL, END, DEPARTURE, LANDING }`, exported, only added to at the end (godot-conventions, Saved content).
  - `when := When.ACTIVATION`.
  - `burst := false`: whether it bursts at that moment.
  - `give: Modifier`: the Timed Modifier it gives, or null.
  - `static fire(when, hit, beside, point, along, skip = [])`: fires `hit`'s Triggers for `when`: one Burst if any bursts (unless a Burst is landing right now, settled 4), then each give to the Hit's dealer.
  - `static give_all(triggers, receiver)`: gives `receiver` each of their Timed Modifiers; a null receiver gets nothing.
- **`Modifier.triggers: Array[Trigger]`**, replacing `after_activation` and `after_kill`.
- **`Snapshot.triggers(when) -> Array[Trigger]`**: the Triggers for `when` of the Modifiers that applied, in list order.

## Files

- New `skills/trigger.gd`.
- `skills/modifier.gd`, `skills/snapshot.gd`, `skills/skill.gd`, `skills/skill_tag.gd`, `skills/burst/burst.gd` (comment), `skills/fireball/projectile.gd`, `skills/teleport/teleport.gd`, `characters/character.gd`.
- Content moved onto Triggers: `skills/modifiers/placeholder_burst_at_end.tres`, `placeholder_burst_on_kill.tres`, `placeholder_after_kill.tres`; `skills/teleport/branches/placeholder_arrival_burst.tres`, `placeholder_departure_burst.tres`, `placeholder_swing_all_round.tres`.
- The new case: `skills/fireball/branches/placeholder_swing_after_the_ball.tres`; `skills/fireball/fireball.tscn` offers it.
- Tests: `tests/test_burst.gd` and `tests/test_timed_modifiers.gd` (their Hits and Modifiers now carry Triggers instead of tags and fields), `tests/test_content.gd` (Trigger problems), new `tests/test_triggers.gd`.
- `GLOSSARY.md`: Trigger (new); Activate, Modifier, Timed Modifier, Burst, Damaging reworded where they named the tags or the fields.
- `docs/agents/godot-conventions.md`: `Trigger.When` joins the exported enums.
- The earlier specs (`.scratch/skill-behaviours/spec.md`, `.scratch/skill-timed-modifiers/spec.md`) get one line at the top naming what became Triggers (settled 12).

## The new case

**A third Branch in Fireball's Fork 1, "Placeholder: where a ball ends, Melee Skills swing all round for 3 s"** (`points 1`, `raise fireball`, `branch fireball 1 3`). Its own Modifier carries one Trigger: when the ball ends, give the existing Timed Modifier "Placeholder: Melee Skills swing all round" (filter Melee, Sweep +240, lasts 3 s) to the Character that threw it. It changes how Fireball is used: it becomes the opener of a melee rush, thrown into a crowd and followed in, with the swing timed to the ball's end rather than to the throw. The Sweep is the number tied to that change, as with Teleport's Branch 3. The old wiring couldn't express it: a ball's end could only burst, through its tag.

## Tests

- Every existing test for Burst and Timed Modifiers passes, with its Hits and Modifiers carrying Triggers where they carried tags or fields.
- `Snapshot.triggers()` lists only the applied Modifiers' Triggers for that moment, in list order.
- Two Triggers that burst at one moment burst once; two that give both give.
- A ball's end gives its Trigger's Timed Modifier to its thrower; a ball whose thrower is gone gives nothing and still ends.
- A Burst's kill fires the kill Triggers that give, not those that burst.
- The Fireball Branch: after a ball ends, the Attack's Sweep is 360; not before it ends.
- The content check: a Trigger that does nothing, an empty Trigger, an activation Trigger that bursts, and a give that lasts 0 s are problems.
- `tools/play_check.sh` prints the same six checksums as on `master`.

## Done when

- In the sandbox, with Fireball's Branch 3 chosen, a ball thrown at the zombies ends, and for 3 s the Attack swings a full white ring.
- Every Burst and Timed Modifier placeholder plays as before (the tests, and `tools/play_check.sh`).
- `tools/check.sh` passes.

## Settled by Claude in the autonomous run

The developer asked for this run to settle every edge case without asking. Each is the simplest rule that fits the existing specs and ADRs; overrule any of them later.

1. **Several Triggers at one moment: one Burst, every give.** The tags were a set, so two Modifiers adding `Burst at end` burst once; keeping that keeps play unchanged (ADR 0003 counts entries for numbers, but a Burst isn't a number). Gives go in list order (the Character's Modifiers, its Timed Modifiers, then Synergies, then Supports, then Branches); giving the same Timed Modifier twice just starts its time over, so order changes nothing a player sees. The Burst comes before the gives, as the kill did before.
2. **An activation can't burst.** It has no Hit (see "What stays"); the content check names it. A "burst where you stand when you activate" is Teleport's departure, which exists.
3. **Who is given: the Hit's dealer**, the Character that activated. At an activation that is the Skill's Character, as before. A dealer that has been freed (an Enemy that sank while its ball flew) or is dead is given nothing (`Character.give()` already refuses the dead), and the rest of the moment still happens.
4. **A Trigger's effect can't start a Burst.** Nothing a Burst's landing sets off bursts: a Burst's kill fires its kill Triggers' gives, not their Bursts. That is the old "a Burst's kills don't burst", now one check in `Trigger.fire()` instead of in `Character`. A give fires nothing at once; the Timed Modifier it gives fires its own Triggers only from the next activation made with it (Timed Modifiers, settled 13). So nothing chains.
5. **A Support taken out while its ball flies still fires**: the ball's Snapshot applied it (ADR 0004), as `Burst at end` and `after_kill` did.
6. **Order of the two Teleport moments**: departure, then landing, as before; each its own Burst.
7. **Where a ball's end gives, and when**: at the same moment and place as its Burst, once per ball, so a Projectile count of 3 gives three times (each starting the time over: the same as once).
8. **The Console `modifier` listing**: unchanged. A Modifier's `why` line no longer says "adds Burst at end", since that was a tag change; its title says what it does ("Placeholder: the ball bursts where it ends"). A line per Trigger would repeat the title; out of scope, as a Trigger's HUD text is.
9. **`Trigger.When` names**: `ACTIVATION`, `KILL`, `END` (a projectile's end), `DEPARTURE`, `LANDING` (a movement Skill's). In prose: "when it activates", "on a kill", "where its ball ends", "where it starts", "where it lands".
10. **Trigger is the glossary word.** The glossary kept "trigger" free for "a Skill set off by another event" (Activate, _Avoid_). That is a Trigger whose "do" would be activating a Skill, so the word fits; Activate's note now points at Trigger.
11. **A Trigger that does nothing** (no burst, no give) is a content problem, as an empty effect is.
12. **The rename search**: `Burst at end`, `Burst on kill`, `Burst on landing`, `Burst on departure`, `BURST_AT_END`, `BURST_ON_KILL`, `BURST_ON_LANDING`, `BURST_ON_DEPARTURE`, `after_activation`, `after_kill` are searched across code, tests, tools and docs, and gone from each but the earlier specs. Those are the records of their steps: they keep their words, with one line at the top saying what became Triggers. The proof-Modifier names the Console takes (`burst-at-end`, `burst-on-kill`, `after-kill`) are placeholders' names, not tags, and stay, so `tools/play_check.sh` and the screenshots' commands keep working.
13. **The new case is a Branch, not a Support**, so the Branch rule decides it; it sits third in Fireball's Fork 1, which caps nothing.

## Out of scope

- Trigger chains (a Trigger firing on what another Trigger did), beyond settled 4.
- Conditions ("on a kill, if Health is low"), chances, cooldowns on Triggers.
- A data-driven effect language: the two dos are fields, not a list of effect kinds.
- New moments ("when this Skill's Hit lands", "when the Character is hit"): each is one more `When` and one call in its place, the day a Branch needs it.
- A "do" that activates a Skill (settled 10).
- A Burst at an activation (settled 2).
- Showing Triggers on the HUD or the Skill page.

## Glossary entries

- **Trigger** (new).
- **Activate**: _Avoid_ points at Trigger.
- **Modifier**: carries Triggers.
- **Timed Modifier**: given by a Trigger.
- **Burst**: where a Skill bursts is its Triggers', not its tags'.
