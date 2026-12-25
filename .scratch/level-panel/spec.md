# The Level panel

Status: ready-for-human. The developer asked how to make Levels themself, and said yes on 25 December 2026 to a small
panel for it in the Godot editor. What is below was settled by Claude while building; overrule it.

A Level is made in Godot's own 3D view: floor is painted with the GridMap's palette, and Enemies, props and chests
are dragged. The panel does what was slow by hand. It is a dock beside the 3D view, not a tab like the Skill tree's,
because a tab would hide the ground being painted.

## Rules

1. **Finish level** does everything the painted floor asks for: the walls, the navmesh and, where the Level has painted
   scenery, its folding. Then it saves the scene.
2. Only floor, cracked floor and stairs are read. Every other tile is a wall, and is made anew: tall where it stands
   behind the floor as the camera sees it, low where it stands in front.
3. A wall with floor on two opposite sides stands inside a Level, not around it. It stays as it was painted, such as
   the wall the Garden gate's arch stands in.
4. Water gets no wall.
5. The walls can be undone with Cmd+Z. The navmesh and the folded scenery are files, made again by the next Finish.
6. Each Level has a navmesh file of its own beside it, so finishing a copy of a Level leaves the original alone.
7. In a pieces scene, such as `garden_gate_pieces.tscn`, Finish folds the scenery.
8. **Play level** saves the open Level and starts the game in it, with the Skills the act has given by then, or all
   three when the act doesn't lead to it. It never reads or writes the player's Save.

## Not in it

Collision shapes of painted scenery, and the Exit and its ribbon, are still moved by hand.
