# Carrot Rain

Status: built, after [Carrot Patch](../carrot-patch/spec.md). Settled with the developer on
24 December 2026, from the same playground and three looks shown in the game. Every number is a placeholder.

The Carrotmancer's fifth Skill: carrots fall out of the sky onto a spot.

## Settled by the developer

1. It leaves no carrots by itself; a Node can add that later.
2. **It uses no Super carrots by itself.** A Node of its own switches that on, and then a Super carrot makes the
   zone wider.
3. Its look is the darts: carrots that fall point down, fast.

## Numbers, from the playground

- Cooldown 14 s, Range 7. The zone has a radius of 1.5.
- Six carrots fall, the first after 0.45 s and the last about 0.9 s later. Each deals 25 Damage to every Enemy
  within 0.9 of where it lands, with a small Knockback and a Stagger of 0.15 s.
- With that Node, a Super carrot gives the zone 0.75 more radius, and six more carrots (Claude's numbers): with the same six a
  wider zone would hit each Enemy in it less often.

The zone's radius, how many carrots fall and how far each hits are numbers of the Skill, so Nodes and Supports
can change them.

## Edge cases, Claude's choices

The developer can change any of these.

- **Super carrots**: with the Node for it, it spends one, as the other Skills do. Without, it leaves them alone
  and its Skill slot gets no yellow ring.
- **Aiming** is Carrot Patch's: a tap goes on the Enemy Auto-aim picks, a drag picks the spot, and the ring is
  as big as the zone, with the Super carrot counted if it spends one.
- **The zone stays where it was aimed.** Enemies can walk out of it: that is what the Patch is for.
- **Walls**: a carrot whose place is off open ground lands nearer the middle, on the first open ground there. It
  hits only who is in sight of where it lands.
- **Each carrot is a Hit of its own**, so one Enemy can take several. Only the last freezes the world.
- **Where they land** is spread evenly over the zone, with some chance in it, so no part of it is left out.
- **The rain goes on** when the player's Character dies. A Level change ends it.
- **Skill tags**: Spell and Damaging. It has no Skill tree yet.
- It starts in **no Skill slot**, as all five are taken. The player puts it in one in the Skill drawer.

## How a Node switches Super carrots on

No such Node is built: Carrot Rain has no Skill tree yet. To add one, give a point of the Node a Modifier with
`switches_on_super_carrot` on. What the Super carrot does stays on the Skill (`super_carrot` in
`carrot_rain.tscn`), so the Node repeats no numbers. Any Skill can work this way: turn on
`needs_node_for_super_carrot` in its scene.

## How it fits the code

The rain is one node in the world that holds the activation's Hit and lands it once per carrot. The
prints are Codex's, from its built-in imagegen, with their [prompts](prompts.md).
