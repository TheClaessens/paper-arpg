# The Carrotmancer

Status: needs-info. A draft: nothing is built. The two questions under "Open questions" are the
developer's to answer, and everything under "Proposed defaults" holds unless the developer changes it.

The game's first class, its first Skill, Carrot Throw, with a Skill tree of three Nodes, and its
class resource, the Super carrot. Code facts were checked against `master` at `c42c26e`.

## Who decided what

**Settled by the developer** (24 December 2026):

1. The first class is the Carrotmancer. It wields, uses and casts carrot-themed Skills.
2. Its first Skill is Carrot Throw: it throws a carrot to an Enemy. It has its own Skill tree.
3. Two Nodes start the tree, on separate branches. One gives Carrot Throw an increased Cooldown and
   leaves a carrot behind near the Enemy. The other increases the Damage of thrown carrots.
4. A third Node comes after the left-behind one: picking up a carrot gives a Super carrot charge.
5. Super carrots are the class's own resource, and each Skill uses them in its own way. Carrot Throw
   spends one to throw a bigger carrot that deals more Damage.
6. Artwork is pending, so existing assets stand in.

The developer called the Node ideas "something like", so their wording and numbers can still move.
**Everything else here is Claude's proposal.** Every number is a placeholder for the developer to
set, and the names and texts the player reads are the developer's to write.

## The tree

```text
             ┌── A1 Leaves a carrot behind ──── A2 Picking one up gives a Super carrot
Carrot Throw ┤
             └── B1 Increased Damage
```

| Node | Highest Rank | Each point |
|---|---|---|
| A1 | 1 | 50% increased Cooldown, and a carrot that hits leaves a carrot behind |
| A2 | 1 | Picking up a carrot gives 1 Super carrot |
| B1 | 3 | 20% increased Damage |

The glossary says a tree holds more Ranks than its Skill ever has points (19 today). This one holds
5, so a player can take all of it until more Nodes are written.

## Carrot Throw

A scene of the existing `Throw` script, as Fireball is.

| | |
|---|---|
| Skill tags | Spell, Projectile, Damaging |
| Aim mode | Line, as Fireball |
| Cooldown / Range / Damage | 1.5 s / 8 / 15 (Fireball: 4 s / 10 / 20; a zombie has 50 Health) |
| Knockback / Stagger | 0.2 / 0.05 s |
| Projectile speed / count / Chain | 12 / 1 / 0 |
| Projectile size (new number) | 1 |

## Open questions

**1. What does picking up a carrot do before A2 is taken?** As described, A1 alone lengthens the
Cooldown and leaves a carrot that does nothing, so the first point on that branch makes the Skill
worse.

- **a. It ends Carrot Throw's Cooldown (recommended).** The longer Cooldown and the carrot answer each
  other: throw, run in, grab it, throw again. A2 then adds the Super carrot on top.
- b. It heals a little. It would be the first healing in play.
- c. Nothing. A1 is only the price of A2.

**2. Can the player get Super carrots without A2?** As described, A2 is the only source, so a player
on the Damage branch never sees the class's own resource.

- **a. A2 is the only source for now (recommended).** It is what was described, and later Skills can
  bring sources of their own.
- b. The class has a small source of its own, such as one per so many kills, and A2 is a faster one.

## Proposed defaults

**The carrot left behind**

1. Only a thrown carrot that hit an Enemy leaves one. A miss leaves none.
2. It lies 0.8 units back along the flight from the last Enemy hit, so it is beside the Enemy and on
   ground the throw crossed, never in a wall.
3. A killing Hit leaves one too. With Projectile count above 1, each thrown carrot that hit leaves
   its own. With Pierce or Chain, a thrown carrot leaves one, when it ends.
4. The player picks it up by walking over it, inside a Dungeon too. Enemies ignore it.
5. It lies for 10 s and fades over the last 2. A Level change removes it.
6. A2 counts as the player has it at the pickup. Points can't change inside a Dungeon anyway.

**Super carrots**

7. The Character holds up to 3, and starts with none. At 3, a pickup is still used up but adds none.
8. Carrot Throw spends one by itself on the next activation when there is one. There is no extra
   button: every Skill slot is one thumb press.
9. One activation spends one, however many carrots it throws, and all of them are big. A refused
   activation spends none.
10. A Super carrot gives the throw 100% more Damage and 100% more Projectile size. The size is real:
    the carrot touches more, not only looks bigger.
11. A Super carrot that hits leaves an ordinary carrot behind.
12. They are kept from Level to Level and lost at death.

**The class**

13. The player's Character is a Carrotmancer. There is no class choice until there is a second one.
14. It keeps the fox Standee, the Attack and Fireball for now. Carrot Throw starts in Slot 2 and
    Fireball starts in no slot, still in the Skill drawer.

## Stand-in art

The repo has no carrot. The thrown and left-behind carrots use the flaming letter of Fireball
(`standin_art/briar/effects/flaming_letter.svg`), tinted orange. The Nodes and the Skill borrow icons
from `standin_art/`. Each picture is set on its scene or resource, never in a script, so the real art
replaces it there. The Skill colour is a new orange, `carrot_throw`, in the Theme's `SkillColour`.

## How it fits the code

- **A2, B1 and the Cooldown of A1** are ordinary Modifiers on Nodes, except for what a pickup does.
- **Leaving a carrot** is a third thing a Trigger can do, beside bursting and giving a Timed Modifier:
  leave a scene in the world, at its projectile's end. `Projectile` remembers where its Hit last
  landed. The left-behind carrot is not a Drop: a Drop is a Support for the Collection.
- **Super carrots** are a component on the player's Character that holds the count and signals a
  change. It knows no Skill.
- **What a Super carrot does belongs to the Skill.** `Skill` gains an optional Modifier for it. While
  the Character holds a charge, that Modifier joins the Skill's Snapshot, and `try_activate()` spends
  the charge. A Modifier changes numbers and tags and carries Triggers, so another Skill can answer
  a Super carrot with a Burst or a wider sweep and need no new code. A Skill without one spends none.
- **Projectile size** scales the ball's look and its touch radius. The ball scene shares its shape
  between instances, so each ball needs its own copy before it scales.

## Glossary, to add when settled

- **Class**: a kind of playable Character, with its own Skills and its own resource.
- **Carrotmancer**: the first class. It fights with carrots.
- **Super carrot**: the Carrotmancer's resource, held as charges. A Skill that uses it spends one when
  it activates, and says itself what that changes.
- **Left-behind carrot**: a carrot on the ground where a thrown one hit. Walking over it picks it up.
- **Projectile size**: how big a Skill's projectile is, in look and in touch.
- **Trigger** gains "leave something in the world".

## Build steps

Each is a branch of its own off `master` and one PR, and starts when the developer says so.

| # | Step | What the player can try |
|---|---|---|
| 1 | Carrot Throw and B1. Data, a ball scene, a Skill colour, tests. | Throw carrots and invest in Damage |
| 2 | A1: the Trigger that leaves a carrot, and the pickup (question 1) | Throw, fetch, throw again |
| 3 | A2 and Super carrots (question 2), with Projectile size and the charges on the HUD. The HUD piece gets its design pass in an artifact first. | The whole loop |

## Out of scope

Other Carrotmancer Skills, a second class, choosing a class, Sockets in this tree, final art and
balance.
