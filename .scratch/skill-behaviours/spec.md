# Skill behaviours: Projectile count, Chain and Burst

> Since `.scratch/skill-triggers/spec.md`: the tags `Burst at end`, `Burst on kill`, `Burst on landing`, `Burst on departure` and the Modifier fields `after_activation`, `after_kill` are Triggers on a Modifier (`Modifier.triggers`). This spec keeps the words of its step.

Status: **all three steps settled** (edge cases 1 to 29; see "Settled edge cases").

This spec covers the first behaviour pieces for Forks and Sockets (`.scratch/skill-system/spec.md`), taken from `behaviour-catalogue.md` and `concept-c-hybrid.md` (rows 8 and 9): the cheapest ways for a Support or a Branch to change what a Skill **does**, not only its numbers. It covers the system only. Every Support and Branch named here is a **placeholder** that exists to prove a rule and to be easy to see in the sandbox; names, numbers and flavour are the developer's to write (README, the AI column). It is built in three steps, cheapest first, each on its own branch off `master`:

1. **Projectile count**: one activation sends out several balls.
2. **Chain**: after its Hit lands, a ball flies on to another Enemy, a number of times.
3. **Burst**: one Hit landed on every hostile Hurtbox within a radius of a point, where a ball ends, where a Hit kills a Character, and where Teleport lands or starts.

The code facts below were checked against `master` at `3c63fa5`.

## Settled by the developer (binding here)

- **A Branch must change how the player uses the Skill**, never only numbers (glossary, Branch). The test is a review rule, not a content check.
- **A Support adds something that makes sense on any Skill with the tag its filter names** (glossary, Support).
- This is about the system, not content: examples are plainly labelled placeholders, chosen to be easy to test by eye.
- Every edge case a rule leaves open is listed and settled with the developer before code (CLAUDE.md, working agreement).
- From the skill-system spec, still true: a Support changes only its own Skill; a Branch's own Modifier has no filter; a Synergy applies by its filter to every Skill of the Character while its Skill is slotted; each entry in the list counts (ADR 0003); numbers stack flat, then Increased, then More (ADR 0002); one activation makes one Hit, which lands itself and is never changed (ADR 0004).

## Fit with the code as it is

Checked against the files named. These hold for all three steps.

- **A Skill's numbers are one float Dictionary.** `Skill.numbers()` (`skills/skill.gd:131-132`) gives Cooldown, Range, Damage, Knockback and Stagger; `Fireball.numbers()` adds Projectile speed (`skills/fireball/fireball.gd:21-24`) and `Attack.numbers()` adds Sweep (`skills/attack/attack.gd:31-34`). A new number is one more `@export` and one more line there. `Snapshot.number()` asserts the number exists (`skills/snapshot.gd:86-88`), so the code that reads a number must only run on a Skill that has it.
- **Numbers are floats, never below 0.** `Snapshot._stack()` (`skills/snapshot.gd:68-81`) adds flat changes, then sums Increased, then multiplies each More, and floors at 0. A count (balls, chains) comes out as a float like 1.5 and must be turned into a whole number where it is read (settled 2: `Snapshot.count()`).
- **A Modifier file may only name a number some Skill has.** `tests/test_content.gd` collects every Skill's `numbers()` keys (`:28-30`) and fails a Modifier that names another (`_modifier_problems`, tested at `:91`). So a new number must be on a Skill before a placeholder file names it, and a tag must be in `SkillTag.ALL` (`skills/skill_tag.gd:20`; godot-conventions, "Saved content").
- **Pierce is the pattern to copy.** It is declared once (`skills/skill_tag.gd:12-13`), written by `skills/modifiers/pierce.tres` and by the Branch `skills/fireball/branches/placeholder_the_ball_pierces.tres`, and read in one line by the ball: `var passes_through := 1 if SkillTag.PIERCE in hit.snapshot.tags else 0` (`skills/fireball/projectile.gd:88`). It is tested in `tests/test_projectile.gd` (`:92-158`, `:197-226`), in `tests/test_snapshot.gd:263-270` and through the Console in `tests/test_player.gd:285-288`, and `tools/play_check.sh:16` has a `pierce` case. A test already imagines a Chain tag: `test_skills_that_chain_can_no_longer_pierce` (`tests/test_snapshot.gd:176-185`) adds `&"Chain"` as a test-made tag that isn't declared.
- **Fireball makes one Hit per activation and gives it to one ball.** `Fireball._activate()` (`skills/fireball/fireball.gd:27-30`) instantiates one `Projectile`, adds it with `_add_to_world()`, and launches it with `_hit(snapshot, FREEZES)`. ADR 0004 says one activation makes one Hit; several balls can all carry that same Hit without changing it, since a Hit writes nothing back (`skills/hit.gd:1-6`).
- **The ball.** `Projectile.launch(ball_hit, centre, direction, mask)` (`skills/fireball/projectile.gd:46-54`) sets a straight flight of `Range − LAUNCH_OFFSET − radius` measured from the thrower's centre, or 0 at Projectile speed 0. It ends in three places: at the end of its flight (`:65-66`), on touching a wall or prop (`:74-75`), and after its Hit lands on its last Hurtbox (`:89-90`). It keeps the Hurtboxes its Hit landed on (`_hurtboxes_hit`, `:30`, `:87`) and never lands twice on one (`:82`). A Hit that misses (a Character that died this step) doesn't count (`:84-86`). It adds `mask` to its own `collision_mask` (`:50`), so it knows the hostile layers but doesn't keep them apart from the `world` layer.
- **Hit.land() lands one Hit on many Hurtboxes, with one impact.** `Hit.land(pushes)` (`skills/hit.gd:48-60`) takes a Dictionary of Hurtbox → push direction, lands on each, and plays the impact once if any was an Enemy, freezing only if the Hit `freezes`. A Burst is exactly one such call.
- **Finding Hurtboxes in a radius already exists.** `Hurtbox.around(world, centre, reach, mask)` (`characters/hurtbox/hurtbox.gd:64-81`) finds every Hurtbox with any part within `reach`, at body height (`:69`), up to 128. `Hurtbox.nearest_to(spot, positions, reach)` (`:49-57`) picks the nearest of a list. The Attack uses `around()` the same way (`skills/attack/attack.gd:43`).
- **A kill can be seen the moment it happens.** `Character._on_hit_taken()` (`characters/character.gd:97-104`) calls `health.damage()` first; `Health.damage()` emits `died` at once (`characters/health/health.gd:31-37`), and `Character._die()` takes the Hurtbox off every layer at once (`characters/character.gd:72-79`, `:77`). So right after `take_hit()` returns true, `hurtbox.collision_layer == 0` means that Hit killed it, and a Burst landed after that skips it (`Hurtbox.take_hit()` misses at layer 0, `characters/hurtbox/hurtbox.gd:24-28`).
- **Teleport has no Damage.** `teleport.tscn` sets no `damage`, `knockback` or `stagger` (`skills/teleport/teleport.tscn:7-15`), so all three are the base's 0 (`skills/skill.gd:47-51`), and `Teleport._activate()` makes no Hit (`skills/teleport/teleport.gd:14-22`). A Burst made from Teleport's own Snapshot would take no Health and push nothing. Teleport also has **no Forks** today, and a Fork needs two or more Branches (`tests/test_content.gd:173-174`; skill-system rule 14).
- **Where Teleport lands is never on an Enemy.** `LandingSpot.find()` lands short of an Enemy it would overlap (`skills/landing_spot.gd:34`, `:90-97`), so an Enemy the player teleports at stands just past the Landing spot, inside any reasonable radius.
- **A full ring can be drawn with no new art.** The Attack's swing shader draws a wedge of a disc on a 2×2 plane scaled to the Range (`skills/attack/swing.gdshader`); at `half_sweep` = π it is a whole ring (with its 15% hole), and the Attack fades it in `SWING_FADE` 0.16 s (`skills/attack/attack.gd:10`, `:51-55`).
- **Only Skills put nodes in the world today.** godot-conventions ("Call down, signal up"): "A Skill puts a node in the world only through `Skill._add_to_world()`". A ball bursting after its Skill is gone, or a kill burst, has no Skill to ask. Step 3 needs one more line in that convention (see Step 3, Files).
- **Aiming reads one Range.** `Player._aim_for()` and Auto-aim (`characters/player/player.gd:176-214`) aim one direction for the Skill; nothing aims per ball.
- **The proof list drives the Console.** `Player.PROOF_MODIFIERS` (`characters/player/player.gd:24-28`) is what `modifier`, `support` and `socket` take. The usage strings that list its names are asserted in `tests/test_player.gd:292-293`, `:322` and `:328`, so each new placeholder there changes those four lines.

---

## Step 1: Projectile count

### Rules

1. **Projectile count is a number of a Skill that has a projectile**: how many balls one activation sends out. Fireball's is 1. It is named the same on every Skill that has a projectile, as Projectile speed is (glossary), so one Modifier can change them all. For now it is declared on Fireball, beside Projectile speed (settled 1).
2. **It is read as a count: rounded down, never below its least, which for Projectile count is 1** (settled 2). A Snapshot whose Projectile count reads 3.0 throws 3 balls; 2.9 throws 2; 1.5 throws 1; 0 throws 1. The same reading serves any later number that counts something, each with its own least.
3. **One activation, one Hit, many balls.** Every ball of an activation carries the activation's one Hit (ADR 0004), so each lands the Snapshot's full Damage, Knockback and Stagger (settled 4). **Adding balls has no price built into this rule**: a Support or Branch that adds balls carries its own less Damage in its file, if it wants one.
4. **The balls fan out around the Aim, a fixed angle apart** (settled 3): the angle between neighbours is a constant, 15° as a placeholder, not a number Modifiers change. With an odd count one ball flies along the Aim; with an even count none does, and the Aim lies between the middle two.
5. **The fan never passes a full circle** (settled 3, cap): the angle between neighbours is 15° or 360° ÷ count, whichever is smaller. Up to 24 balls the fan is 15° apart; past 24 they are spread evenly all round, so no two fly the same way.
6. **Each ball is a ball as today**: its own Range from the thrower's centre along its own direction, its own Pierce, its own walls, its own list of Hurtboxes hit.
7. **Several balls of one activation may each land on the same Enemy** (settled 5): each ball keeps its own list. An Enemy close enough to be touched by three balls takes three landings.
8. **Aiming shows one line along the Aim**, as now (settled 6). Auto-aim picks one direction, and the fan is laid round it.
9. **Changes from the next activation**, as for every Modifier: a ball in flight keeps its Snapshot (skill-system rule 7).

### The data

- New number **`Projectile count`**, declared as `const PROJECTILE_COUNT := &"Projectile count"` on `Fireball` beside `PROJECTILE_SPEED` (`skills/fireball/fireball.gd:15`), with `@export var projectile_count := 1.0` and one line in `Fireball.numbers()`. Default 1, so every file that doesn't set it throws one ball (godot-conventions, "a default is part of every file that doesn't set it": `fireball.tscn` sets none, and that is wanted).
- Modifiers change it like any number: flat (+2 Projectile count), Increased, More. Each entry counts (ADR 0003), so a Support and the same Character Modifier give +4.
- **Reading a count** is one function, so any later count reads the same way: `Snapshot.count(name, least) -> int`, the number rounded down and never below `least`. Projectile count is read with least 1.
- The fan angle is a constant in `Fireball` (`FAN_ANGLE := 15.0`, degrees), not a number Modifiers change.

### Fit with the code

- `Fireball._activate()` (`skills/fireball/fireball.gd:27-30`) becomes a loop: one `_hit()` before it, then one ball per count, each launched with its direction turned about the up axis by its place in the fan. `Projectile.launch()` needs no change: it already takes any unit `direction` on the ground.
- `Snapshot` (`skills/snapshot.gd`) gains `count()`, beside `number()` (`:86-88`).
- Nothing else reads Fireball's balls. Auto-aim and the aim marker keep aiming one direction (rule 8).

### Files

- `skills/fireball/fireball.gd`: the number, the loop, the fan constant.
- `skills/snapshot.gd`: `count()`.
- New `skills/modifiers/placeholder_projectile_count.tres`.
- `characters/player/player.gd`: one more entry in `PROOF_MODIFIERS`.
- Tests: `tests/test_projectile.gd`, `tests/test_snapshot.gd` (`count()`), `tests/test_player.gd` (the four usage strings, `:292-293`, `:322`, `:328`).
- `tools/play_check.sh`: a `fan` case.
- `GLOSSARY.md`: Projectile count.

### Placeholders

| Placeholder | Support or Branch | Made of | What the developer sees when it works |
|---|---|---|---|
| `placeholder_projectile_count.tres` (Console name `projectile-count`), titled "Placeholder: +2 Projectile count, 40% less Damage" | **Support**, filter Projectile | +2 Projectile count, 40% less Damage (More −40) | In Fireball's Socket: `tp 17 5.5`, `bar 2 Fireball`, `activate 2 1 0` throws three balls 15° apart into the pack at x 20–21.5, and each zombie a ball lands on drops by 12 instead of Fireball's 20: the price is in the file, not in the rule. (Checked with `tools/simulate.gd` when the step was built: from `tp 17 5.5` the three balls land on three zombies, PackZombie2, 3 and 5, each left at 38; so do `tp 17 5.25`, `17 5.75` and `17.5 5.5`. From farther back, `tp 14 5` to `16.5`, the pack walks toward the player while the balls fly and only one or two zombies are hit.) Switched on for the Character too (`modifier projectile-count on`), five balls fly, each dealing 7.2 (20 × 0.6 × 0.6): both entries count. |

**Why a Support:** "+2 Projectile count, less Damage" means the same thing on any Skill with the Projectile tag and changes nothing about how the Skill is aimed, so by the settled rule it is a Support, not a Branch. No Branch is needed to prove any rule of this step. (A fan Branch, catalogue #34 "Ring", needs Aim mode from a Branch and is out of scope.)

### Tests

| Test | Proves |
|---|---|
| `test_projectile_count_is_one_by_default` (`test_projectile.gd`) | The player's Fireball activated with no Modifiers leaves one ball. |
| `test_each_count_throws_that_many_balls` | Projectile count 3 in the Snapshot: three balls, all carrying the same Hit object. |
| `test_a_count_is_rounded_down_never_below_its_least` (`test_snapshot.gd`) | `Snapshot.count()` with least 1: 3.0 → 3, 2.9 → 2, 1.5 → 1, 0 → 1. With least 0: 0.9 → 0. |
| `test_the_balls_fan_around_the_aim` | Count 3 aimed along +X: one ball along +X, the other two at ±15°. Count 2: none along +X, the two at ±7.5°. |
| `test_the_fan_never_passes_a_full_circle` | Count 24: neighbours 15° apart. Count 30: neighbours 12° apart (360 ÷ 30), and no two balls share a direction. |
| `test_each_ball_lands_the_full_hit` | Projectile count 3 set in a test Modifier with no Damage change: three balls each hit their own zombie, each loses Fireball's 20. |
| `test_several_balls_can_land_on_one_enemy` | A zombie right in front of the thrower, touched by all three balls: 3 landings, 60 Damage. |
| `test_each_ball_pierces_on_its_own` | Count 2 with Pierce: each ball passes its own first Enemy. |
| `test_the_count_support_carries_its_own_price` | Fireball with the placeholder socketed: Projectile count 3, Damage 12; each of three zombies hit loses 12. |
| `test_the_count_support_stacks_with_the_same_character_modifier` (`test_sockets.gd` or `test_projectile.gd`) | Socketed and switched on: Projectile count 5, Damage 7.2. |
| `test_content.gd` | Passes unchanged: the new file names a number Fireball has. |
| Console (`test_player.gd`) | `support projectile-count`, `socket fireball 1 projectile-count`: the listing shows it; the usage lines name it. |

### Done when

- Every test above failed before its change and passes after, `tools/check.sh` passes, `/code-review` has run.
- `tools/play_check.sh swing ball pierce` prints the same lines on the branch as on `master`: nothing changes without the Support.
- In the sandbox, through the Skill page and through the Console, the placeholder shows what its table says.
- **Screenshots for the PR:** three balls in a fan in flight toward the pack; the pack's Health bars after the three balls land (12 each); five balls with the Support socketed and switched on.

---

## Step 2: Chain

### Rules

1. **Chain is a number of a Skill that has a projectile**: how many times a ball flies on to another Enemy after its Hit lands (settled 7). Fireball's is 0. Pierce stays a tag, so the two differ in kind.
2. **It is read as a count** (`Snapshot.count()`, settled 2), with a least of 0 (settled 7): 2.9 chains twice, 0.9 never.
3. **A chain starts only from a landing.** A Hurtbox the ball touches without its Hit landing (a Character killed a moment before) spends nothing, as for Pierce (glossary, Pierce).
4. **When a ball chains, it turns toward the next Enemy and flies on straight** from where it is: the nearest hostile Hurtbox to the one its Hit just landed on (settled 8), at where that Hurtbox stood when it chained, with no homing (settled 10).
5. **How far it reaches** (settled 9): the Skill's Range again, measured from where the ball is when it chains. The next Enemy must have some part within that Range, and the ball's new flight takes its front that far from there, whether or not the Enemy is still where it stood.
6. **Only Enemies in sight are candidates** (settled 13): one ray per candidate, from the ball to the candidate at the ball's height, on the `world` layer. A candidate behind a wall or a prop is skipped, so a chain is never spent on it.
7. **It never chains to a Hurtbox its Hit already landed on** (settled 11). With no candidate left within Range and in sight, the ball ends where it is, even with chains left.
8. **Pierce, Chain and the end of a ball combine in one order** (settled 12): each landing is spent on Pierce while the ball has one left, then on Chain while it has chains left; after both, the ball ends. A ball with Pierce and Chain passes through the first Enemy its Hit lands on, and chains from the next. Any landing counts, including one on an Enemy a chained ball meets on its way to the Enemy it chains to: it chains on from there.
9. **Walls still stop it.** A chained ball that meets a wall or a prop ends there, as any ball does; rule 6 only keeps it from choosing a target it can't see.
10. **With Projectile count, each ball chains on its own** (settled 12), with its own count and its own list of Hurtboxes hit; two balls may chain to the same Enemy (settled 5).
11. **A ball that can't fly never chains.** At Projectile speed 0 it ends where it starts and lands nothing (glossary, Projectile speed), so it never reaches a chain. `test_a_ball_that_cant_fly_never_chains` guards this; it passed without a code change.

### The data

- New number **`Chain`**, declared as `const CHAIN := &"Chain"` on `Fireball` beside `PROJECTILE_COUNT`, `@export var chain := 0.0`, one line in `Fireball.numbers()`. Default 0: no file changes meaning (`fireball.tscn` sets none, and that is wanted).
- Modifiers change it like any number; each entry counts.
- Read with `Snapshot.count(Fireball.CHAIN, 0)`.

### Fit with the code

- The ball reads it where it reads Pierce (`skills/fireball/projectile.gd`, `_on_area_entered`). Today: after a landing, end if the landings exceed the Pierce allowance. With Chain: if a pierce is left, fly on as today; else if a chain is left and a next Hurtbox is found, turn and restart the flight; else end. The allowance for chains is `Pierce allowance + Chain`, so the landings past Pierce are the ones spent on Chain.
- **Picking:** `Hurtbox.around(world, where the ball is, Range, mask)`, dropping those in `_hurtboxes_hit` and those out of sight, then `Hurtbox.nearest_to()` from the Hurtbox just hit (`characters/hurtbox/hurtbox.gd:49-81`). The ball needs the hostile mask on its own: today it only ORs it into `collision_mask`, so it keeps it in a field too. The sight ray asks for bodies on `LandingSpot.WORLD`, the `world` layer that stops the ball.
- **Flight:** `_flight` and `_flown` are measured from where the flight starts. A chained ball restarts them: `_flown = 0`, `_flight = Range − radius`, so its front reaches Range from where it chained. The glossary's Range entry gains a line for a chained ball (see Glossary).
- **Queries in a physics callback.** The chain is picked inside `_on_area_entered`, a physics signal, with `intersect_shape` and `intersect_ray`. With Jolt in Godot 4.7 both answer there (checked when the step was built), so the pick is not deferred.

### Files

- `skills/fireball/fireball.gd`: the number.
- `skills/fireball/projectile.gd`: the mask field, the chain branch after a landing, the pick, the restart of the flight; its header comment.
- New `skills/modifiers/placeholder_chain.tres`.
- `characters/player/player.gd`: `PROOF_MODIFIERS`.
- Tests: `tests/test_projectile.gd`, `tests/test_player.gd` (listing and usage strings, and the unknown-name lines).
- `tools/play_check.sh`: a `chain` case.
- `GLOSSARY.md`: Chain; Pierce and Range changed.

### Placeholders

| Placeholder | Support or Branch | Made of | What the developer sees when it works |
|---|---|---|---|
| `placeholder_chain.tres` (Console name `chain`), titled "Placeholder: +2 Chain" | **Support**, filter Projectile | +2 Chain | In Fireball's Socket: from `tp 14 6`, `activate 2 1 0` hits the nearest pack zombie, then the ball turns to a second zombie, then a third, then ends. With `pierce` in Socket 2, it passes through the first zombie it hits, lands on the next, and only then starts chaining: four zombies hit in all. (Checked with `tools/simulate.gd` when the step was built: from `tp 14 6` the ball lands on PackZombie5, chains to PackZombie3, then PackZombie2, each left at 30; so do `tp 14 5.75`, `14 6.25`, `13.5 6` and `15 6`. With `pierce` in Socket 2 it passes PackZombie5, lands on PackZombie4, chains to 3, then 2: four left at 30. From `tp 14 6` the pack is below the HUD's buttons; from `tp 17 5.5` the same chain of three, on PackZombie5, 3 and 4, is in frame, and the screenshots are taken there.) |

**Why a Support:** a ball flying on to more Enemies makes sense on any Projectile Skill and isn't written for one Skill, so it is a Support. No Branch is needed to prove a rule; the existing Branch "Placeholder: the ball pierces" (`fireball.tscn:16-19`) can stand in for Pierce when showing rule 8 through a Branch.

`tests/test_player.gd` uses `chain` as the example of an unknown name (`modifier chain on`, `socket fireball 1 chain`, `support chain`). Those lines take another unknown name, `bounce`, once `chain` is a proof Modifier.

### Tests

In `tests/test_projectile.gd` unless marked.

| Test | Proves |
|---|---|
| `test_without_chain_it_stops_at_the_first_enemy` | Existing `test_without_pierce_it_stops_at_the_first_enemy` still passes: Chain 0 changes nothing. |
| `test_a_chaining_ball_flies_on_to_the_nearest_enemy_not_yet_hit` | Chain 1, three zombies placed so the nearest to the first is not the nearest to the thrower: it lands on the first, then that one's nearest, then ends. |
| `test_it_chains_as_many_times_as_its_chain` | Chain 2: three landings, then it ends. |
| `test_it_never_chains_back_to_an_enemy_it_hit` | Two zombies only, Chain 3: two landings, then it ends where the second stood. |
| `test_it_ends_with_no_enemy_within_its_range` | Chain 1, the second zombie beyond its Range: one landing, then it ends. |
| `test_a_chain_is_spent_only_on_a_landing` | A zombie killed a moment before is passed through without spending a chain (copy of `test_a_ball_flies_on_past_a_zombie_its_hit_missed`). |
| `test_pierce_is_spent_before_chain` | Pierce and Chain 1 on four zombies in a line and one off to the side: through the first, lands on the second, chains to the side one, ends. |
| `test_a_chain_skips_an_enemy_out_of_sight` | The nearest zombie behind a wall, a farther one in sight: the ball chains to the one in sight, and the one behind the wall is never hit. |
| `test_a_chained_ball_flies_its_range_from_where_it_chained` | With no Enemy beyond the one it chains to, the ball ends its Range from the chain point, never farther. |
| `test_each_ball_chains_on_its_own` | Projectile count 2, Chain 1: both balls chain, and may chain to the same zombie (each ball lands on its own, settled 5). |
| `test_a_ball_that_cant_fly_never_chains` | Projectile speed 0, a zombie touching where it starts, Chain 1, a second zombie within Range: nothing hit, and it ends. Passed before any change (rule 11). |
| `test_the_chain_support_adds_two_chains` | Fireball with the placeholder socketed: Chain 2. |
| Console (`test_player.gd`) | `support chain`, `socket fireball 1 chain`; the listing shows it; the usage lines name it; unknown-name lines use `bounce`. |

### Done when

- Every test above failed before its change and passes after, `tools/check.sh` passes, `/code-review` has run.
- `tools/play_check.sh swing ball pierce fan` matches the Projectile count branch (`master` once it is merged): nothing changes without Chain.
- In the sandbox the placeholder shows what its table says, with and without `pierce` beside it.
- **Screenshots for the PR:** the ball mid-turn between two zombies (a sequence of two frames if one can't show the turn); the pack after a chain of three, with three Health bars showing.

---

## Step 3: Burst

### Rules

1. **A Burst lands a Hit on every hostile Hurtbox within its Burst radius of a point**: one `Hit.land()` call, so its impact plays once however many it reaches (`skills/hit.gd:48-60`). "Within" means any part of the Hurtbox, as for Range. **Only Hurtboxes in sight of the point** (settled 28): one ray each, from the point to the Hurtbox at body height (0.5 up), on the `world` layer, as Chain picks its next Enemy (step 2, rule 6). Walls and props a ray meets protect what is behind them. This holds for every Burst.
2. **A Burst's Hit is the activation's own Hit, landed again** (settled 14): its full Damage, Damage type, Knockback and Stagger, carrying its Snapshot. ADR 0004 stands; there is no new Damage number. A Support or Branch that wants its Burst to cost something carries its own less Damage in its file, as the Projectile count placeholder does.
3. **It pushes each Hurtbox straight away from its point** (settled 15). One at the point (closer than 0.01) is pushed along the Skill's direction: the ball's flight, Teleport's Aim, or for a kill the killing Hit's push.
4. **Its radius is one number, `Burst radius`** (settled 16): named the same on every Skill, 2 unless Modifiers change it (a placeholder).
5. **A Skill tag says where a Skill bursts, one tag per place** (settled 17; placeholder names, the developer's to rename):
   - **`Burst at end`: where a ball ends**, at every end (settled 26): after the landing that ends it, at a wall or a prop, and where its Range runs out in empty air. A ball that can't fly (Projectile speed 0) ends where it starts and bursts there, at once (settled 27); it still lands nothing itself (step 2, rule 11). With Pierce or Chain, a ball bursts once, when it finally ends: the landings it passes through or chains from are not ends. With Projectile count, each ball bursts where it ends.
   - **`Burst on kill`: where its Hit kills a Character**, centred on the Character killed. Set off where every Hit lands on a Character (settled 21), so it works for every Skill, the Attack's swing and a ball alike.
   - **`Burst on landing`: where Teleport lands**, centred on the Landing spot, after its Character is put there.
   - **`Burst on departure`: where Teleport starts**, centred on where its Character stood before it moved (settled 24).
6. **A ball's Burst skips every Hurtbox that ball's Hit landed on** (settled 18). A kill Burst skips the Character killed, which is off every layer already (`characters/character.gd:77`). A Teleport Burst skips nothing.
7. **A Burst never sets off another Burst** (settled 19): a Character killed by a Burst doesn't burst, whatever the Hit's tags.
8. **A Burst plays its own impact** (settled 22): its own screen shake, and its own hitstop when its Hit freezes (the Attack's and Teleport's do, a ball's doesn't). A hitstop that overlaps another keeps the world frozen until the last ends (`skills/hit_feedback.gd`).
9. **A Burst shows as a full white ring** of its Burst radius, flat on the ground at its point, fading as the Attack's swing does, in 0.16 s (settled 20). No new art: the swing's shader with no gap.
10. **A Burst counts for nothing else**: it doesn't spend Pierce or Chain, and what it lands on is not added to the ball's Hurtboxes hit.
11. **Tags combine as they say.** A ball with both `Burst at end` and `Burst on kill` that kills its last Enemy bursts twice where it ends: once for the kill, once for its end, and the Enemies there take both. Nothing in this step prices that.

### The data

- New number **`Burst radius`**: `const BURST_RADIUS := &"Burst radius"` on `Skill`, `@export var burst_radius := 2.0`, one more key in `Skill.numbers()` (`skills/skill.gd:131-132`), so every Skill has it and one Modifier widens every Burst. No file sets it: every Skill gets the default.
- Four new **Skill tags**, declared in `skills/skill_tag.gd` and added to `ALL`: `Burst at end`, `Burst on kill`, `Burst on landing`, `Burst on departure`. Each is a behaviour, as Pierce is. No Skill's scene has one; only Modifiers add them.
- New **Skill tag `Damaging`**: the Skill's activation lands its Hit itself, not only through a Burst (settled 29). `Burst on kill`'s Support filters by it (settled 23). The Attack's and Fireball's scenes list it; Teleport never has it, and its burst Branches don't add it, so the kill-burst Support is greyed on Teleport's page with "Damaging" as the tag it lacks.
- **`Hit` gains `mask`**: the layers of every Faction hostile to the Character that dealt it, filled by `Skill._hit()` from `hostile_mask()`, so a Burst knows what is hostile after its Skill and Character are gone. ADR 0004's consequence: "a new field on the Hit, filled where the Skill makes it". An optional fourth argument of `Hit.new()`, 0 when left out, so the tests that make a Hit for something else don't change. `Projectile.launch()` reads it instead of taking the same layers as an argument, so the hostile layers travel once.
- **Teleport gains a Fork** in `teleport.tscn`, opening at Skill level 1, with two Branches whose own Modifiers live in a new `skills/teleport/branches/`.

### Fit with the code

- **One shared piece: `skills/burst/`**, beside the other pieces in their own folders. `burst.tscn` is the ring: a `MeshInstance3D` with the swing's 2×2 plane and `skills/attack/swing.gdshader` at `half_sweep` 3.1416 (the whole disc, keeping its 15% hole), 0.04 above the ground as the swing is. Its script `burst.gd` (`class_name Burst`) has one static function, `Burst.land(hit, beside, point, along, skip)`: it puts a ring beside `beside` at `point`, scaled to the Hit's Burst radius, which fades and frees itself; asks `Hurtbox.around(world, point, radius, hit.mask)`; drops those in `skip` and those out of sight of `point` (rule 1); pushes each away from `point` (rule 3, the Attack's line, `skills/attack/attack.gd:47`); and calls `hit.land()`. Everything that bursts calls it, and nothing else.
- **The sight check is a second copy of Chain's three lines** (`skills/fireball/projectile.gd`, `_next_after()`), not a shared function: sharing would add a function and change Chain's code for a saving of two lines, a larger diff than the copy.
- **A ball's Burst at a wall** starts its rays from the ball's centre, which is outside the wall when the ball first touches it (its radius 0.2 is at least the 0.2 it moves in a physics step at Fireball's Projectile speed). With the first Modifier on Projectile speed, this falls under the sweep already listed in "Out of scope".
- **Telling a Burst's landings apart** (rule 7): `Burst` holds one static flag, true only while its `hit.land()` runs, read through `Burst.is_landing()`. Landing is synchronous: a kill inside a Burst reaches `Character._on_hit_taken()` before `hit.land()` returns, so the Character reads the flag there. That keeps "one Hit" (no second Hit marked as a Burst) and leaves `take_hit()`, `hit_taken` and their callers unchanged.
- **Where a ball ends** (`skills/fireball/projectile.gd`): its three ends (end of flight, a wall or prop, its last landing) each call one new `_end()`, which bursts if `Burst at end` is in the Snapshot, then frees the ball. `_end()` does nothing on a ball already ending, so two walls in one physics step burst once. The point is on the ground under the ball (its position less `FLIGHT_HEIGHT`), `along` its direction, `skip` its `_hurtboxes_hit`, `beside` itself.
- **Where a Hit kills** (`Character._on_hit_taken()`, `characters/character.gd:97-104`): after `health.damage()`, if Health is now 0, the Hit's Snapshot has `Burst on kill` and no Burst is landing, the Character bursts at its own position, along the killing Hit's push, beside itself. It is off every layer already, so the Burst skips it with no list.
- **Where Teleport lands and starts** (`skills/teleport/teleport.gd`): after the Character is put on the Landing spot, Teleport makes its one Hit with `_hit(snapshot)` (it freezes, as a Skill's own Hit does) and, with `Burst on departure`, bursts at `from`, then with `Burst on landing` at the Landing spot, along the Aim, beside its Character. A Teleport with neither lands its Hit nowhere, so nothing changes.
- **Convention:** godot-conventions ("Call down, signal up") gains: "A Burst puts its ring in the world itself, beside the node handed to `Burst.land()`: the ball, the Character killed, or a Skill's Character, where `Skill._add_to_world()` would put it."
- **Queries in a physics callback.** A ball's last landing and a kill by a ball happen inside `_on_area_entered`, a physics signal. `Hurtbox.around()` answers there with Jolt (step 2, "Queries in a physics callback"), and the ring is a `MeshInstance3D`, not a physics object, so adding it there is allowed.

### Files

- New `skills/burst/burst.gd`, `skills/burst/burst.tscn`.
- `skills/hit.gd`: `mask`. `skills/skill.gd`: `BURST_RADIUS`, `burst_radius`, `numbers()`, `_hit()` passes the mask.
- `skills/skill_tag.gd`: five tags (four Burst tags and `Damaging`).
- `skills/attack/attack.tscn`, `skills/fireball/fireball.tscn`: `Damaging`.
- `skills/fireball/projectile.gd`: `_end()`; its header comment.
- `characters/character.gd`: the kill burst in `_on_hit_taken()`; its header comment.
- `skills/teleport/teleport.gd`: the two bursts. `skills/teleport/teleport.tscn`: its Fork. New `skills/teleport/branches/placeholder_arrival_burst.tres`, `placeholder_departure_burst.tres`.
- New `skills/modifiers/placeholder_burst_at_end.tres`, `placeholder_burst_on_kill.tres`. `characters/player/player.gd`: `PROOF_MODIFIERS`.
- Tests: new `tests/test_burst.gd`; `tests/test_hit.gd` (the mask); `tests/test_skill_tags.gd` (the Attack's and Fireball's tags gain Damaging); `tests/test_sockets.gd` (the burst Supports' fit); `tests/test_player.gd` (listing and usage strings; `branch teleport 1 1` at `:409` no longer refused); `tests/test_skill_page.gd:293` ("Teleport has no Forks"); `tests/test_forks.gd:88`'s message ("it has no Forks" becomes "its Fork opens at 1").
- `docs/agents/godot-conventions.md`: the ring line.
- `tools/play_check.sh`: a `burst` case.
- `GLOSSARY.md`: Burst, Burst radius; Damaging; Hit and Hit feedback changed.

### Placeholders

| Placeholder | Support or Branch | Made of | What the developer sees when it works |
|---|---|---|---|
| `placeholder_burst_at_end.tres` (Console name `burst-at-end`), titled "Placeholder: the ball bursts where it ends" | **Support**, filter Projectile | adds `Burst at end` | In Fireball's Socket, from `tp 14 6`, `activate 2 1 0`: the ball hits the first pack zombie and a white ring flashes there; the zombies standing within 2 of it lose 20 too, the one hit loses it once. Thrown at empty floor, it rings where its Range ends. (Checked with a headless run when the step was built: from `tp 14 6` the ball lands on PackZombie5, which has walked out of the pack toward the player, and PackZombie, 3 and 4 beside it each lose 20 too: four left at 30; without the Support only PackZombie5 drops. From `tp 17 5.5` the ring is in frame, and the screenshot is taken there.) |
| `placeholder_burst_on_kill.tres` (Console name `burst-on-kill`), titled "Placeholder: kills burst" | **Support**, filter Damaging | adds `Burst on kill` | In the Attack's Socket, swing at a zombie until it dies (5 swings of 10 on 50 Health): a ring flashes where it falls and its neighbours within 2 lose 10. (Checked headless from `tp 19 4`, five Attacks 0.5 s apart along +x: without the Support PackZombie dies and the rest are left at 10, 10, 20 and 50; with it PackZombie's kill burst also kills PackZombie2 and 3, which don't burst, and leaves PackZombie4 at 10 and PackZombie5 at 40.) |
| Teleport, Fork 1 at Skill level 1: "Placeholder: arrival burst" | **Branch** (own Modifier) | adds `Burst on landing`; +15 Damage, +0.35 Knockback, +0.05 Stagger (settled 25; Teleport has none) | `bar 2 Teleport`, `tp 16 5`, `activate 2 1 0`: the player lands beside the pack, a ring flashes round them, and the zombies near the landing lose 15 and are pushed off. (Checked headless: from `tp 16 5` the player lands at x 20.75 and all five pack zombies drop to 35; without the Branch none does.) |
| Teleport, Fork 1: "Placeholder: departure burst" | **Branch** (own Modifier) | adds `Burst on departure`; +15 Damage, +0.35 Knockback, +0.05 Stagger | Standing in the pack, `activate 2 1 0`: a ring flashes where the player stood, the zombies round it lose 15 and are pushed off, and the player is already away. (Checked headless: from `tp 19 5.5`, `activate 2 -1 0` lands at x 14.2, and PackZombie, 2, 3 and 5 drop to 35; PackZombie4, at 21.5, is beyond the radius. A Landing spot needs the sandbox's navmesh: a Teleport in the first physics frames after `level` stays put.) |

**Why these are Supports or Branches.**
- **Burst at end is a Support:** bursting where it ends makes sense on any Projectile Skill.
- **Kills burst is a Support** (settled 23), filtered by Damaging: bursting where its Hit kills makes sense on any Skill whose Hit can kill.
- **Arrival and departure burst are Branches:** written for Teleport (each gives a Skill with no Damage a Hit) and each changes how the player uses it, in opposite ways: arrival jumps *into* a pack, departure jumps *out* of one. Each passes the Branch test, and together they make the Fork's two (skill-system rule 14).

### Tests

In `tests/test_burst.gd` unless marked.

| Test | Proves |
|---|---|
| `test_a_burst_lands_its_hit_on_every_hostile_hurtbox_in_its_radius` | Zombies at 1, 1.9 and 3 from the point, radius 2: the first two lose the Damage, the third doesn't (its body's edge is 0.3 from centre, so it is put at 3); a player-Faction Hurtbox inside is not hit. |
| `test_a_burst_doesnt_reach_behind_a_wall` | Two zombies within the radius, one behind a wall from the point and one beside it in sight: only the one in sight is hit. Also for a ball bursting at a wall: the zombie on the wall's far side within 2 is untouched. |
| `test_a_burst_pushes_away_from_its_point` | Each zombie hit is pushed along its offset from the point; one at the point along `along`. |
| `test_a_burst_plays_one_impact` | Three Enemies reached: one call to `hit.land()`, so the Hurtboxes all take it in one landing (one shake). |
| `test_burst_radius_is_a_number_of_every_skill` | Attack, Fireball and Teleport all have `Burst radius` 2; a +1 flat Modifier makes it 3. |
| `test_a_hit_carries_its_hostile_mask` (`test_hit.gd`) | `Skill._hit()` fills `mask` with `hostile_mask()`. |
| `test_a_ball_with_burst_at_end_bursts_where_it_ends` | Three cases: after its landing, at a wall, at the end of its Range on empty floor: a ring each time, and a zombie within 2 of the end loses Health. |
| `test_a_ball_without_burst_at_end_doesnt_burst` | The same throw with no tag: no ring, the zombie beside the one hit untouched. |
| `test_a_balls_burst_skips_what_its_hit_landed_on` | The zombie the ball hit loses 20, not 40 (rule 6). |
| `test_a_piercing_ball_bursts_only_where_it_finally_ends` | Pierce with Burst at end, two zombies in a line far apart: one ring, at the second. |
| `test_a_chaining_ball_bursts_only_where_it_finally_ends` | Chain 1 with Burst at end: one ring, where it ends after the chain, none at the landing it chains from. |
| `test_a_ball_that_kills_its_last_enemy_bursts_twice` | Burst at end and Burst on kill, the ball's Hit killing its last Enemy: two rings, and a neighbour takes both (rule 11). |
| `test_each_ball_bursts` | Projectile count 3 with Burst at end: three rings. |
| `test_a_ball_that_cant_fly_bursts_where_it_starts` | Projectile speed 0 with Burst at end and a zombie touching where it starts: one ring there, the zombie loses 20 once (from the Burst; the ball itself lands nothing). |
| `test_a_kill_bursts_where_the_character_died` | A Hit with `Burst on kill` that kills a zombie: its neighbour within 2 loses the Damage, one farther doesn't, and the killed one isn't hit again. |
| `test_a_hit_that_doesnt_kill_doesnt_burst` | The same Hit on a zombie it doesn't kill: no ring. |
| `test_a_bursts_kills_dont_burst` | The kill Burst kills two neighbours at once, each with a further neighbour within 2 of it: one ring, and the further ones untouched (rule 7). Then a normal kill with `Burst on kill` right after that Burst has finished bursts: a ring, so a flag left set would fail. |
| `test_teleport_bursts_where_it_lands` | Teleport with "arrival burst": zombies within 2 of the Landing spot lose 15. Without it, nothing. |
| `test_teleport_bursts_where_it_starts` | Teleport with "departure burst": zombies within 2 of where it started lose 15, one beside the Landing spot doesn't. |
| `test_the_burst_supports_fit_where_their_filters_say` (`test_sockets.gd`) | `burst-at-end` fits Fireball and not the Attack or Teleport; `burst-on-kill` fits the Attack and Fireball and not Teleport, whose page shows it greyed, lacking Damaging (settled 29). |
| `test_content.gd` | Passes: the new tags are declared, the new files name only numbers and tags that exist, Teleport's Fork has two Branches. |
| Changed: the Skill page's Teleport case (`test_skill_page.gd:293`) | Teleport's page shows its Fork and its two Branches. |
| Console (`test_player.gd`) | `support burst-at-end`, `support burst-on-kill`; the listing shows them; the usage lines name them; `branch teleport 1 1` chooses "arrival burst". |

### Done when

- Every test above failed before its change and passes after, `tools/check.sh` passes, `/code-review` has run.
- `tools/play_check.sh swing ball pierce fan chain` matches the Chain branch: nothing changes without a Burst tag.
- In the sandbox, through the Skill page and the Console, each placeholder shows what its table says.
- **Screenshots for the PR:** the ring where a ball hit the pack; the ring round the player after Teleport lands in the pack; Teleport's Skill page with its new Fork.

---

## Settled edge cases

Numbered as they were while open.

1. **Where does Projectile count live?** On Fireball, beside Projectile speed, moving to the shared projectile piece with the second projectile Skill, as `projectile.gd:11-12` already plans (rule 1). _Orchestrator's default, developer may overrule._
2. **How is a count that stacks to a fraction read?** Rounded down, never below its least; Projectile count's least is 1 (rule 2). One reading, `Snapshot.count(name, least)`, so a later count can use it; Chain's least is 0 (settled 7).
3. **How are several balls spread and aimed?** A fan with a fixed angle between neighbours, 15° as a placeholder, centred on the Aim; a constant, not a number Modifiers change (rule 4).
   - **The fan cap:** the angle between neighbours is 15° or 360° ÷ count, whichever is smaller, so the fan never passes a full circle (rule 5). _Orchestrator's default, developer may overrule._
4. **What is each ball's Damage?** The Skill's full Damage, each. A Support or Branch that adds balls carries its own less Damage in its file; the rule has no built-in price (rule 3). The placeholder Support shows it.
5. **Can one Enemy be hit by several balls of one activation?** Yes: each ball lands on its own (rule 7).
6. **What does aiming show with several balls?** One line along the Aim, as now (rule 8). _Orchestrator's default, developer may overrule._
7. **Is Chain a number or a tag?** A number, how many times the ball flies on to another Enemy; Pierce stays a tag. Read through `Snapshot.count()` with a least of 0 (step 2, rules 1 and 2).
8. **How does a chain pick its next Enemy?** The nearest hostile Hurtbox to the one just hit that this ball has not hit yet (step 2, rule 4).
9. **How far does a chain reach, and how far does the ball then fly?** The Skill's Range again, measured from where it chained, and the ball then flies that far (step 2, rule 5).
10. **Does a chaining ball home in?** No: it flies straight at where its target stood when it chained (step 2, rule 4).
11. **Can a ball chain back to an Enemy it already hit?** Never; with none in reach, the ball ends even with chains left (step 2, rule 7).
12. **How do Pierce, Chain and Projectile count combine?** Pierce first, then Chain: the ball passes through its first Enemy, and chains from the next one it hits. Projectile count makes more balls, each doing this on its own (step 2, rules 8 and 10).
13. **A chain target behind a wall?** Only Enemies in sight are candidates: the ball needs a clear line to them (one ray per candidate), so a chain is never spent on an Enemy behind a wall (step 2, rule 6).
14. **What is a Burst's Hit?** The activation's own Hit landed again: its full Damage, Damage type, Knockback and Stagger, carrying its Snapshot. ADR 0004 stands; no new Damage number. A content file may carry its own less Damage, as the Projectile count placeholder does (step 3, rule 2).
15. **Which way does a Burst push?** Away from its point; an Enemy at the point is pushed along the Skill's direction (step 3, rule 3).
16. **Is Burst radius one number named the same on every Skill?** Yes, `Burst radius`, placeholder default 2, changed by Modifiers (step 3, rule 4).
17. **How is "this Skill bursts here" declared?** A tag per place, read where that place is (step 3, rule 5; placeholder names). _Orchestrator's default, developer may overrule._
18. **Does a ball's Burst hit the Enemy the ball just hit?** No: it skips every Hurtbox that ball's Hit already landed on (step 3, rule 6).
19. **Can a Burst set off another Burst?** No: a kill by a Burst doesn't burst (step 3, rule 7).
20. **How is a Burst shown with no new art?** The Attack's swing shader as a full white ring at the radius, fading quickly (step 3, rule 9). _Orchestrator's default, developer may overrule._
21. **Where is the kill burst set off?** Where every Hit lands on a Character, `Character._on_hit_taken()`, so every Skill gets it (step 3, rule 5). _Orchestrator's default, developer may overrule._
22. **Does a Burst play its own impact?** Yes: its own shake, and a hitstop when its Skill's Hit freezes (step 3, rule 8). _Orchestrator's default, developer may overrule._
23. **Is "burst on kill" a Support or a Branch?** A Support, filtered by a new Skill tag meaning the Skill has a Hit, given to the Attack and Fireball (step 3, Placeholders). Its name and Teleport are settled 29.
24. **Teleport's Fork: at which Skill level, and with which second Branch?** Skill level 1, with "arrival burst" and "departure burst" (a Burst where Teleport starts), since "kills burst" became a Support (step 3, rule 5 and Placeholders). _Orchestrator's default, developer may overrule._
25. **What Damage, Knockback and Stagger do Teleport's Bursts give it?** +15 Damage, +0.35 Knockback, +0.05 Stagger, flat in each Branch's own Modifier: the Attack's push. Placeholder numbers. _Orchestrator's default, developer may overrule._
26. **Does a ball that ends at Range in empty air burst?** Yes: a ball bursts at every end, on its last landing, at a wall or prop, and at the end of its Range (step 3, rule 5).
27. **A ball at Projectile speed 0 with Burst at end?** It bursts where it starts. Step 2's rule that such a ball lands nothing stays true of the ball's own landing (step 3, rule 5).
28. **Does a Burst reach through walls and props?** No: a Burst hits only hostile Hurtboxes in sight of its point, one ray each on the `world` layer, as Chain picks the Enemy it chains to. Every Burst: a ball's, a kill's, Teleport's (step 3, rule 1).
29. **The "has a Hit" tag, and Teleport.** Teleport never gets it, Branch or not: it means the activation lands its Hit itself, not only through a Burst, and the burst Branches don't add it. The kill-burst Support is greyed on Teleport with the tag it lacks. Its name, `Damaging`, is a proposal for the developer (others: `Hits`, `Striking`) (step 3, The data).

## Out of scope

Listed, not designed:

- **Triggers**: a Skill set off by an event without a Skill slot (catalogue #29, #30).
- **Timed Modifiers** (#31, #32).
- **Effects left on an Enemy or the ground**: burns, marks, patches, trails (#24–#28).
- **Aim mode from a Branch**, so no ring of balls (#34) or Ground slam (#23).
- **Costs** paid in Health or another resource (#39–#42).
- **Real content**: names, numbers and flavour of every Support and Branch; the placeholders here are proofs.
- **The Skill page's look.** The page shows the new Supports and Teleport's Fork as it shows any.
- **Split, Return, Wall bounce** and the rest of the Pierce-pattern group (#9–#19) beyond these three.
- **Sweeping the ball's motion** (`projectile.gd:57-63`): needed only with the first Modifier on Projectile speed.
- **Enemies with these behaviours.**

## Glossary entries

Final text. `GLOSSARY.md` is edited on each step's branch with that step's entries.

**Projectile count** (step 1):
How many projectiles one activation of a Skill sends out, such as Fireball's balls: one unless Modifiers change it, rounded down and never below 1. A number of the Skill, named the same on every Skill that has a projectile. Every projectile of an activation carries its one Hit, with its full Damage, and they fan out around the Aim a fixed angle apart, never past a full circle.
_Avoid_: Multishot, extra projectiles, ball count

**Chain** (step 2):
A number of a Skill that has a projectile: how many times its projectile flies on to another Enemy after its Hit lands, rounded down and never below 0. It turns toward the Enemy nearest the one it just hit that its Hit hasn't landed on, in sight and within its Range of where it is, and flies straight at where that Enemy stood. With none, it ends even with chains left. A Hurtbox it touches without its Hit landing doesn't count. Pierce is spent before Chain.
_Avoid_: Bounce (a bounce is off a wall), jump, ricochet, arc

**Burst** (step 3):
One Hit landed at once on every hostile Hurtbox within a Burst radius of a point, pushing each away from it, shown as a white ring on the ground. It is the activation's own Hit, landed again. A Skill bursts where its Skill tags say, one tag per place: where its projectile ends (Burst at end), where its Hit kills a Character (Burst on kill), where a movement Skill lands (Burst on landing) or where it starts (Burst on departure). It reaches only what is in sight of its point. A projectile's Burst skips what that projectile's Hit already landed on, and a Burst's kills don't burst.
_Avoid_: Explosion, nova, area of effect, AoE, blast

**Burst radius** (step 3):
How far a Skill's Burst reaches from its point. A number of every Skill, so one Modifier widens every Burst. A Hurtbox is within it when any part of it is.
_Avoid_: Radius (alone), area, AoE size, Range (Range is how far a Skill reaches from its Character)

The four Burst tags are placeholder names, each a line in the Burst entry; if the developer prefers, each gets an entry like Pierce's.

**Damaging** (step 3):
A Skill tag for a Skill whose activation lands its Hit itself, such as the Attack and Fireball, not only through a Burst. Supports that act where a Hit lands, such as one that bursts on a kill, filter by it.
_Avoid_: Offensive, harmful, attack (the Attack is a Skill)

**Changes to existing entries:**

- **Pierce** (step 2) gains a last sentence: "A projectile that can both pierce and chain spends its Pierce first."
- **Range** (step 2) gains: "A projectile that chains reaches its Range again from where it chained." _Avoid_ is unchanged.
- **Hit** (step 1) gains: "Every projectile of an activation carries the same Hit." (Step 3, settled 14): "A Burst lands it again on what it reaches."
- **Hit feedback** (step 3, settled 22) gains: "A Burst plays its own impact, as any landing does." Otherwise unchanged: it already says a projectile's Hit doesn't freeze, which a ball's Burst follows.
- **Projectile speed**, **Snapshot**, **Skill tag**, **Modifier**, **Support**, **Branch**, **Synergy**, **Fork**: true as written. Fork's _Avoid_ already says "A projectile that splits is not a fork".
- **Activate**: its _Avoid_ keeps "trigger (kept for a Skill set off by another event)"; a Burst is not a trigger, since it is part of the activation's Hit, not a new activation.
