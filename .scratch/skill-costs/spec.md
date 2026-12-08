# Skill costs: Health cost

> Since `.scratch/skill-triggers/spec.md`: "Burst on kill" is a kill Trigger that bursts, no longer a Skill tag. This spec keeps the words of its step.

Status: **settled** (edge cases 1 to 10; see "Settled by Claude in the autonomous run").

The first step of Skill costs: a Skill can cost something to activate. This step builds the smallest version, a **Health cost** paid from the Character's Health. It covers the system only: the one Support it adds is a **placeholder** that proves the rule and is easy to see in the sandbox; names, numbers and flavour are the developer's to write (README, the AI column).

The code facts below were checked against `master` at `e620539`.

## Settled by the developer (binding here)

- **A Branch must change how the player uses the Skill**; a number change passes only when it is tied to such a change (glossary, Branch). The placeholder below ties its cost to taking the Cooldown away.
- **A Support adds something that makes sense on any Skill with the tag its filter names** (glossary, Support).
- **No Mana.** There is none in the game, and this step adds none: Health cost only.

## Fit with the code as it is

- **Activation is one function.** `Skill.try_activate()` (`skills/skill.gd`) refuses a Skill still on Cooldown or aimed with no direction, makes the Snapshot, starts the Snapshot's Cooldown and calls `_activate()`. Every Character's activation goes through it; the player's from `Player._on_activation_requested()` (`characters/player/player.gd`), which does nothing more when it returns false.
- **A Skill's numbers are one Dictionary.** `Skill.numbers()` lists the numbers every Skill has; a new one is one `@export`, one constant and one entry there. `Snapshot.of()` stacks Modifiers on it, and `tests/test_content.gd` then lets a Modifier file name it.
- **Health has no cost path.** `Health.damage()` (`characters/health/health.gd`) lowers Health, stops at 1 while `immortal`, and emits `died` at 0. `Health.changed` shows the Health bar. It knows nothing of Hits: Hit feedback, Stagger and Burst on kill are `Character._on_hit_taken()`'s, so calling `damage()` directly takes Health and nothing else.
- **No Enemy activates a Skill today.** `enemy.tscn`'s `Skills` node is empty and `enemy.gd` activates nothing.
- **Nothing in the UI reads a Skill's numbers.** The Skill bar asks only `is_ready()` and `cooldown_fraction()`; the Skill page shows Skill level, Forks and Sockets, no numbers.
- **The behaviour catalogue saw this coming.** `.scratch/skill-system/behaviour-catalogue.md`, group (4), lists three ways a cost could sit with Cooldown. This step is the third, a cost that stands in for the Cooldown on what it is put on (its #41), so the Cooldown entry changes; it also asks whether paying can kill or stops at 1, settled below as neither (settled 1).
- **A test stand-in Character has no Health.** `tests/test_skill.gd` gives Skills `Character.new()` kept out of the tree, whose `health` is null.

## Rules

1. **Health cost is a number of every Skill**: how much Health one activation takes from the Character that activates it. It is 0 unless the Skill's scene or Modifiers change it, and Modifiers change it like any number, so a Support or a Branch can.
2. **It is the activation's Snapshot's.** `try_activate()` makes the Snapshot first and reads the cost from it, as it reads the Cooldown.
3. **An activation whose Health cost is not below the Character's Health is refused** (settled 1): nothing happens, no Health is paid and no Cooldown starts. A cost can never kill.
4. **It is paid as the activation goes ahead**, after the Snapshot and before the Cooldown starts and the Skill does what it does (settled 6).
5. **It is plain Health loss, not a Hit** (settled 2, 3): no Hit feedback, no Stagger, no Burst on kill. The Health bar shows it, as for any change of Health.
6. **A Health cost of 0 asks nothing of Health**: such a Skill activates as before, and its Character's Health is not read.

## The data

- New number **`Health cost`**, `const HEALTH_COST := &"Health cost"` on `Skill`, `@export var health_cost := 0.0`, and one entry in `Skill.numbers()`. Default 0, so no scene changes: every Skill costs nothing until a Modifier or its scene says so.
- The cost is taken with `Health.damage()`: rule 3 keeps it from reaching 0, so `damage()`'s death and `immortal` floor never come into play for it.

## Fit with the code

- `Skill.try_activate()` gains the refusal and the payment, between making the Snapshot and starting its Cooldown.
- `docs/agents/godot-conventions.md`, "Call down, signal up": a Skill uses its Character in a fifth way, paying its Health cost from the Character's Health.

## Files

- `skills/skill.gd`: the number and the payment.
- New `skills/modifiers/placeholder_health_cost.tres`.
- `characters/player/player.gd`: one more entry in `PROOF_MODIFIERS`, `health-cost`.
- Tests: `tests/test_skill.gd` (paid, refused, 0 needs no Health, the placeholder), `tests/test_player.gd` (the usage strings and the `modifier` listing).
- `GLOSSARY.md`: Health cost; Activate and Cooldown name it.

## Placeholder

- **`health-cost` (`skills/modifiers/placeholder_health_cost.tres`), "Placeholder: Spells cost 10 Health, shortest Cooldown"**: filter Spell; Health cost +10 and Cooldown 100% More less, so the Cooldown that runs is the shortest, 0.1 s. A Spell with it is no longer held back by its Cooldown but by the player's Health: Fireball and Teleport can be pressed as fast as the player likes, each press paying 10. That is the change in how the Skill is used the Branch rule asks for, and it makes sense on any Spell (the Support rule). Taken as a Support (`support health-cost`, `socket fireball 1 health-cost`) or switched on the player for every Spell (`modifier health-cost on`).

## Tests

- A Skill with a Health cost takes it from its Character's Health on activating.
- A Skill whose Health cost is not below the Health left is refused: Health, Cooldown and the Skill untouched; at exactly the cost it is refused too.
- A Health cost of 0 activates with a stand-in Character that has no Health.
- The placeholder on Fireball: a Health cost of 10 and the shortest Cooldown.
- The cost is no Hit: the Character is not staggered and no Hit lands (the Health drops, nothing else is called).
- The Console: `modifier`'s listing and the three usage strings name `health-cost`.

## Done when

- Fireball with the placeholder socketed lowers the player's Health bar by 10 per press and can be pressed again at once; at 10 Health or less it does nothing.
- `tools/check.sh` passes.

## Settled by Claude in the autonomous run

The developer asked for this run to settle every edge case without asking. Each is the simplest rule that fits the existing specs; overrule any of them later.

1. **A cost never kills: the activation is refused unless Health is above the cost.** A Health cost equal to the Health left is refused. Paying into death would make a misclick fatal and would need a death that isn't from a Hit; refusing keeps `died` a Hit's alone.
2. **The cost is plain Health loss, not a Hit.** A Hit is what a Skill does to the Hurtboxes it reaches (glossary); the cost reaches none. So no Stagger, no Knockback, no Burst on kill, no Damaging tag needed.
3. **No Hit feedback.** No flash, squash, freeze or shake: the player paid, nothing hit them. The Health bar is the feedback.
4. **`immortal` changes nothing.** The refusal holds as for any Health: at 1 Health a Skill that costs 10 is refused. The cost never reaches 0, so `immortal`'s floor never comes into it.
5. **Enemies' Skills follow the same rule.** It lives in `Skill.try_activate()`, which every Character's activation goes through. No Enemy activates a Skill today, so there is nothing more to build.
6. **Order: Cooldown check, Snapshot, refusal, payment, Cooldown, the Skill.** A Skill on Cooldown is refused before its cost is read; a refused activation starts no Cooldown, so the player can press again the moment they have the Health. A Skill that goes ahead and then does little (a Teleport that lands where it stands) has still paid, as it has still started its Cooldown.
7. **The Skill bar and the Skill page show nothing new.** A Skill that can't be paid for looks ready, and its press does nothing, as a press on a Skill on Cooldown does nothing. Greying it out is UI work, which gets a design pass first (CLAUDE.md); it is out of scope here.
8. **A held Skill that repeats while held is asked for again each physics frame while it can't be paid**, as the Skill bar already does for any repeat; each refused ask makes a Snapshot and does nothing else. No new code to stop it.
9. **The cost reads the Snapshot like any number**, so it can't go below 0 (`Snapshot._stack()`), and a Modifier can raise or lower it, Increased and More included. Fractions are paid as they are (Health is a float).
10. **The Cooldown's shortest still holds.** The placeholder takes the Cooldown away down to the shortest Cooldown, 0.1 s: every Skill keeps one above 0 (`tests/test_content.gd`), and the cost does not replace it as the one limit every Skill has.

## Out of scope

- Mana, or any other resource to pay with.
- Showing a Skill that can't be paid for on the Skill bar or the Skill page (settled 7), and showing a Skill's Health cost anywhere.
- Costs paid over time, on Hit or per ball.
- A `tools/play_check.sh` case: every Skill's Health cost is 0, so play doesn't change.

## Glossary entries

- **Health cost** (new).
- **Activate**: pays the Snapshot's Health cost.
- **Cooldown**: no longer "the only thing that limits how often a Skill is activated"; it is the one limit every Skill has.
- **Health**: Health costs lower it too.
