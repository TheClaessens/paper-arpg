# Skill trees of Nodes

Status: **needs-info**. The rules below are settled by the developer (13 December 2026). The open edge cases at the end must be settled before code.

This replaces Forks and Branches with a **Skill tree** of **Nodes** per Skill, makes Sockets part of that tree, gives each Skill its own points, and rebuilds the Skill page around the tree. It supersedes `.scratch/skill-tree-inspection/spec.md` and takes in the first two directions in `.scratch/skill-system/issues/` (Sockets on paths, Connection thresholds).

## Design references

The four frames in the game's current look on the board "Paper ARPG · Skill sketches":

- [Browse](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9q0jt5ptm3j7b2v9jzq5jq1)
- [Inspect a Node](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9q0jt5yv1pxvgk7swa5gj5r)
- [A Node's next Rank](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9q0jt65nr3qghsecbyz6tdr)
- [A Socket with a Support](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9q0jt6bfg366g4b2ej71d2f)

They show the interaction and what is prominent. Their words, icons, numbers and drawn examples are stand-ins and do not ship (README, the AI column). Only the Skill page is taken from that redesign: no other screen changes.

## Settled by the developer

### The Skill tree

1. **Every Skill has its own Skill tree**, written for that Skill: Nodes, and Connections between them, starting at the Skill itself. A Skill may have none.
2. **A Node takes points**, from 0 up to its own highest Rank, which is 1 or more.
3. **Each point adds to the Node's effect by an amount written for that point.** The second point need not add what the first did. A Node carries, per point, a Modifier for its own Skill, a Synergy, or both.
4. **A Connection runs from the Skill or from a Node to a Node**, and says how many points the Node it comes from must hold. One unless written otherwise. A Connection from the Skill itself is always met.
5. **A Node is open when any one Connection into it is met.** Any open Node below its highest Rank can take a point.
6. **Paths do not exclude each other.** The player can invest down several at once. A Skill tree holds more Ranks than the Skill ever has points, and that scarcity is the choice.
7. **A Socket is a Node** with a highest Rank of 1 and no effect of its own. With its point in, it holds one Support or is empty. An empty Socket counts as invested for the Connections out of it.
8. **Where a Socket sits decides only what it costs to reach.** A Support in it changes its Skill as it does today, whichever Socket holds it.
9. **A Support fits** as today, with "the Nodes that hold points" in place of "the chosen Branches".

### Points

10. **Each Skill earns its own Skill Experience.** Each kill of the player's gives the same amount to every Skill that sits in a Skill slot, whichever Skill made the kill. A Skill in several slots earns once. A Skill in no slot earns nothing.
11. **Enough Skill Experience raises the Skill level by one**, from 1 up to a highest Skill level, and each Skill level gained gives one point for that Skill's tree alone. A Skill at its highest Skill level earns no more.
12. **A Skill level is never given back.** Only points move.
13. **Character levels give no points.** The Character level and its Experience stay as they are and do nothing else in this step.

### Changing the tree

14. **Investing** puts one of the Skill's points in an open Node below its highest Rank.
15. **Taking back** removes one point from a Node and returns it to that Skill. Every Node that is then no longer open loses all its points, which also return, all the way down. Supports in Sockets that lost their point go back to the Collection, and so do Supports that no longer fit.
16. **Taking back gives no warning.** Afterwards the page says what was cleared and what went back to the Collection, as it does today.
17. **Putting in, swapping or removing a Support** leaves the Socket's point, and everything past it, as it was.
18. **Inside a Dungeon** investing, taking back and changing Supports are refused with today's reason. Skill Experience is still earned there, and points gained wait.

### The Skill page

19. **The Skill tree is drawn as a map the player drags.** It need not fit on one screen. Nodes that hold points and the Connections between them are drawn in the Skill colour. A Socket is square, so it reads as the place where something is swapped; a Support in it shows its own icon.
20. **The header** shows the Skill's title, its Skill level, its Skill Experience toward the next one, and its points left.
21. **Pressing a Node** moves it to the left of the screen and opens a panel on the right. This changes nothing in the Build.
22. **A Node's panel** shows its name, what it does, its Rank out of its highest, the numbers before and after the next point where it has numbers, and one button to invest or to take back.
23. **A Socket's panel** shows the Support in it, with swap and remove, or that it is empty.
24. **Pressing another Node** switches the panel. Dragging the tree, or Back, closes it; Back again leaves the page.
25. **Inside a Dungeon** everything can be inspected, and a refused change says why.

### Previews

26. **A Node can have a preview, and the developer makes it.** Which Nodes get one, and what it shows, is the developer's call per Node. Nothing decides or generates it by rule.
27. **How a preview is made and played is not decided.** This step builds no preview. The panel leaves room for one.

### Content

28. **The nine Skills lose their Forks, Branches and Socket counts** and become the bare Skill.
29. **Fireball gets one test tree**: the 19 Nodes of the board's overview frame, three of them Sockets, built from the existing Modifier files where one fits. It is a fixture for the rules and the page, not game design, and goes when the developer designs the real Fireball.

## Placeholders

Each is the developer's to set, as an `@export` with a `Placeholder:` comment.

| Placeholder | Value |
|---|---|
| Skill Experience one kill gives each slotted Skill | 1 |
| Skill Experience Skill level *n* needs to reach *n* + 1 | 5 × *n* |
| Highest Skill level | 20 |

## Out of scope

- A lowest Skill level set by the Character level, and Skills unlocked by Character level.
- Choices that exclude each other, extra effects at certain Ranks (`.scratch/skill-system/issues/03-node-investment-milestones.md`), and Sockets whose place changes what a Support does.
- Any change to another screen, to Supports, Modifiers, Drops or the Collection.
- Saving to disk.

## What goes

`Fork`, `Branch`, `Skill.sockets`, `Skill.forks`, `Skill.chosen`, the shared `Build.points`, the five Build changes over Forks and Skill levels with their Console commands (`points`, `raise`, `lower`, `branch`), and the line drawing of the Skill page (`ui/skill_page_line.gd`). The tests over them are rewritten against the test tree; `tests/fixture.gd` is the place they share.

## Suggested tickets

1. **Rules**: Nodes, Ranks, Connections, Socket Nodes, investing and taking back, in `skills/` and the Build, with Console commands to invest, take back and grant a Skill points. The nine Skills wiped, Fireball's test tree added.
2. **Skill Experience**: slotted Skills earn it, Skill levels give points, Character levels stop giving them.
3. **Skill page**: the dragged tree, the header and the panel.

Ticket 1 leaves the current Skill page unable to draw a Skill, so 1 and 3 land in one PR unless the developer prefers a bare page in between.

## Open edge cases: settle before code

1. **The Skill itself as the root.** What its panel shows when pressed (what the Skill does, its numbers as built), or whether it has one.
2. **A Node that is not open.** The recommendation: it can be inspected, its panel names the Connection that is not met ("needs 2 points in Quick ember"), and its button is faded. No route planner.
3. **Controller.** How focus moves between Nodes (along Connections, or to the nearest Node in the pressed direction), where it starts, and how it reaches the panel's button.
4. **The Socket picker and the Read-out line.** Whether the picker opens inside the panel, and whether the Read-out line stays now that the panel reads a Node out.
5. **Where Nodes sit.** The recommendation: each Node has a position the developer sets by hand in the editor.
6. **Zoom.** The recommendation: dragging only, no pinch-zoom, in this step.
7. **Noticing a Skill level.** The recommendation: no notice, as for a Character level; the Skill tile and the page show it.
8. **Taking back from a Node with several points.** The recommendation: one point per press.
9. **Death and restart.** The recommendation: Skill levels, Skill Experience and Ranks carry over, as the Build does today.
10. **The Character card and the pause menu line** lose their "points left". Whether anything replaces it there.
11. **A frame for cases 1 to 4** on the board before the page is built.

## Glossary

New: **Skill tree**, **Node**, **Rank**, **Connection**, **Skill Experience**. Reworded: **Socket**, **Support**, **Build**, **Skill level**, **Character level**, **Character card**, **Synergy**, **Modifier**, **Skill colour**, **Skill page**, **Socket picker**, **Read-out line**. Retired: **Fork**, **Branch**. The rename finishes, with the code, in a search for "Fork" and "Branch" across code, tests and docs.

## Done when

- A slotted Skill gains Skill levels from kills, and each gives a point only that Skill can spend.
- On Fireball's page the player drags the tree, inspects any Node, invests, takes back, and sees cut-off Nodes cleared and their Supports returned.
- A Socket takes a point, stays usable empty, and keeps its point when its Support is swapped or removed.
- Inside a Dungeon the page inspects everything and refuses changes with a reason.
- No other screen looks or behaves differently, apart from the points that left the pause menu.
- `tools/check.sh` passes.
