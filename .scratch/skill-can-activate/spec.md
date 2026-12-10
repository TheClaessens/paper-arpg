# A Skill says whether it can activate now

Status: ready-for-agent

Candidate 3 of the architecture review on 2026-12-10, and the `can_activate()` that `.scratch/future-proofing-review/plan.md` deferred until "a second reason a Skill can't be activated". Health cost (`.scratch/skill-costs/spec.md`) is that reason.

## Today

- `Skill.try_activate()` (`skills/skill.gd`) refuses a Skill whose Cooldown still runs, and one whose Health cost is not below its Character's Health.
- Everyone who asks beforehand asks `is_ready()`, which is the Cooldown alone: `SkillBar.press()` and `SkillBar._request()` (`skills/skill_bar.gd`), and the Skill bar HUD when a thumb lands on a Skill that waits for the lift (`ui/skill_bar_hud.gd`, `_on_touch_started()`).
- So a Skill the player can't pay for is queued by the Skill bar and refused one step later, and on touch its aim starts, shows, and activates nothing on the lift.
- Only the placeholder Support (`skills/modifiers/placeholder_health_cost.tres`) has a Health cost, so only someone who sockets it sees any of this.

## What changes

1. **`Skill` gains one question: can it activate now?** True when its Cooldown has run out and its Character can pay its Health cost. The Health cost is read from the Snapshot the Skill would make now, with its Character's own list (`Character.activation_modifiers()`, which the player's adds Synergies to). A Health cost of 0 reads no Health, as today. A Skill without a Character fails an assertion, as `try_activate()` does.
2. **The rule "a cost is paid only from Health above it" is written once**, used by the question and by `try_activate()`. `try_activate()` keeps its order (`.scratch/skill-costs/spec.md`, settled 6): Cooldown, Snapshot, refusal, payment, Cooldown starts, the Skill.
3. **The three askers ask the new question**: `SkillBar.press()`, `SkillBar._request()` and the HUD's `_on_touch_started()`. Their comments say so.
4. **`is_ready()` stays, meaning only "the Cooldown has run out".** The Skill slot's drawing (`ui/skill_slot_button.gd`), `cool_down()` and `ready_again` keep using it.

## What the player sees

Nothing, without the placeholder. With it socketed and Health at or below the cost:

- A press on the Skill's slot is dropped by the Skill bar, not queued.
- On touch, a thumb landing on a Skill that waits for the lift starts no aim.
- A held slot whose Skill repeats is asked once per physics frame and not requested.

The Skill slot looks ready throughout, as it does today.

## Settled with the developer (2026-12-10)

1. Code only. The Skill slot gets no new look until real content costs Health; that look gets its design pass then.
2. The question answers yes or no, with no reason: nothing would read one. `is_ready()` is kept.
3. The player's second Snapshot after an activation (`characters/player/player.gd`, read for the Movement tag) stays. Handing the Snapshot back from `try_activate()` would change 33 test lines that assert on its true or false.

Decided by the agent, not objected to: "an Aim with no direction" stays an error inside `try_activate()` and is no part of the question; no glossary change; no caching (one Snapshot per ask).

## Tests

- `tests/test_skill.gd`, for the question: true for a Skill off Cooldown that costs nothing, with a stand-in Character that has no Health; false while its Cooldown runs; false when its Health cost is not below its Character's Health, at exactly the cost too; true again once the Health is above it; a Modifier on the Character that adds a Health cost counts.
- `tests/test_skill_bar.gd`: a press on a Skill its Character can't pay for asks for nothing; a held one that repeats asks for nothing until it can be paid.
- `tests/test_skill_bar_hud.gd`: a thumb landing on a Skill that waits for the lift and can't be paid for starts no aim.
- Every existing test passes unedited. `tools/check.sh` is green.

## Out of scope

- A "can't pay" look on the Skill slot, and showing a Health cost anywhere.
- Why a Skill can't activate, as words or as a kind.
- `try_activate()` handing back its Snapshot.
- Other limits (charges, an Enemy Skill's Range): they join the question when they exist.
