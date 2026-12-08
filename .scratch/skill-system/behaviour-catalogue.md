# Behaviour catalogue for Forks and Sockets (concept C)

Status: a menu for the developer to choose from. Every row is a **placeholder**: the wording describes the effect, the numbers are only there to show its scale, and the names, numbers and flavour are the developer's to write. Projectile count and Chain are already in the concept and are not repeated here.

**How to read it.**
- **Where** follows the settled rule. A Branch reshapes one Skill: its Aim mode, its Synergies, its triggers, its own numbers. A Support adds something that makes sense on any Skill with the tag in brackets.
- **Shows on** names the test Skills it fits: A = Attack, F = Fireball, T = Teleport. An arrow (T→F) is a hand-off: the first Skill's Branch changes the second Skill, while the first is slotted on the Skill bar.
- **Cost** is what it takes to build:
  - (1) works today: number changes and tag changes on numbers and tags the Skills already have.
  - (2) the Pierce pattern: one new number or tag, plus a few lines in the Skill (or in Hit, where noted).
  - (3) a new shared piece, named.

Every row assumes the concept's base is built first. That base is each Skill's own list of Modifiers (its chosen Branches and socketed Supports), and a Synergy Branch putting its Modifier on the Character's list while its Skill is slotted.

## (1) Works today

| # | Placeholder idea | Where | Shows on |
|---|---|---|---|
| 1 | Heavy: 50% more Damage, 50% more Cooldown. | Support (any) | A, F |
| 2 | Flurry: 40% less Damage, 50% less Cooldown. | Support (any) | A, F, T |
| 3 | Burst in hand: Projectile speed −100%, so the ball ends where it starts (see Projectile speed), with 80% more Damage. Needs one check: does a ball that ends at once land its Hit on what it starts inside? | Branch | F |
| 4 | Lance: 60% more Range, 70% less Sweep: a narrow, long thrust. | Branch | A |
| 5 | Shove: 200% more Knockback and Stagger, 30% less Damage. | Support (any) | A, F |
| 6 | Crossover: Attack gains the Spell tag, so Spell Supports and Spell Modifiers on gear now fit it. | Branch | A |
| 7 | Synergy, numbers: while Teleport is slotted, Spells have 20% increased Damage. | Branch | T→F |
| 8 | Synergy, tags: while Fireball is slotted, Attacks gain the Fire tag, so Fire Modifiers reach the Attack. | Branch | F→A |

## (2) The Pierce pattern

| # | Placeholder idea | Where | Shows on | New number or tag |
|---|---|---|---|---|
| 9 | Split: on its first Hit, the ball becomes two smaller balls flying off at angles. | Support (Projectile) | F | tag |
| 10 | Return: at the end of its Range the ball flies back to the Character, and can hit again. | Support (Projectile) | F | tag |
| 11 | Wall bounce: the ball bounces off walls instead of ending, up to N times. | Support (Projectile) | F | number |
| 12 | Growing ball: Damage and size rise with the distance flown. | Branch | F | number |
| 13 | Close quarters: more Damage the nearer the Enemy hit is to the Character. | Support (any) | A, F | number, read in Hit |
| 14 | Pull: Knockback draws Enemies toward the Character instead of pushing. | Support (any) | A, F | tag, read in Hit |
| 15 | Back-swing: the Attack swings out and back, landing a second Hit. | Branch | A | number |
| 16 | Lunge: the Attack carries the Character forward before it swings (Landing spot rules). | Branch | A | number |
| 17 | Cutting line: Teleport lands a Hit on every Enemy along its line (Teleport already has a Damage number). | Branch | T | tag |
| 18 | Recall: activating Teleport again within 2 s puts the Character back where it started, free. | Branch | T | number |
| 19 | Leech: Hits heal the Character that dealt them by a share of their Damage. Health already heals. | Support (any) | A, F | number, read in Hit |

## (3) New shared pieces

| # | Placeholder idea | Where | Shows on | Piece(s) |
|---|---|---|---|---|
| 20 | Explode: where the ball ends (Hit, wall or Range), it bursts. | Support (Projectile) | F | Burst |
| 21 | Kill burst: an Enemy the Skill's Hit kills bursts for part of the Damage. | Support (any) | A, F | Burst |
| 22 | Arrival blast: Teleport bursts where it lands. | Branch | T | Burst |
| 23 | Ground slam: the Attack hits all round the Character instead of a Sweep. | Branch | A | Burst, Aim mode from a Branch |
| 24 | Burning trail: the ball leaves a strip of fire along its flight. | Branch | F | Ground effect |
| 25 | Departure patch: Teleport leaves a patch where it started that hurts Enemies who follow. | Branch | T | Ground effect |
| 26 | Burn: Hits leave a burn that deals Damage over time. | Support (Fire) | F (A with #8) | Effect on an Enemy |
| 27 | Mark: Enemies hit by the Attack take 30% more Damage from the player's other Skills for 4 s. | Branch | A→F | Effect on an Enemy |
| 28 | Consume: Fireball's Hit on a burning Enemy ends the burn and bursts it. | Branch | F | Effect on an Enemy, Burst |
| 29 | Landing shot: Teleport's landing sets off Fireball at the nearest Enemy (Auto-aim), while Fireball is slotted. | Branch | T→F | Trigger |
| 30 | Echo: the activation happens again 0.5 s later, with the same Snapshot and Aim, at 50% less Damage. | Support (any) | A, F, T | Trigger |
| 31 | Afterglow: for 3 s after Teleport lands, Spells have 50% more Damage. | Branch | T→F | Timed Modifier |
| 32 | Momentum: each kill gives every Skill 10% reduced Cooldown for 3 s, stacking up to 5 times. | Support (any) | A, F | Timed Modifier |
| 33 | Aimed landing: Teleport is aimed by Spot: a drag chooses where to land. | Branch | T | Aim mode from a Branch |
| 34 | Ring: Fireball goes off Around the Character, its balls spread evenly all round. | Branch | F | Aim mode from a Branch (and Projectile count) |
| 35 | Charge-up: hold the slot to grow the ball, lift to throw; Damage rises with how long it was held. | Branch | F | Aim mode from a Branch, plus a new Aim mode |
| 36 | Stored jumps: Teleport stores 3 activations, and its Cooldown refills one at a time. | Branch | T | Charges |
| 37 | Turret: Fireball sets down a thing on a spot that throws Fireball at nearby Enemies for 6 s. | Branch | F | Left-behind Character (and Aim mode from a Branch) |
| 38 | Decoy: Teleport leaves a stand-in where it started that draws Aggro for 3 s. | Branch | T | Left-behind Character |

## (4) Paid for with Health or another resource

**This group needs a cost concept, and the glossary rules one out today.** The glossary's entry for Cooldown says it is the only thing that limits how often a Skill is activated, and the game has no mana or other resource. None of these rows can be built until the developer decides what a cost is and changes that entry.

| # | Placeholder idea | Where | Shows on | Needs |
|---|---|---|---|---|
| 39 | Health skip: a Skill still cooling down can be activated anyway by paying 10% of maximum Health, which starts its Cooldown again. | Support (any) | A, F, T | Cost concept |
| 40 | Health for strength: each activation costs 5% of Health and has 60% more Damage. | Support (any) | A, F | Cost concept |
| 41 | Health instead of a wait: Teleport's Cooldown drops to the shortest Cooldown, and each activation costs Health. | Branch | T | Cost concept |
| 42 | Build and spend: Attack's Hits fill a gauge, and a full gauge makes the next Fireball much larger. | Branch | A→F | Cost concept, and a resource the Character keeps |

**Three ways a cost could sit with Cooldown as it is:**

1. **A cost that buys strength, never activations** (#40). Cooldown stays the only limit on how often a Skill is activated, so the Cooldown entry stands unchanged. The glossary only gains a word for the cost. This is the smallest change of the three.
2. **A cost that skips a Cooldown** (#39). The Cooldown still runs, and paying lets the player skip the rest of it. The Cooldown entry would then say "the only thing that limits activations, unless Health is paid to skip it". Every Skill keeps a Cooldown, and the shortest Cooldown still caps it, so even a held slot stays at most 10 activations a second.
3. **A cost that replaces the Cooldown on one Skill** (#41, #42). Health or a built-up resource limits that Skill instead. This rewrites the rule: Cooldown is no longer the only limit, and the HUD needs a second way to show "not ready".

Whichever is chosen, the developer must also decide whether paying Health can kill the Character, or stops at 1.

## The shared pieces, and what each one buys

Counted from the rows above. A row that needs two pieces counts for both.

| Shared piece | What it is | Ideas it unlocks |
|---|---|---|
| **Burst** | One Hit landed on every hostile Hurtbox within a Radius of a point (a new number). | 5 (#20–23, #28) |
| **Aim mode from a Branch** | A Branch names an Aim mode that replaces the Skill's own, read before activation as `Skill.number(name, modifiers)` is. | 5 (#23, #33–35, #37) |
| **Cost concept** | What paying for an activation means. It changes the Cooldown entry, except under way 1 above. | 4 (#39–42) |
| **Effect on an Enemy** | Something a Hit leaves on an Enemy for a time, carrying the Snapshot: a burn, a mark. | 3 (#26–28) |
| **Ground effect** | Something left on the floor for a time that lands Hits from one Snapshot again and again. | 2 (#24, #25) |
| **Trigger** | An event that activates a Skill without a Skill slot. Its rules (whose Cooldown applies, whether a triggered activation can trigger another, Aim) must be settled first. | 2 (#29, #30) |
| **Timed Modifier** | A Modifier added to the Character's list for a time. | 2 (#31, #32) |
| **Left-behind Character** | A Character of the player's Faction with no Controls, left in the world for a time. | 2 (#37, #38) |
| **Charges** | A Skill stores several activations, and its Cooldown refills them one at a time. The Cooldown entry needs one more line. | 1 (#36) |
| **A new Aim mode (hold to charge)** | Holding the slot charges the Skill, and the lift activates it. | 1 (#35) |

**What buys the most:** Burst and Aim mode from a Branch each open five ideas, and together they open the "make it explode" and "change how it's aimed" families the developer asked for. Effect on an Enemy comes next, and it is the piece that lets Skills hand effects to each other through the Enemy (#27, #28). The Pierce-pattern group (#9–19) needs no shared piece at all. It is the cheapest source of real behaviour.
