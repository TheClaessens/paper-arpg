# Plough, Burrow's second Node

Status: ready-for-agent. Settled with the developer on 24 December 2026, from a clickable prototype
([Burrow path Node](https://claude.ai/artifact/5tyoWRZQVEkPKPAJhwmAH1)): "Burrow looks great".

## Settled by the developer

1. As it burrows, it damages the Enemies in its path and briefly pushes them to the side.

## The prototype's settings, agreed

2. Damage 15, as a Carrot Throw deals.
3. **Path width** 1: it reaches 1 to each side of its path, and as far around its two holes.
4. Each Enemy is hit once, as it passes, not all at once at the end.
5. It pushes each Enemy 1 straight away from the path, to the side the Enemy is on. The Stagger is 0.3 s.
6. A wall stops the push. It also protects an Enemy behind it, and one against a wall it tunnels under.
7. While it is aimed, a strip on the ground shows the path and how far it reaches.
8. It is a branch of its own beside [Popping carrot](popping-carrot.md): either, or both.

## Claude's choices

- One Rank. Its name, "Plough", its text and all numbers are placeholders.
- Path width is a number of Burrow, 0 without the Node, so gear or another Node can widen the path later. The Hit's
  Damage is Burrow's Damage, so whatever raises Damage raises it.
- **With both Nodes, each Hit keeps its own Damage:** 15 in the path, 30 for the carrot. What a Node of Burrow's tree
  changes for one of the two Hits is left out of the other. Gear and Supports change both.
  The Skill page shows them as Path Damage and Burst Damage, and so for Knockback and Stagger.
- The Hit doesn't freeze the game: it can land several times in 0.3 s. It shakes the screen a little and throws dirt
  the way each Enemy goes.
- An early end, such as death or a Level change, hits no one further on.
- The Landing spot stays as it was: an Enemy that stands on it still holds the Character short of it.
