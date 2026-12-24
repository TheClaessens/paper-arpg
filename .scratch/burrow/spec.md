# Burrow

Status: ready-for-agent. Settled with the developer on 24 December 2026, from a clickable prototype
([Burrow prototype](https://claude.ai/artifact/EypCsTgeczRxtogRjC8UjG)).

The Carrotmancer's second Skill. The Character digs into the ground, tunnels, and pops up somewhere else.
The motion and humour take after cartoon tunnelling; the look is the game's own.

## Settled by the developer

1. Without Nodes it is a teleport: dig in, pop up in another area. A Node that deals with carrots comes later.
2. **A tap goes in a straight line**, the full Range along Facing. **Holding and dragging aims accurately**:
   the drag picks the spot, and the lift activates it.
3. Range 6. Cooldown 4 s.
4. Underground for 0.3 s at the full Range, and less for a shorter way.
5. Nothing can hit the Character meanwhile, and it can't activate a Skill. Aggroed Enemies stop and look
   around, confused, until it pops up.
6. It goes under walls, props and Enemies, and always pops up on free floor.
7. Popping up does no Damage.
8. It starts in Slot 3.
9. Without that later Node it neither uses nor gives Super carrots.

## Edge cases, Claude's choices

The developer can change any of these.

- **Digging in takes 0.2 s and popping up 0.3 s**, as in the prototype, on top of the 0.3 s of tunnelling. The
  Character can't be hit, walk or activate anything through all three: 0.8 s at most.
- **The mouse** aims at the cursor's spot. **A controller** goes the full Range along the right stick, or else
  along Facing. Auto-aim never picks an Enemy for it: it is a Skill for getting away as much as for getting close.
- **Where it pops up** is the Landing spot, Teleport's rule from `.scratch/teleport/spec.md` (rule 4), brought
  back with its tests: a spot in a wall goes to its nearer side, one in the void to the floor's edge, one on an
  Enemy just short of it. The aim marker shows the Landing spot, not the raw aim.
- **What it passes under doesn't notice it**: it draws no Aggro, picks up no carrot and doesn't touch the Exit
  on the way. It does where it pops up. Its [first Node](popping-carrot.md) changes that for a carrot.
- **An Enemy in its Wind-up** finishes it and hits nothing.
- **After it pops up**, an Enemy needs 0.35 s to find it again.
- **Death or a Level change** ends it at once.
- **Skill tags**: Movement and Spell, as Teleport had. Its Skill tree has two Nodes, [Popping carrot](popping-carrot.md) and
  [Plough](plough.md).

## How it looks

The Standee hops, dives head first into a hole and tunnels with its ears out of a moving mound of earth, which
leaves a ridge that sinks back. It shoots up out of a second hole. Dirt flies at both. An Enemy that lost it has
a "?" over its head and turns left and right. Under a wall and over the void nothing shows.
The mound, hole, clod and icon are stand-ins made with Codex, in `standin_art/burrow/`.

## How it fits the code

- `Character.is_underground`, with `go_underground()` and `come_up()`: off every collision layer meanwhile, which
  is what "can't be hit" already means. `Skill` refuses to activate, `Player` doesn't walk and `Enemy` loses it.
- `skills/burrow/burrow.gd` moves the Character over its three phases. Digging in and popping up are one function
  each: the later Node hooks in there.
- `skills/landing_spot.gd` is back.
- `Standee.pose()` lets a movement Skill hold the card at a height and a turn.

## Glossary

**Landing spot** and **Underground** are added; Movement, Aim, Aim mode and Auto-aim follow.
