# Drawing a Skill tree in the editor

Status: **ready-for-agent**. The rules below were settled by the developer on 13 December 2026, and so were the edge cases at the end.

The developer designs every Skill tree by hand: which Nodes, where they sit, how they connect, what each point adds. This step builds the tool for that inside the Godot editor. It decides nothing about any tree's content. Today a tree is the `tree` array on a Skill's scene, with each Node's `position` typed in as numbers and its Connections nested inside it. Nothing draws it in the editor.

## Design reference

[Skill tree editor sketch](https://claude.ai/artifact/RtXm9aemnEneQZdck9iGHJ): one frame, the tab with Fireball's tree open and a Node selected. Its Node names, Ranks and numbers are stand-ins.

## Settled by the developer

### Where it lives

1. **A "Skill tree" tab in the editor's main screen**, beside 2D, 3D, Script and AssetLib, built on Godot's `GraphEdit`. It shows one Skill tree at a time.
2. **The Nodes are plain editor boxes**: the Node's icon, its title and its highest Rank ("3 Ranks"). A Socket is marked as one: a square icon and a dashed edge, reading "holds one Support". The tab does not copy the Skill page's look. The developer checks that look in the game.

### A tree is its own file

3. **Each Skill tree is a file of its own**, a `SkillTree` resource such as `skills/fireball/fireball_tree.tres`, holding its Nodes. A Skill's `tree` field takes that file, or nothing for a Skill without a tree. A tree can be drafted, swapped or kept apart from the Skill it is for.
4. **The rules stay as they are** (`.scratch/skill-tree-nodes/spec.md`). Only where the Nodes are kept changes: what read `skill.tree` as a list of Nodes now reads them from the file.

### Working in the tab

5. **The tab opens the tree file picked at its top** ("fireball_tree.tres ▾"), or the one double-clicked in the FileSystem dock, and names the Skills whose `tree` field uses it ("used by Fireball").
6. **Dragging a Node sets its position**, the same `position` the Skill page draws it at.
7. **Dragging from a Node's right edge to another Node's left edge adds a Connection** into the second Node, needing 1 point.
8. **Selecting a Node shows it in the normal Inspector**: title, icon, highest Rank, whether it is a Socket, and the Modifier and Synergy of each point. The tab sets position and Connections; the Inspector does the rest, as today.
9. **"+ Node" and "+ Socket" add a Node**, in the middle of the view, with no Connection in. A Socket comes with a highest Rank of 1 and no effect.
10. **Delete removes the selected Nodes and Connections.** A Node's Connections in and out go with it.

## Out of scope

- Writing a point's Modifiers or Synergies inside the tab: the Inspector already does that.
- Drawing the tab in the game's look, previews (rule 26 of the Skill tree spec), and zoom levels beyond what `GraphEdit` already gives.
- Any change to the rules, the Skill page or the game.
- Designing any tree. Fireball's test tree moves as it is.

## Settled edge cases

Cases 1 to 9 are Claude's recommendations, accepted by the developer on 13 December 2026. Case 10 came up while writing this spec.

1. **The Skill is the root, fixed in place.** It is drawn as the first box, at the origin, and cannot be moved or deleted. Node positions count from it, as they do on the Skill page. It has an edge out and none in.
2. **A Connection's points are set on its line.** Its number sits halfway along the line; clicking it opens a small number field (1 up to the highest Rank of the Node it comes from). A Connection from the Skill shows no number, as it is always met.
3. **Connections the tab refuses**: one from a Node to itself, a second one between the same two Nodes, and one that would make a loop, where the Node it comes from can already be reached from the Node it goes into. Several Connections into one Node are allowed, since one met Connection opens it.
4. **A Node with no Connection in is allowed while drafting.** Its box carries a warning mark. `tools/check.sh` still fails on it through the content tests (`tests/test_content.gd`, `_tree_problems`), which now run over every tree file.
5. **Nodes and Connections are stored inside the tree's one file**, never one file per Node.
6. **Undo and redo** (Ctrl+Z, Ctrl+Shift+Z) cover each move, Connection, points change, add and delete, through the editor's own undo history.
7. **"New tree"** in the tab's picker asks where to save the file and opens it with the Skill box alone. Putting it on a Skill is done in that Skill's Inspector.
8. **Fireball's test tree moves into `skills/fireball/fireball_tree.tres` unchanged**, set on Fireball's `tree` field. It stays a fixture until the developer designs the real Fireball.
9. **Glossary**: "Skill tree" keeps its meaning. Its entry adds that it is kept in a file of its own and drawn in the editor's Skill tree tab. `SkillTree` is the code's name for that file, as `TreeNode` is for Node.
10. **The plugin lives in `addons/skill_tree_editor/`**, because Godot only finds editor plugins under `addons/`. It is the one folder there that is the game's own, not vendored, and the "Where code lives" line in `CLAUDE.md` says so. Settled by Claude; overrule it.

## Settled while building

Claude's calls, made while building on 13 December 2026, where Godot's graph editor could not do what a rule above says, or where the rules left something open. Overrule any of them.

1. **A Socket's box has no dashed edge** (rule 2): Godot's boxes can't draw one without drawing the box by hand. The square icon and "holds one Support" mark it.
2. **A Connection is removed by dragging its line's end away from a box** (rule 10): Godot's graph can't select a line, so Delete removes Nodes only. The hint row under the graph says so.
3. **The number on a line is always a small number field** (edge case 2), not a number that opens one when clicked.
4. **A Skill tree written into a Skill's scene, not in a file of its own, fails the content check** (rule 3), so every tree is one the tab can open.
5. **`tools/check.sh` compiles the tab's scripts**, which its load step leaves out with the rest of `addons/`.
6. **The tab draws a tree twice as far apart across and 1.6 times as far down as the Skill page** (rule 5), because editor boxes are bigger than the page's and a line needs room for its number. The file keeps the Skill page's positions.

## Suggested tickets

1. **The tree file**: the `SkillTree` resource, the Skill's `tree` field taking it, every reader of `skill.tree` and its tests changed over, Fireball's tree moved into `fireball_tree.tres`, and the content tests run over every tree file. Nothing visible changes in the game.
2. **The tab**: the plugin with the picker, the Skill box, Node boxes, dragging, connecting, points on lines, the refused Connections, adding, deleting, undo and "New tree".

Ticket 2 needs ticket 1. They can land as one PR or two.
