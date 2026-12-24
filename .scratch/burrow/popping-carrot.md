# Popping carrot, Burrow's first Node

Status: ready-for-agent. Settled with the developer on 24 December 2026, from a clickable prototype
([Burrow carrot Node](https://claude.ai/artifact/MVVyyDnV8hxf2aqmoE6wmK)).

**Changed on 24 December 2026**: popping up always bursts, with or without a carrot, and it is one of Burrow's two opening
Nodes ([the five trees](../five-trees/spec.md)).

## Settled by the developer

1. If Burrow ends at a left-behind carrot, that carrot no longer gives a Super carrot. It sets off a damage event
   instead.
2. The damage event is a Burst, picked from three (the others: carrots flying out, Enemies tossed up).

## Shown to the developer as the prototype's settings, with no objection

3. Burst radius 2 and Damage 30, as a Super carrot's throw deals.
4. Other left-behind carrots the Burst reaches go off too, 0.15 s later, and so on. Each lands its own Burst, so an
   Enemy between two is hit twice.
5. Popping up within 1.5 of a carrot counts as at it. An aim that ends that near snaps to the carrot, a tap's too,
   and the aim marker turns golden.
6. The carrot still heals 5, each one in a chain too.
7. The Node needs no Super carrot Node. It needs something that leaves carrots behind: Carrot Throw's first Node.

Walking over a carrot picks it up as before.

## Claude's choices

- One Rank. Its name, "Popping carrot", its text and all numbers are placeholders.
- The Node's Modifier brings the Damage (30), Knockback (0.7) and Stagger (0.25). Burrow itself has none, so it still
  does no Damage without the Node.
- The Burst is centred on the carrot, and starts as the Character begins to come up, while nothing can hit it.
- An Enemy on the carrot can hold the Character off it: within 1.5 it goes off all the same.
- The Burst needs sight, as every Burst does: a wall protects the Enemies and the carrots behind it.
  An aim doesn't snap through a wall either.
- An early end, such as death or a Level change, sets off nothing.
- **Look:** the carrot breaks to pieces, orange and low so the Characters behind it stay in sight, with a ring of juice
  on the ground whose rim is the Burst radius, and a short freeze and a bigger shake when it hits. The developer picked
  it from three directions, asking for it "a bit toned down".

## How it fits the code

- `Trigger.When.POP_UP` is the moment, with `burst`. Burrow hands its Hit to `LeftBehindCarrot.burst_at()`, which
  bursts and sets off the carrots it reaches. The carrot lives in the Level, so a
  Level change ends a chain.
- Burrow gets `skills/burrow/burrow_tree.tres`. [Plough](plough.md) is its other Node.
