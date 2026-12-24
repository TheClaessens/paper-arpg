# Earning points and Supports

Status: **settled** (edge cases 1 to 16; see "Settled by Claude in the autonomous run").

> Rule 1 was replaced by points per Skill (`.scratch/skill-tree-nodes/spec.md`) and is back since 2026-12-24, with points that go into the Nodes of any Skill's tree (`.scratch/shared-points/spec.md`).

The next step of the skill system: the smallest real loop that gives the player points and Supports in play, in place of the two Console stand-ins (`points <n>`, `support <name>`), which stay as debug tools. Two rules:

1. **Character level.** A kill by the player earns **Experience**. Enough of it raises the player's **Character level** by one, and each Character level gained gives one point.
2. **Drops.** A kill by the player can leave a **Drop**: a Support lying where the killed Character stood. Walking over it puts a copy in the Collection.

This is the system only. Every number below is a placeholder for the developer to set (README, the AI column): no balance is claimed, and nothing is named beyond the existing placeholder Modifier files.

The code facts below were checked against `master` at `8b81378`.

## Settled by the developer (binding here)

- **Skill levels are bought with points from Character levels** (`.scratch/skill-system/spec.md`, "Skill levels"; glossary, Character level).
- **The Collection holds one entry per copy; nothing is ever destroyed** (skill-system spec, rule 3).
- **Changes to Skills are allowed only outside a Dungeon** (skill-system spec, rule 7; `Player.can_customise`).
- **A Hit names the Character that dealt it, and lands itself** (ADR 0004): a ball or a Burst's kill still knows who dealt it.
- **Nothing is saved to disk** (skill-system spec, "Out of scope"); this step adds no saving.

## The placeholders, in one table

| Placeholder | Value | Where to change it |
|---|---|---|
| Experience one kill earns | 1 | `CharacterLevel.experience_per_kill`, on the `CharacterLevel` node of `characters/player/player.tscn` (the script's default, in `characters/player/character_level.gd`) |
| Experience Character level *n* needs to reach *n* + 1 | 5 × *n* (5, 10, 15, …) | `CharacterLevel.experience_per_level`, same node |
| How likely one kill leaves a Drop | 0.25 | `Drops.chance`, on the `Drops` node of `characters/player/player.tscn` (default in `characters/player/drops.gd`) |
| Which Support a Drop is | any of `Player.PROOF_MODIFIERS`, each as likely | `Drops.roll()` |
| How a Drop looks | a small white disc with the Support's title over it | `props/drop.tscn` |

Each is an `@export` with a `Placeholder:` comment, so it shows in the inspector of the Player's scene.

## The rules

1. **A kill is the player's when the killing Hit's dealer is the player's Character** (`Hit.dealer`). `Character._on_hit_taken()` already knows the killing Hit; there the killed Character tells the dealer, by emitting the dealer's `killed(victim)` signal. The Player connects it in `_ready()`; an Enemy connects nothing, so a kill of the player earns nothing.
2. **Each kill of the player's earns `experience_per_kill` Experience.** Experience counts toward the next Character level; when it reaches what that one needs (`experience_per_level` × the Character level now), the Character level rises by one, that much Experience is spent, and the rest counts toward the one after. One kill can raise several Character levels.
3. **Each Character level gained adds one point** (`Player.points`), the same points `raise_skill_level()` spends.
4. **Each kill of the player's rolls once for a Drop**: with `chance`, a Drop of one Support picked from `Player.PROOF_MODIFIERS`, each as likely, lands where the killed Character stood, beside it in its Level.
5. **The player's Character walking over a Drop picks it up**: a copy of its Support goes into the Collection (`Player.supports`), and the Drop is gone. Only the player's body is seen by a Drop.
6. **The rolls come from `Drops.rolls`**, a `RandomNumberGenerator` randomized as it is made, as `Game.seeds` is; a test sets its `seed` to pin what drops. Nothing else in the game draws from it.

## What it shows

- **The pause menu** shows one more line under the Seed: `Character level 2 · Experience 3 / 10 · Points 1`, refreshed each time the menu opens. The Skill page already shows the points left.
- **A Drop** is a plain placeholder marker on the ground with its Support's title above it.
- **No level-up notice**: the existing UI has no notice or toast to reuse, and a new one would be a new widget during the UI redesign's step. The pause menu line shows the change.

## Files

- New `characters/player/character_level.gd` (`CharacterLevel`), `characters/player/drops.gd` (`Drops`), `props/drop.gd` (`Drop`) and `props/drop.tscn`.
- `characters/character.gd`: the `killed` signal, emitted on the dealer in `_on_hit_taken()`.
- `characters/player/player.gd` and `player.tscn`: the two components, `_on_killed()`, the Console help of `points` and `support`, and the refusal text of `why_not_raised()`.
- `ui/pause_menu.gd` and `pause_menu.tscn`: the Character level line.
- `GLOSSARY.md`: Experience and Drop (new); Character level and Collection reworded.
- Tests: new `tests/test_earning.gd`; `tests/test_pause_menu.gd` gets the line.

## Tests

- Experience: 4 kills leave Character level 1 with 4 Experience; the 5th raises it to 2 with 0 left and one point; leftover Experience carries over; one large gain raises several Character levels and gives a point for each.
- A kill by the player's Hit (a real Hit from the Attack, on a zombie with 1 Health) earns Experience and a point; a Hit dealt by an Enemy, or by no one, earns the player nothing.
- A Burst's kill and a ball's kill count: a Hit whose dealer is the player counts however it lands.
- Drops: with `chance` 1 and a seeded `rolls`, a kill leaves a Drop beside the killed Character with a Support from `PROOF_MODIFIERS`; with `chance` 0 it leaves none; the same seed rolls the same Supports.
- Picking up: the player's body entering a Drop adds one copy to the Collection and frees the Drop, while `can_customise` is false too; an Enemy's body is not seen.
- The pause menu shows the Character level line.
- `tools/play_check.sh` prints the same six checksums as on `master`: Drops are Areas that move nothing, and Experience changes no position.

## Done when

- In a Dungeon, killing zombies raises the Character level shown in the pause menu and its points, and some leave a marked Drop that, walked over, adds its Support to the Collection (the `socket` listing or the Skill page's Supports show it, outside a Dungeon).
- The `points` and `support` Console commands still work.
- `tools/check.sh` passes.

## Settled by Claude in the autonomous run

The developer asked for this run to settle every edge case without asking. Each is the simplest rule that fits the existing specs and ADRs; overrule any of them later.

1. **Death and restart**: Experience, Character level, points and the Collection are the player's Character's, which the game scene never frees, so they carry over, as Skills do. A Drop lies in the Level, so the restart frees it with the Level. The restarted Level's Enemies can be killed again for Experience and Drops: nothing remembers what was killed.
2. **A Level change and a new Dungeon**: the same. What the player earned stays; Drops left on the ground are gone with their Level.
3. **Nothing is saved to disk**: quitting loses all of it, as it already loses Skill levels and Sockets.
4. **A Burst's kill counts**: a Burst lands the activation's own Hit, whose dealer is the player.
5. **A ball whose Skill was changed since, or unslotted, or a Support taken out while it flies, still counts**: the Hit names its dealer (ADR 0004); the change doesn't matter.
6. **A kill by the player's ball after the player died counts too**: the player's Character is never freed, so it is still the dealer. The Experience, the point and the Drop are kept; the Drop is left behind if the restart comes first.
7. **No highest Character level.** Nothing caps it, and the need keeps growing by the placeholder rule.
8. **Points once every Fork is open**: they pile up unspent. `raise_skill_level()` already refuses to spend one at a Skill's highest Skill level, so no point is wasted; they wait for later Forks or Skills.
9. **Picking up inside a Dungeon is allowed**: the lock is on changing Skills, not on owning Supports.
10. **A Support found inside a Dungeon can't be socketed there**: `socket_support()` refuses while `can_customise` is false, unchanged.
11. **Duplicates**: each Drop picked up is one more copy in the Collection (skill-system rule 3: one entry per copy).
12. **Enemies killed by something other than the player** earn nothing and drop nothing. Today nothing else kills an Enemy: Enemies can't hit each other (Faction), and there are no traps. A future ally's kill would need its own rule.
13. **Only the player's Character picks up**: a Drop sees only the player's body layer. A dead player's body is on no layer (`Character._die()`), so a dead player walks over nothing.
14. **Where the Drop lands**: where the killed Character stood when its Hit killed it, beside it in the Level, made and added at the end of the physics step (a Hit can land while the physics engine is reporting, when an Area can't enter the tree). If the Level was freed by then, no Drop is made. A Drop on a spot the player stands on is picked up at once.
15. **The Console stand-ins stay** as debug tools: `points <n>` and `support <name>` still add to the same points and Collection; their help no longer calls them stand-ins. The Skill page's "No points left" refusal now says a Character level gives one.
16. **The Drop's look**: a plain white disc and a `Label3D` with its Support's title, labelled a placeholder in its scene. No prop is reused: a chest or a pot would say something about the world, which is the developer's to say.

## Out of scope

- A level-up notice, and any restyle of the pause menu or the Skill page (the next step, a redesign).
- Experience that differs per Enemy kind or rarity; Drop rules that differ per Enemy kind; Drops of anything but Supports.
- Saving, and a place between Dungeons.
- Experience or Drops from kills by allies or anything not the player.
