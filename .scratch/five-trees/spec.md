# Five Skill trees that open with a choice

Status: ready-for-agent. The developer agreed to the trees and both rules on 24 December 2026, from a
[picture of all five](https://claude.ai/artifact/XjC7RL9JqPBPAUKbjx9cj4). Every name and number is a first guess.

It replaces the trees of [the Carrotmancer](../carrotmancer/spec.md), its [Travel nodes](../carrotmancer/travel-nodes.md)
and [Burrow](../burrow/spec.md), and gives Sprout, Carrot Patch and Carrot Rain their first ones.

## Settled by the developer

1. The first Nodes of every Skill tree are a choice between effects that change how the Skill plays, never a small bonus.
2. No Skill uses Super carrots by itself. Each Skill that can has a Node that switches it on.
3. Both opening Nodes can be taken, the second for another point.
4. Picking up a carrot gives a Super carrot as soon as one of the player's Skills can spend it. There is no Node
   that only generates them.

## The shape of a tree

- Two **opening** Nodes, one point each.
- A **Super** Node after either of them, which switches Super carrots on for the Skill.
- **Travel nodes** behind each opening, two points each, then one more **big** Node.

So an opening takes Character level 2, the Super Node level 3 and the last big Node level 4.

## The trees

### Carrot Throw

| Node | After | What it does |
|---|---|---|
| Leftover carrot | the Skill | 50% increased Cooldown. A carrot that hits leaves one behind |
| Rapid carrots | the Skill | 60% less Cooldown, 40% less Damage: every 0.6 s for 9 |
| Super throw | either | A Super carrot throws a carrot twice as big, for twice the Damage |
| Nimble paws, Sharper carrots (Travel) | Leftover carrot | 5% reduced Cooldown; 8% increased Damage |
| Bunch | either of those | 2 more carrots in a fan, 40% less Damage each. Each one that hits leaves its own |
| Long arm, Fast carrots (Travel) | Rapid carrots | 8% increased Range; 10% increased Projectile speed |
| Skewer | either of those | 1 more Pierce |

### Burrow

| Node | After | What it does |
|---|---|---|
| Popping carrot | the Skill | Popping up always bursts for 30. Every carrot the Burst reaches bursts too |
| Plough | the Skill | Hits everyone in the path for 15 and pushes them aside |
| Quick paws, Long tunnel (Travel) | Popping carrot; Plough | 5% reduced Cooldown; 8% increased Range |
| Harvest | either opening | Collects every carrot it tunnels under. With Popping carrot they burst instead |
| Trapdoor | Quick paws | The first hole stays open 4 s. The first Enemy on it is stuck for 2 s |
| Second tunnel | Long tunnel | 2 s to burrow once more before the Cooldown |

Burrow uses no Super carrots.

### Sprout

| Node | After | What it does |
|---|---|---|
| Slinger | the Skill | It throws small carrots from a distance. 1 Hit in 4 leaves a carrot behind |
| Bodyguard | the Skill | Enemies near it go for it first. Twice the Health, 15 s, half the Damage |
| Big Sprout | either | A Super carrot grows the big one. With Slinger it throws big carrots that burst |
| Green paws (Travel), Twins | Slinger | 5% reduced Cooldown; two at once, each with 30% less Health and Damage |
| Thick skin (Travel), Last crunch | Bodyguard | 8% more Health; it bursts for 40 as it dies |

### Carrot Patch

| Node | After | What it does |
|---|---|---|
| Garden | the Skill | Three carrots grow on the bed, to pick up |
| Grabbing roots | the Skill | An Enemy that steps on the bed is held for 1.5 s, once per bed |
| Golden bed | either | A Super carrot makes the slow 75% |
| Deep soil (Travel), Ripe | Garden | 10% increased Patch duration; each carrot still on the bed as it ends bursts for 20 |
| Wide bed (Travel), Nettles | Grabbing roots | 8% increased Patch radius; 8 Damage a second on the bed |

### Carrot Rain

| Node | After | What it does |
|---|---|---|
| Planted rain | the Skill | Two of the carrots that fall stay, to pick up |
| The big one | the Skill | One giant carrot in place of six, after 1 s: 120 Damage across the whole zone, and a stagger |
| Golden rain | either | A Super carrot makes the zone half as wide again and doubles the carrots: two giant ones with The big one |
| Dark clouds (Travel), Storm cloud | Planted rain | 5% reduced Cooldown; the zone follows the nearest Enemy |
| Pointy tips (Travel), Crater | The big one | 8% increased Damage; the ground slows 40% for 3 s where carrots land |

## Edge cases, Claude's choices

The developer can change any of these.

**Super carrots**

- The Skill whose Node allows it needs no Skill slot for pickups to give them: the resource is the Class's.
- Taking that Node back keeps the Super carrots held. They show until spent, or lost at death.
- Super throw and the others still spend one by themselves on the next activation, whichever Skill it is.

**Carrot Throw**

- With both openings the Cooldown is 0.9 s: the two multiply.
- Bunch's outer carrots fly 15° apart, as any fan's.

**Burrow**

- The first Burst is where the Character pops up. A carrot there bursts 0.15 s later, with its own 30, so digging up
  at one hits twice. The aim still snaps to a carrot near it.
- Popping up without a carrot heals nothing.
- Harvest takes carrots within 1 of the path. One it sets off heals and hits as any other.
- The Trapdoor catches one Enemy and then closes. The one in it can still attack who is in reach. It closes at once
  when that Enemy dies or is knocked out of it. Two Trapdoors never hold the same Enemy.
- The 2 s of Second tunnel start as the Character is up again. Then the whole Cooldown runs, from the second dive or
  from the end of the 2 s. The second burrow leaves a Trapdoor too.

**Sprout**

- The Slinger sees and follows as before, but stops up to 4.5 away and throws from there, every 0.8 s. The big one
  throws every 1.2 s and doesn't leap.
- A big carrot bursts where it ends, a miss too.
- Bodyguard draws Enemies that have noticed someone and are within 4 of it. It draws none that sleep.
- Both openings together make a tough one that throws.
- Twins stand 1.4 apart, or nearer beside a wall: never one on each side of it. One Super carrot grows two big ones. Growing again ends both.
- Last crunch bursts however the Sprout dies: killed, out of time, or making way for the next one. Its 40 is its own:
  Bodyguard and Twins don't halve it.

**Carrot Patch**

- The carrots come up one by one, 1, 2.5 and 4 s after the bed does. They heal and fade as any left-behind carrot, and
  outlive the bed.
- One whose place is in a wall comes up nearer the middle.
- Held means Slowed all the way: the Enemy can still attack who is in reach. A Knockback still moves it.
- Ripe carrots go off one after another, 0.12 s apart, also when a new bed ends the old one. They heal 5 each and give
  no Super carrot, as with Popping carrot.
- Nettles sting 0.5 s after the bed is down and then every second. A sting doesn't push or stagger, and
  doesn't go through a wall.

**Carrot Rain**

- The carrots that stay are the first two to land. They stand where they landed.
- The big one lands in the middle and hits everyone in the zone who is in sight of there. With Planted rain it breaks
  into the two that stay.
- With Golden rain the two giant ones land one after the other, 0.6 s apart.
- Under a Storm cloud the zone goes 6 a second toward the nearest Enemy in sight within 7, over
  low props. A carrot that is falling no longer
  moves. Without an Enemy near, the zone stays.
- A Crater is as wide as the carrot's Hit reached. Several on one spot don't add up.

## How it fits the code

- **Super carrots**: `Skill.can_spend_super_carrots()` says whether a point switches them on, and the Player asks it
  of every Skill at a pickup. `Trigger.When.CARROT_PICKUP` and `Trigger.super_carrots` go.
- **A Node that changes behaviour** changes a number of its Skill that is 0 without it, as Plough's Path width does:
  Sprout's Throw range and Draw radius, Carrot Patch's Carrots grown and Root time, Carrot Rain's Carrots that stay.
  The big one changes Carrots in one, which is 1. The deeper Nodes do the same: Harvest width, Trapdoor duration and hold, Second tunnel,
  Sprouts, Last crunch Damage, Nettle Damage, Follow speed, Crater duration and Slow.
- **Ripe** sets off its carrots as Burrow does, with a `POP_UP` Trigger.
- **A Crater** is a `Patch` with another look, which only slows.
- **Slinger** swaps the Ally's attack for a `Throw`. What Sprout's Modifiers do where a projectile ends goes on to
  that throw: leaving a carrot (Slinger), bursting (Big Sprout).
- **Popping carrot** bursts with the static `LeftBehindCarrot.burst_at()`, which a carrot set off uses too.

## Glossary

**Super carrot**, **Left-behind carrot**, **Patch**, **Sprout**, **Travel node** and **Trigger** follow. **Draw radius** is added.
