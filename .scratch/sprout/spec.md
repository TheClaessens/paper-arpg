# Sprout

Status: ready-for-agent. The base Skill was settled with the developer on 24 December 2026, from a clickable
prototype and then three looks.

The Carrotmancer's third Skill. The Character grows a living carrot out of the ground, and it fights along for a
few seconds. With a Super carrot it is a bigger one.

## Settled by the developer

1. Its name is Sprout.
2. Casting it makes a small Ally that fights with the Character. Casting it with a Super carrot makes a bigger one.
3. It doesn't live long, which adds pressure to keep finding carrots.
4. The prototype is what they had in mind, the Super carrot's part too.
5. Changes of behaviour, such as from headbutting to throwing, belong in Nodes, not in the base Skill.
6. Its look is the Squire, both sizes as first drawn: a bottle cap for a helmet, a blue scarf, a twine belt and dark
   paws; the big one golden, with a brown forehead plate, a cape and leaves on its shoulders.
7. Picking up a carrot does nothing for the Ally: it only does what it does for every Skill, the small heal and a
   Super carrot with the Node. (The prototype gave the Ally 3 s more.)

## The prototype's settings, played by the developer with no other objection

| | Small | Big, with a Super carrot |
|---|---|---|
| Attack | Runs to one Enemy and headbutts it, and stays on it until it is dead | Jumps and slams every Enemy near it |
| Damage | 15 | 25 to each |
| Time between attacks | 0.8 s | 1.6 s |
| Reach | 0.95 | 1.8 around it |
| Speed | 3.5 | 3 |
| Health | 120 | 240 |

- **Its Lifetime** is 10 s, shown as one bar with its Health: it loses a tenth of its Health a second, and a Hit takes
  more away. Its five leaves fall off one by one as it goes.
- **One at a time.** Casting again replaces the one that is there. The Cooldown is 12 s.
- **Enemies go for whoever is closest**, the Character or the Ally. While the Character is Underground, they go for
  the Ally.
- **A tap** grows it 1.6 toward the nearest Enemy. **A drag** picks the spot, up to 5 away.
- With no Enemy near, it walks with the Character.
- The Super carrot goes to the next Skill activated, as with every Skill.
- Carrots come from what Carrot Throw leaves behind. None grow around the Level.

Every number is a placeholder.

## Edge cases, Claude's choices

The developer can change any of these.

- **Modifiers** that apply to Sprout change the Ally as it is grown, and it keeps those numbers: its Damage, Knockback,
  Stagger, Health and Lifetime. Its own attacks take nothing more from the Character, so a Trigger on a Modifier, such
  as one that bursts on a kill, doesn't go off for the Ally's kills yet.
- **Its kills** give Experience and Drops as the Character's do.
- **It is gone** when the Character dies and at a Level change.
- **An Enemy notices it** as it notices the Character, within its Aggro radius. Once aggroed it goes for the nearer of
  the two, and changes only when the other is 0.5 nearer, so it doesn't turn back and forth.
- **An Enemy in its Wind-up** finishes it where it aimed.
- **An Enemy that went for the Ally while the Character was Underground** needs the same 0.35 s to find the Character
  again as one that stood and looked around.
- **It sees an Enemy** up to 7 away with no wall between, and leaves one more than 8 from the Character.
- **It comes up in 0.35 s**, out of a hole, and is Underground until then: nothing hits it. It grows on free floor, as
  Burrow pops up: a spot in a wall or in the void moves to the nearest floor along the line.
- **The small one's headbutt** neither pushes nor staggers: every 0.8 s, that would keep an Enemy from ever attacking.
  The big one's slam does both. Neither freezes the game, and the headbutt hardly shakes the screen.
- **The big one leaps** for 0.4 s before its slam lands, and walks nowhere meanwhile.
- **Bodies**: the Character and the Ally walk through each other. Enemies don't walk through it.
- **It uses nothing in the Level**: it doesn't set off the Exit and picks up no carrot and no Drop.
- **Popping carrot's Burst** does nothing to it.
- **It starts in Slot 4.** Its Skill tree is one of [the five trees](../five-trees/spec.md).
- **Skill tag**: Spell.

## How it looks

It shoots up out of a hole as Burrow's Character does. It has a print for standing, walking, its attack and being hit,
and the big one for its leap. Its Health bar is green. As a leaf falls it goes from the print too. It dies as every Character does. The [prompts and the sheets](art.md) are kept.

## How it fits the code

- `characters/ally/ally.gd`: `Ally`, a Character that picks its Enemy, walks and attacks by itself. Each size is a scene.
- Its attack is a Skill of its own under its Skills node (`headbutt.gd`, `slam.gd`), so a Node can swap the headbutt
  for a throw without touching what walks it.
- `skills/sprout/sprout.gd` grows it and hands it the numbers of the cast (`Ally.be_with()`).
- `Enemy` picks its target from the group of the player's Faction, once its Aggro has noticed anyone.
- The Ally hands on its `killed` signal as its Character's, which is what Experience and Drops listen to.
- `Skill.auto_aimed()` changes nothing for most Skills.
- `Standee.wear` takes parts off a print, by a wear map laid out as its sheet.

## Node ideas, not part of the base Skill

Since 24 December 2026 a Super carrot grows the big one only with the Node Big Sprout.

1. **Ranged Sprouts** (the developer's): Allies deal ranged Damage, and now and then leave a carrot behind where they
   hit an Enemy. It is a second source of Left-behind carrots, one that doesn't need Carrot Throw's first Node. *Built as Slinger.*

## Glossary

**Ally**, **Lifetime** and **Sprout** are added; Character, Carrotmancer, Aggro, Aggro radius, Chase, Underground,
Wind-up and Health bar follow.
