# The Carrotmancer

Status: ready-for-agent. Steps 1 to 3 are merged. The developer has seen the main defaults and objected to none, but hasn't confirmed them: everything under "Proposed defaults" holds until they change it.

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
7. Super carrots are built into the class's design and are not tied to Carrot Throw. Picking up
   carrots is what gives them.
8. The class's Skills use Super carrots by default, and there is no on/off switch. A Node of a Skill can stop
   that Skill from using them, in exchange for another benefit. Every Skill that uses them keeps room for such a
   Node, Carrot Patch and Carrot Rain too; none is built yet. *Replaced on 24 December 2026*: no Skill uses
   Super carrots by default, and a Node of each Skill switches its use of them on. Carrot Rain works that way
   ([how](../carrot-rain/spec.md)); so do the other Skills since [the rework of their trees](../five-trees/spec.md).
9. A player who invests in no Node that uses Super carrots never touches them. The class has no
   other source.
10. Without A2, picking up a carrot gives a small heal.
11. The Super carrots held show over the fox, picked from three places in a clickable prototype.
12. By default, a Super carrot makes Carrot Throw's carrot twice as big, with double the Damage.

The developer called the Node ideas "something like", so their wording and numbers can still move.
**Everything else here is Claude's proposal.** Every number is a placeholder for the developer to
set, and the names and texts the player reads are the developer's to write.

## The tree

**Replaced on 24 December 2026** by [the five trees](../five-trees/spec.md): Sharper carrots is a Travel node now, A2 is gone
and a Node, Super throw, lets Carrot Throw spend Super carrots. What follows is how it was first built.

```text
             ┌── A1 Leaves a carrot behind ──── A2 Picking one up gives a Super carrot
Carrot Throw ┤
             └── B1 Increased Damage ──────────── B2 Skewer: +1 Pierce
```

| Node | Highest Rank | Each point |
|---|---|---|
| A1 | 1 | 50% increased Cooldown, and a carrot that hits leaves a carrot behind. Picking it up heals 5 |
| A2 | 1 | Picking up a carrot gives 1 Super carrot |
| B1 | 3 | 20% increased Damage |
| B2 | 1 | +1 Pierce |

This tree holds 6 Ranks. Since 2026-12-24 its points come from one pool for every Skill
(`.scratch/shared-points/spec.md`), so what it costs is what the other trees go without.

Small Travel nodes now sit between these: [Travel nodes](travel-nodes.md) has the whole tree.

## Carrot Throw

A scene of the existing `Throw` script, as Fireball is.

| | |
|---|---|
| Skill tags | Spell, Projectile, Damaging |
| Aim mode | Line, as Fireball |
| Cooldown / Range / Damage | 1.5 s / 8 / 15 (Fireball: 4 s / 10 / 20; a zombie has 50 Health) |
| Knockback / Stagger | 0.2 / 0.05 s |
| Projectile speed / count / Pierce / Chain | 12 / 1 / 0 / 0 |
| Projectile size (new number) | 1 |

## Skewer (B2)

Settled by the developer on 24 December 2026, after a
[prototype](https://claude.ai/artifact/Y4F4hR4qr6zYCAhA4zfYsY) whose cap of 3 and landing spot they changed:

1. The Node gives +1 Pierce, so a carrot hits 2 Enemies. Pierce is a number that other sources, such as
   gear, can raise further.
2. Carrot Throw has a maximum Range that other sources can change too. It had one already: 8, a number
   Modifiers change, where a carrot that still has Pierce left ends.
3. The left-behind carrot lies behind the **first** Enemy hit, however many the carrot hits.

Shown to the developer, with no objection:

4. Every Enemy hit takes the full Damage and is pushed straight back.
5. The Node comes after Sharper carrots and has one Rank.
6. A Super carrot has the same Pierce as an ordinary one. Each of its Hits freezes the world alike.

Pierce was a Skill tag that let a projectile through one Enemy. A tag can't be had twice, so it is now a
number, as Chain is, and the tag is gone. The Support that gave the tag gives +1 Pierce.

## Picking up a carrot

A pickup always heals a little (settled 10): 5 Health of the player's 100, a placeholder. With A2 it
heals and gives a Super carrot; that it still heals then is Claude's proposal. It is the first healing
in play.

## Proposed defaults

**The carrot left behind**

1. Only a thrown carrot that hit an Enemy leaves one. A miss leaves none.
2. It lies 1 unit behind the first Enemy hit, on along the flight (settled by the developer, who first
   had it in front: an Enemy right in front of the player then healed for free). A wall or a prop in
   the way stops it, so it is never in one or past one.
3. A killing Hit leaves one too. With Projectile count above 1, each thrown carrot that hit leaves
   its own. With Pierce or Chain, a thrown carrot leaves one, when it ends.
4. The player picks it up by walking over it, inside a Dungeon too, and at full Health too, where the
   heal does nothing. Enemies ignore it. A few of its leaves flutter up as it goes, a subtle effect.
5. It lies for 10 s and fades over the last 2. A Level change removes it.
6. A2 counts as the player has it at the pickup. Points can't change inside a Dungeon anyway.

**Super carrots**

7. The Character holds up to 3, and starts with none. At 3, a pickup is still used up but adds none.
8. Carrot Throw spends one by itself on the next activation when there is one. There is no extra
   button: every Skill slot is one thumb press.
9. One activation spends one, however many carrots it throws, and all of them are big. A refused
   activation spends none.
10. A Super carrot gives the throw 100% more Damage and 100% more Projectile size. The size is real:
    the carrot touches Characters from farther, not only looks bigger. For walls and props it stays
    ordinary, or a throw along a wall would end on it at once.
    Its Hit is heavier too, as the developer asked for more "oomph": 200% more Knockback and Stagger
    (0.6 over 0.15 s), and its own Hit feedback, with a freeze of 0.1 s, twice the shake and the golden
    carrot breaking to pieces. A Hit that a Pierce, a Chain or a Burst adds to the same activation shows the same.
    All placeholders.
11. A Super carrot that hits leaves an ordinary carrot behind.
12. They are kept from Level to Level and lost at death.
13. They show over the fox only while the player's Nodes can generate them, or some are held: a row of
    three, golden for each held and dark for the rest. A Skill slot has a yellow ring while its Skill's
    next activation spends one. The Skill page's numbers leave a Super carrot out.

**The class**

14. The player's Character is a Carrotmancer. There is no class choice until there is a second one.
15. It keeps the fox Standee, the Attack and Fireball for now. Carrot Throw starts in Slot 2 and
    Fireball starts in no slot, still in the Skill drawer.

## Stand-in art

The stand-ins are made with Codex, in `standin_art/carrotmancer/`; its [README](../../standin_art/README.md)
lists those in use.
Each picture is set on its scene or resource, never in a script, so the real art
replaces it there. The Skill colour is a new orange, `carrot_throw`, in the Theme's `SkillColour`.

The first carrots were flat drawings and looked out of place. The developer picked new ones, drawn as the
fox is: flat paint, paper fibre and a brown ink line. [The prompts](art.md) say what was tried.

## How it fits the code

- **A2, B1 and the Cooldown of A1** are ordinary Modifiers on Nodes, except for what a pickup does.
- **Leaving a carrot** is a third thing a Trigger can do, beside bursting and giving a Timed Modifier:
  leave a scene in the world, at its projectile's end. `Projectile` remembers where its Hit last
  landed. The left-behind carrot is not a Drop: a Drop is a Support for the Collection.
- **Super carrots** are a component on the player's Character that holds the count and signals a
  change. It knows no Skill.
- **What a Super carrot does belongs to the Skill.** `Skill` gains an optional Modifier for it. While
  the Character holds a charge, that Modifier joins the activation's Snapshot, and `try_activate()` spends
  the charge. A Modifier changes numbers and tags and carries Triggers, so another Skill can answer
  a Super carrot with a Burst or a wider sweep and need no new code. A Skill without one spends none.
  Not built now, but left room for: a later Node that swaps a Skill's Modifier or turns it off.
- **What gives them** is a Trigger too: its moment is a carrot's pickup, and it says how many. The player's
  Character adds up those of the Nodes of all its Skills, as Super carrots belong to the Class.
- **Projectile size** scales the ball's look, and its radius where it looks for Hurtboxes.
- **The gathered pose** holds Fireball's letter in the paw (`GearBody.fireball`), so Carrot Throw doesn't
  show it while aimed, only turns toward the Aim: `Throw.gathers` says which Skill does. A pose with a carrot in the paw
  (`standin_art/carrotmancer/gather_carrot.png`) is a later step, with the rest of the Carrotmancer's look.

## Glossary

- Built with its step: **Projectile size**.
- **Class**: a kind of playable Character, with its own Skills and its own resource.
- **Carrotmancer**: the first class. It fights with carrots.
- **Super carrot**: the Carrotmancer's resource, held as charges. A Skill that uses it spends one when
  it activates, and says itself what that changes. Only Nodes that generate them give the player any.
- **Left-behind carrot**: a carrot on the ground behind the Enemy a thrown one hit. Walking over it picks it up.
- **Projectile size**: how big a Skill's projectile is, in look and in touch.
- **Trigger** gains "leave something in the world".

## Build steps

Each is a branch of its own off `master` and one PR, and starts when the developer says so.

| # | Step | What the player can try |
|---|---|---|
| 1 | Carrot Throw and B1. Data, a ball scene, a Skill colour, tests. | Throw carrots and invest in Damage |
| 2 | A1: the Trigger that leaves a carrot, and the pickup's heal | Throw, fetch, throw again |
| 3 | A2 and Super carrots, with Projectile size and the charges on the HUD. The HUD piece gets its design pass in an artifact first. | The whole loop |

## Out of scope

Other Carrotmancer Skills, a second class, choosing a class, Sockets in this tree, final art and
balance.
