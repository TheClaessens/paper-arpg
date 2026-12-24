# Sprout

Status: needs-info. The base skill is settled with the developer, 24 December 2026, from a clickable prototype.
Its look comes next, then the open edge cases below, then the code.

The Carrotmancer's third Skill. The Character grows a living carrot out of the ground, and it fights along for a
few seconds. With a Super carrot it is a bigger one.

## Settled by the developer

1. Its name is Sprout.
2. Casting it makes a small ally that fights with the Character. Casting it with a Super carrot makes a bigger one.
3. It doesn't live long, which adds pressure to keep finding carrots.
4. The prototype is what they had in mind, the Super carrot's part too.
5. Changes of behaviour, such as from headbutting to throwing, belong in Nodes, not in the base Skill.
6. Its art comes before its code.

## The prototype's settings, played by the developer with no objection

| | Small | Big, with a Super carrot |
|---|---|---|
| Attack | Runs to one Enemy and headbutts it, and stays on it until it is dead | Jumps and slams every Enemy near it |
| Damage | 15 | 25 to each |
| Time between attacks | 0.8 s | 1.6 s |
| Reach | 0.95 | 1.8 around it |
| Speed | 3.5 | 3 |
| Health | 120 | 240 |

- **Its life** is 10 s, shown as one bar with its Health: it loses a tenth of its Health a second, and a Hit takes
  more away. Its five leaves fall off one by one as it goes.
- **One at a time.** Casting again replaces the one that is there. The Cooldown is 12 s.
- **Picking up a left-behind carrot** while it lives gives it 3 s more, never past a full life.
- **Enemies go for whoever is closest**, the Character or the Sprout. While the Character is underground, they go for
  the Sprout.
- **A tap** grows it 1.6 toward the nearest Enemy. **A drag** picks the spot, up to 5 away.
- With no Enemy near, it walks with the Character.
- The Super carrot goes to the next Skill activated, as with every Skill.
- Carrots come from what Carrot Throw leaves behind. None grow around the Level.

Every number is a placeholder.

## Node ideas, not part of the base Skill

1. **Ranged Sprouts** (the developer's): Sprouts deal ranged Damage, and now and then leave a carrot behind where they
   hit an Enemy. It is a second source of left-behind carrots, one that doesn't need Carrot Throw's first Node.

## What the code has, and what is new

- An ally is a Character of the player's Faction, so its Skills hit Enemies and theirs hit it. Health, the Health bar,
  Stagger, Chase and the Standee work for it as they are.
- Its attack is a Skill of its own under its Skills node, so a Node can swap the headbutt for a throw without
  touching what walks it.
- New: what walks it and picks its target, as `Enemy` does this for the player only.
- New: Enemies that can chase something other than the player. Today Aggro sees the player alone, once.
- New: its kills counting as the player's, for Experience, Drops and kill Triggers. Today they go to the Hit's dealer.

## Open edge cases, to settle before the code

- What the Sprout's Damage takes from the player's Modifiers and Supports, and whether it is fixed as it is cast.
- What happens to it at a Level change and at the Character's death. Proposed: it is gone.
- Whether a Sprout draws Aggro from Enemies that have not noticed the player. Proposed: only once it hits them or
  they are near it.
- Whether Popping carrot's Burst does anything to it. Proposed: nothing.
- Its glossary entry, and whether the ally in general gets a term.
