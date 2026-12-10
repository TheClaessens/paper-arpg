# Six new Skills

Status: built, awaiting the developer's review. All eight steps are built, as PRs 77 to 85, and joined in one more PR, `claude/new-skills-all`, so the nine Skills can be played together; nothing is merged. Settled: the developer accepted the six Skills and every default below on 2026-12-10 (see "Who decided what"). Where what was built differs from what is written, the place says both.

Six Skills on top of Attack, Fireball and Teleport, two under each of three headings: warrior, mage, necromancer. Each is built as its own step, cheapest first. The code facts below were checked against `master` at `6b53097`.

## Who decided what

**Settled by the developer** (design session, 2026-12-09 and 2026-12-10):

1. **Six Skills**, two per heading, built one at a time.
2. **"Warrior, mage, necromancer" are headings in this spec only.** No glossary entry, no Skill tag, nothing the player picks. A tag is added the day a Support or a Synergy filters by it.
3. **None of the six needs Enemies to hit back.** No shield, heal or taunt. "Enemies hit back" is a later step of its own.
4. **The player has all nine Skills from the start**, as they have the three today. The Skill bar stays at five Skill slots. Earning a Skill is a later step.
5. **For this session Claude proposes the Skills**, with Diablo 2 as inspiration. This sets the README's AI column aside for this spec only, by the developer's word.

**Proposed by Claude and accepted by the developer** (2026-12-10): everything under "The six Skills", "Settled questions" and "Build steps". Every name and number is a placeholder for the developer to set. The mechanics borrow from Diablo 2 (a leap, a war cry, a nova, a chaining bolt, a fan of teeth, a raised servant); no name, look or text is taken from it.

## What the game has today that matters here

- **Only the player activates Skills.** The zombie's Skills node is empty, and `Player` is the only caller of `Skill.try_activate()`. Nothing damages the player in play.
- **Nothing heals the player in play.** `Health.heal()` is called only by the `heal` Console command. A Health cost is spent for the rest of the Level.
- **Enemies notice only the player.** `Aggro` masks the `player` physics layer alone.
- **A swing, a projectile, a Burst, a Landing spot, a Timed Modifier and a Health cost all exist** and read their numbers from the Snapshot.
- **The Spot Aim mode exists and no Skill uses it** (`skills/aim_modes/spot.tres`; the aim marker already draws a spot).
- **`Projectile` is still Fireball's**: `fireball.gd` preloads its ball scene, and `projectile.gd` says it becomes a shared piece "with the second projectile Skill".
- **A dead Enemy is freed once its Standee has sunk**, so there is no corpse to act on.
- **The Skill drawer is one row with no scrolling** (`ui/skill_bar_view.gd`). Whether ten Skill tiles fit was not checked.

## The six Skills

Each table gives the Skill as its scene would set it. Sockets are 2 on every one, as on the three today. Each has one Fork that opens at Skill level 2, with two placeholder Branches, each judged by the Branch test (glossary, Branch).

### Mage: Spark

A small bolt that flies fast and chains through a Pack. Where Fireball is one heavy throw every 4 s, Spark is held down: many light Hits that find their own next Enemy.

| | |
|---|---|
| Tags | Spell, Projectile, Damaging |
| Aim mode | Steer (goes off as the thumb lands, repeats while held) |
| Cooldown / Range / Damage | 0.6 s / 8 / 8 |
| Knockback / Stagger | 0 / 0.05 s |
| Projectile speed / count / Chain | 16 / 1 / 2 |
| Needs | The projectile as a shared piece (see step 1). Its own ball scene, drawn from `kenney_particle-pack` (`spark_*`). |
| Icon, colour | `icon_star`, violet |

Fork at Skill level 2:

| Branch (placeholder) | Made of | Branch test |
|---|---|---|
| Three bolts | own: +2 Projectile count, −2 Chain | Passes: a fan that sprays what is in front, where the single bolt hunts through a Pack. |
| Long chain | own: +3 Chain, 100% more Cooldown | Passes: half as many bolts, each worth lining a Pack up for. |

### Necromancer: Shards

A short, wide fan of five bone shards. At arm's length all five land on one Enemy; at its Range they spread over a Pack. Where Fireball is far and narrow, Shards is near and wide.

| | |
|---|---|
| Tags | Spell, Projectile, Damaging |
| Aim mode | Line |
| Cooldown / Range / Damage | 1.5 s / 4 / 10 |
| Knockback / Stagger | 0.2 / 0.05 s |
| Projectile speed / count / Chain | 14 / 5 / 0 |
| Health cost | 0 (question 1) |
| Needs | Nothing new after Spark: data, and a ball scene from `kenney_particle-pack` (`trace_*` or `scratch_*`). Built: the ball is a hand-drawn splinter, `standin_art/shards_shard.svg`, bone-white with a teal edge, because the pack's soft glows read as teal leaves under the paper shader. |
| Icon, colour | `icon_arrow`, teal |

Five shards fan 15° apart (`Throw.FAN_ANGLE`), 60° in all. Each ball keeps its own list of Hurtboxes hit, so several shards of one activation can land on the same Enemy: that is what makes it strong up close.

Fork at Skill level 2:

| Branch (placeholder) | Made of | Branch test |
|---|---|---|
| Ring of shards | own: +19 Projectile count | Passes: 24 shards go all round, so the player walks into the middle of a Pack to activate it. |
| One spear | own: −4 Projectile count, adds Pierce, 150% more Range, 100% more Damage | Passes: one long shard through two Enemies, aimed down a corridor. |

### Warrior: War cry

Gives its own Character a Timed Modifier: for 6 s, Melee Skills have 50% reduced Cooldown and 30% more Damage. It lands no Hit, the first Skill that doesn't. The player activates it before walking into a Pack.

| | |
|---|---|
| Tags | none (question 3) |
| Aim mode | Around |
| Cooldown | 12 s |
| Damage, Knockback, Stagger | 0 |
| Needs | A Skill script of a few lines: an `@export var gives: Modifier` and `character.give(gives)` in `_activate()`. The Timed Modifier is an ordinary Modifier file with `lasts = 6`. |
| Icon, colour | `icon_sound`, pink |

With the Attack's Cooldown at 0.4 s, the swing repeats every 0.2 s while it lasts: seen at once. Built with a cue nothing above asks for: a pink ring spreads from the Character as it cries, and a thin one stays under its feet while the cry lasts, blinking in its last 1.5 s.

Fork at Skill level 2. A Branch's own Modifier can carry an activation Trigger that gives a second Timed Modifier, which works today:

| Branch (placeholder) | Made of | Branch test |
|---|---|---|
| Swing all round | own: activation Trigger, gives "Melee Skills swing all round" (the existing `placeholder_swing_all_round.tres`; built as its own copy that lasts 6 s, as the cry does, since the file lasts 3 s for Teleport) | Passes: for 6 s the Attack needs no aiming, so the player stands inside the Pack. |
| Restless | own: activation Trigger, gives "Movement Skills have 75% less Cooldown" for 6 s (less, not reduced: on Leap, Melee too, it multiplies with the cry's 50% reduced instead of adding up past the shortest Cooldown; changed at step 5) | Passes: the cry opens a window of Teleports and Leaps in a row. |

### Mage: Nova

A ring around the Character that pushes every Enemy near it away and staggers it. It is what the mage does when Enemies have closed in, to make room for a throw.

| | |
|---|---|
| Tags | Spell |
| Aim mode | Around |
| Cooldown / Damage | 5 s / 12 |
| Burst radius | 3.5 |
| Knockback / Stagger | 2.0 / 0.5 s |
| Needs | A Skill script of a few lines that calls `Burst.land()` around its Character. A glossary change: a Skill can burst by itself, not only by a Trigger (see "Glossary"). |
| Icon, colour | `icon_burst`, blue |

Built: its ring is drawn in Nova's blue (`Skill.colour()`), not white, as is Leap's in red; Bursts that Triggers set off stay white. It is a Burst, so it reaches only what is in sight, a Modifier that widens Bursts widens it, and nothing it kills bursts. It is not Damaging: its Hit lands only through a Burst (question 4).

Fork at Skill level 2:

| Branch (placeholder) | Made of | Branch test |
|---|---|---|
| Shove | own: 150% more Knockback, 100% less Damage | Passes: no Damage at all, a tool to throw a Pack back and then throw at it. Built: a Hit with no Damage doesn't flash the Enemy (glossary, Hit feedback); it still freezes the world and shakes the screen. |
| Finisher | own: kill Trigger, gives "Spells have 50% reduced Cooldown" for 3 s | Passes: the player saves Nova for Enemies it will kill. A kill Trigger still gives when the kill is a Burst's (`Trigger.fire()`). Built: Teleport is a Spell, so Finisher shortens it too; an Ally's kill is Raise's Hit, so it gives nothing Nova's Finisher gives. |

### Warrior: Leap

Puts its Character on a spot the player aims, up to its Range, and bursts there. Where Teleport is a short hop along Facing every 0.5 s, Leap is aimed at a spot, hits where it lands and takes 5 s to come back. The README's step 1 already lists "Leap Abilities".

| | |
|---|---|
| Tags | Movement, Melee |
| Aim mode | Spot (its first Skill) |
| Cooldown / Range / Damage | 5 s / 6 / 25 |
| Burst radius | 2.0 |
| Knockback / Stagger | 1.0 / 0.3 s |
| Needs | A Skill script like Teleport's: `LandingSpot.find()`, then the departure and landing Triggers, then `Burst.land()` on the Landing spot. Its own animation. Whether it takes time in the air is question 2. |
| Icon, colour | `icon_arrow_curved`, red |

Built: the Character lands at once (question 2); its Standee arcs onto the spot over 0.2 s and the Burst lands on the Landing spot as the Standee comes down, not at activation. Its departure Triggers fire at once; its landing Triggers give as it comes down but don't burst, Leap's own Burst being the one there. The aim marker shows the real Landing spot, as wide as the Burst. Melee is there so the War cry's Timed Modifier shortens Leap's Cooldown too. A Support that bursts on landing also fits it; by the glossary a Skill bursts once at one place, so the two don't add up.

Fork at Skill level 2:

| Branch (placeholder) | Made of | Branch test |
|---|---|---|
| Kick off | own: departure Trigger, bursts where it started | Passes: Leap out of a Pack hits it, so it becomes the way out. |
| Long leap | own: 100% more Range, 50% less Burst radius | Passes: a way across a room more than a Hit. |

### Necromancer: Raise

Puts an **Ally** on a spot the player aims: a raised zombie that walks to the nearest Enemy and hits it, again and again. This is the expensive one, and three of the build steps are its own.

| | |
|---|---|
| Tags | Spell, Damaging |
| Aim mode | Spot |
| Cooldown / Range / Damage | 8 s / 6 / 12 (built; first written 8 s / 5 / 8) |
| Knockback / Stagger | 0.2 / 0.05 s |
| Ally cooldown (new number) | 0.8 s between an Ally's Hits (built; first written 1.0 s) |
| Needs | The Ally (below). |
| Icon, colour | `icon_skull`, green |

The rules, each written so the smallest thing is built:

1. **An Ally is a Character of the player's Faction.** `Faction.hostile_mask()` already makes Enemies hostile to it.
2. **An Ally doesn't activate a Skill. It lands the Hit of the activation that made it**, from that activation's Snapshot, as a ball in flight does. So:
   - Raise's Damage, Knockback and Stagger are the Ally's, and a Support in Raise's Socket changes the Ally.
   - The Hit's dealer is the player's Character, so an Ally's kill earns Experience and can leave a Drop with no new rule.
   - A Support taken out later doesn't change an Ally already raised.
3. **It walks to the nearest living Enemy within 8 units of itself, in sight.** Within reach it lands its Hit on that Enemy once every Ally cooldown. With no Enemy, it walks to the player and stops 2 units away.
4. **One Ally at a time.** Activating Raise again makes the one before sink, and puts the new one down.
5. **An Ally stays until it is replaced or the Level changes.** It has Health, as every Character does, but nothing lowers it yet.
6. **Enemies don't notice an Ally** and don't walk around it differently from one another. It never blocks the player's walking.
7. **Its Hit doesn't freeze the world**, as a projectile's doesn't.
8. **It looks like the zombie, with a ring on the ground under it in Raise's Skill colour** (question 6).

Its Fork was left open here, to be designed once an Ally had been played with (question 7). The orchestrator designed it while the developer was away, after step 7, and step 8 built two of its three candidates, chosen by simulating all three against the sandbox's Pack:

Fork at Skill level 2:

| Branch | Made of | Branch test |
|---|---|---|
| Slam down | own: landing Trigger, bursts where the Ally rises; 50% reduced Cooldown | Passes: the player re-raises it into each new Pack as an aimed blow, where the plain Ally is put down once and left. Re-raised every 4 s it cleared the Pack in 12.5 s against the plain Ally's 21. |
| Bursting kills | own: kill Trigger, an Enemy the Ally kills bursts | Passes: the player puts the Ally in the middle of a Pack and herds Enemies to it, so one kill spills over the rest. It cleared the Pack in 15.5 s from one raise. Both Branches' Bursts are drawn white, not Raise's green: they come from Triggers, and the glossary draws a Burst in a Skill colour only when the Skill bursts by itself. |

Not built: **Brute** (100% more Damage and Ally cooldown, much more Knockback and Stagger). It cleared the Pack in 24 s, close to the plain Ally's way of wearing Enemies down, so it failed the Branch test against the other two.

The numbers were tuned in step 8 so an Ally is worth a Skill slot beside Fireball and the Attack: 12 Damage every 0.8 s is 15 Damage a second against the Attack's 25, a zombie in about 4 s, and Range 6 matches the Aggro radius, so the player can raise an Ally into a Pack's edge without drawing it.

## Settled questions

Each was open with a default; the developer accepted every default. Numbered as they were while open. Three still end in a later decision: the design passes of 6 and 8, and Raise's Fork (7).

| # | Question | Settled as |
|---|---|---|
| 1 | Does Shards cost Health? It would suit a necromancer and is built already. | No. Nothing heals the player in play, so a cost is only ever spent. Add it with the first healing. |
| 2 | Is Leap in the air for a moment, or does it land at once as Teleport does? | At once, with an animation that drops the Standee onto the spot. Time in the air needs a state in which the player can't act and passes over Enemies: a step of its own, after Leap is felt. |
| 3 | New Skill tags: Lightning for Spark, Frost for Nova, a tag for War cry? | None. No Modifier filters by them yet. War cry has no tags, so only Supports without a filter fit it. |
| 4 | Is Nova's ring a Burst, or its own Hit like an all-round swing? | A Burst: in sight only, sized by Burst radius, its kills don't burst. The same for Leap's landing. Neither Skill is Damaging. |
| 5 | Spark on Steer, as the Attack, or on Line, as Fireball? | Steer. It makes Spark a second Skill worth the Main slot. |
| 6 | How is an Ally told from an Enemy zombie? | The zombie Standee and a ground ring in Raise's Skill colour. The other art in the repo is the Robot and three people from `kenney_toon-characters`. Settled in a design pass at the Ally's step. |
| 7 | Raise's Fork and Branches. | Designed by the orchestrator after the Ally step, while the developer was away: Slam down and Bursting kills, built in step 8 (see Raise). |
| 8 | Six Skill colours. Nine must be told apart at Skill slot size, and from the Indigo System buttons and the purple Level badge. | Spark violet, Shards teal, War cry pink, Nova blue, Leap red, Raise green. Teal, red and green are in the Theme already. Exact tones are settled in a design pass on a frame with all nine slots, before step 1. |
| 9 | Icons. | The `kenney_mobile-controls` icons named in each table. Branch icons are stand-ins in `standin_art/`, as today's are. |
| 10 | How many Allies, and for how long? | One, until replaced or the Level changes. |
| 11 | Does the Skill bar start differently? | No: the Attack in the Main slot and Teleport in Slot 2, as today. New Skills start in no slot. |
| 12 | The names Spark, Shards, War cry, Nova, Leap, Raise. | Placeholders. The developer names them. |
| 13 | Does the Skill drawer hold ten Skill tiles? | No: step 1 found that the fifth tile was already under the page button. The drawer got a step of its own, `.scratch/skill-drawer/spec.md`: two rows of five, with the page button out of the drawer. |

## Build steps

Cheapest first. Each is one branch off `master` and one PR, and starts only when the developer says so. Each Skill's step adds its scene to `characters/player/player.tscn`, its Skill colour to `ui/theme/sticker.tres`, its Branch Modifiers under `skills/<skill>/branches/`, its tests, and its glossary changes.

| # | Step | What is new | Depends on |
|---|---|---|---|
| 1 | **Spark** | `Projectile` moves to `skills/projectile/` with the names of its numbers. The Skill script that throws it is shared, with the ball scene as an `@export`: Fireball and Spark are two scenes of it. Spark's ball scene. Glossary: Aim mode's Steer no longer names only the Attack. | questions 5, 8, 13 |
| 2 | **Shards** | Data only: a scene, a ball scene, two Branch files. | 1 |
| 3 | **War cry** | One short Skill script, two Modifier files that last. | - |
| 4 | **Nova** | One short Skill script. Glossary: Burst. | question 4 |
| 5 | **Leap** | One Skill script, its animation. Glossary: Aim mode's Spot, Burst. | 4, question 2 |
| 6 | **Chasing, shared** | The path-following in `enemy.gd` moves into a component that is told its target. No change in play. | - |
| 7 | **The Ally** | `characters/ally/`: a Character of the player's Faction that picks the nearest Enemy, chases it with step 6's component and follows the player otherwise. Put down by a Console command, landing a fixed Hit. Its look gets a design pass. | 6, question 6 |
| 8 | **Raise** | The Skill that puts the Ally down with its own Snapshot's Hit, the Ally cooldown number, one Ally at a time. Glossary: Hit. | 7, questions 7, 10 |

**Build Spark first.** It needs no new rule and no glossary term, and its one refactor is the one `projectile.gd` already asks for.

## Glossary

**Added to `GLOSSARY.md` with this spec** (a word, not yet built):

**Ally**:
A Character of the player's Faction that a Skill put in the world. It walks to the nearest Enemy and lands, again and again, the Hit of the activation that made it; with no Enemy near, it follows the player.
_Avoid_: Minion, pet, summon, companion

- **Enemy**: "hostile to the player and their allies" becomes "hostile to the player and their Allies".
- **Faction**: "A pet the player summons would be of the player's Faction." becomes "An Ally is of the player's Faction."

**Changed on the branch of the step that builds it:**

- **Aim mode** (step 1): "Steer: the Attack goes off as the thumb lands" becomes "Steer: the Skill, such as the Attack, goes off as the thumb lands". (Step 5): "Spot: a drag aims a spot and the lift activates the Skill there, such as Leap."
- **Burst** (step 4): "A Skill bursts where its Triggers say" becomes "A Skill bursts where it says itself, as Nova does around its Character, and where its Triggers say". The last sentence of **Trigger**, "An activation doesn't burst: its Hit is the Skill's own", becomes "An activation Trigger doesn't burst".
- **Hit** (step 8) gains: "An Ally lands it again each time it strikes."
- **Movement** (step 5): "such as Teleport" becomes "such as Teleport and Leap".

## Out of scope

- Enemies that hit back, and anything that needs it: shields, heals, taunts, an Ally that takes Damage.
- A curse or anything else put on an Enemy that changes what happens to it.
- Corpses, and Skills that act on them.
- Something that stays in the world and hits again and again other than the Ally.
- Classes, sets or any grouping of Skills the player sees.
- Earning a Skill, more Skill slots, and saving.
- Supports written for the new Skills, and balance: every number is a placeholder.
