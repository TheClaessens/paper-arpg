# Carrot Patch

Status: ready-for-agent. Settled with the developer on 24 December 2026, from a playground with nine Skills
to try and three looks shown in the game. Every number is a placeholder.

The Carrotmancer's third Skill: a tidy bed on the ground that slows Enemies. It goes together with
[Carrot Rain](../carrot-rain/spec.md): the Patch holds Enemies where the Rain falls.

## Settled by the developer

1. Carrot Patch and Carrot Rain are built first. The other Skills of the playground may follow, see the end.
2. **It is kept simple**: a bed that slows. It grows no carrots by itself; a Node can add that later.
3. **A Super carrot makes the slow stronger**, since 24 December 2026 only with the Node Golden bed
   ([the five trees](../five-trees/spec.md)).
4. Its look is the calm one: raked earth with a few carrot tops, and a golden rim with a Super carrot.

## Numbers, from the playground

- Cooldown 10 s, Range 6. The bed has a radius of 1.8 and lies there 8 s.
- Enemies on it lose 50% of their walking speed, and 75% with a Super carrot (Claude's number).
- It deals no Damage.
- One bed at a time: a new one replaces the one before.

Its radius, how long it lies there and its slow are numbers of the Skill, so Nodes and Supports can change them.

## Edge cases, Claude's choices

The developer can change any of these.

- **Aiming**: a tap goes on the Enemy Auto-aim picks, or else the full Range along Facing. Holding and
  dragging picks the spot, as for Burrow. The aim marker's ring is as big as the bed.
- **Where it lies**: over walls is fine. An aim in a wall or off the floor goes to the nearest floor.
- **Slowed** holds for as long as any part of the Enemy's Hurtbox is on the bed. Two slows don't add up: the
  strongest counts. Only walking is slower, not attacks.
- **An Enemy that hasn't noticed the player** still doesn't: a bed draws no Aggro.
- **The bed outlives the player's Character**, but a Level change takes it away.
- **Skill tag**: Spell. Its Skill tree is one of [the five trees](../five-trees/spec.md).
- It starts in **Slot 5**, after Sprout.

## How it fits the code

- `skills/carrot_patch/carrot_patch.gd` is the Skill: it puts one `Patch` in the world. `patch.gd` is the bed:
  it reads the Snapshot and slows whoever is on it.
- `Character.slow(source, share)` takes a share of its walking speed away until the source lets go. `Movement`
  keeps the shares and walks with what the largest leaves.
- `Skill.spot_radius()` says how big the aim marker's ring is, next to `path_width()`.
- The prints are Codex's, from its built-in imagegen, with their [prompts](prompts.md).

## Glossary

**Patch** and **Slowed** are added; Carrotmancer follows.

## Ideas for later, not built

- **Uproot**: pull a giant carrot out of the ground, which throws up everyone around it.
- **Crunch**: eat a carrot for a short boost.
- **Peeler**: peels circle the Character, cut whoever is near and stop projectiles. No Enemy shoots yet.
- **Decoy**: a carrot dressed as the fox that Enemies chase and that pops. It is close to Sprout.
