# Skill trees of Nodes

Status: **ready-for-agent**. The rules below are settled by the developer (13 December 2026), and the edge cases at the end are settled too.

> **Replaced on 2026-12-24** by `.scratch/shared-points/spec.md`: each Character level gives 1 point, in one pool for every Skill. Rules 10 to 13 below, and what rules 14, 15 and 20 and edge cases 7 and 10 say of a Skill's own points, no longer hold.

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
22. **A Node's panel** shows its name, what it does, its Rank out of its highest, the numbers before and after the next point where it has numbers, and two buttons: Invest, the main one, and a smaller Take back beside it. Each shows only while it applies to the Node: no Take back at Rank 0, no Invest at the highest Rank, so a Socket with its point in keeps Take back alone. One that applies but is refused is drawn faded or locked, and pressing it says why. On a controller focus starts on Invest when it shows and can move to Take back. The developer settled this on 13 December 2026, after a play-test found that one button could not take back a point from a Node that could still take more.
23. **A Socket's panel** shows the Support in it, with swap and remove, or that it is empty.
24. **Pressing another Node** switches the panel. Dragging the tree, or Back, closes it; Back again leaves the page. The header's back arrow, tapped or clicked, leaves the page in one go even with a panel open, as the panel has its own close button; on a controller Back closes the panel first. The orchestrator settled this on 13 December 2026 under the developer's goal of the best experience, after a play-test found that leaving by touch took two taps; the developer may overrule it.
25. **Inside a Dungeon** everything can be inspected, and a refused change says why.

### Previews

26. **A Node can have a preview, and the developer makes it.** Which Nodes get one, and what it shows, is the developer's call per Node. Nothing decides or generates it by rule.
27. **How a preview is made and played is not decided.** This step builds no preview. The panel leaves room for one.

### Content

28. **The nine Skills lose their Forks, Branches and Socket counts** and become the bare Skill. Seven of them have since been removed ("Removing the other Skills", below): Fireball and the Attack are left.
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

## Settled edge cases

Cases 5 to 9 are the recommendations the developer accepted. Cases 1 to 4 and 10 had none: Claude settled them under the developer's goal of the best experience for this spec, with frames on the board to react to. Overrule any of them.

1. **The Skill itself is the root and can be pressed.** Its panel shows the Skill's title, its Skill level and Skill Experience, and its numbers as built now, with its Nodes and Supports counted, each in a well. It shows only the numbers a player can act on: one a Node of its tree or a Support that fits it changes, and that is not 0. It has no button.
2. **A Node that is not open can be inspected.** Its panel names the Connection that is not met ("Needs 2 points in Quick ember"), and its button is faded. Pressing the faded button says the same reason.
3. **Controller.** Focus starts on the Skill, or on the Node last inspected when the page is opened again. A direction moves focus to the nearest Node that way, and the tree scrolls to keep the focused Node in view. Accept opens the panel and puts focus on its button; Back closes the panel and returns focus to the Node. The Controller hints show these.
4. **The Socket picker opens inside the Socket's panel**, with an Empty row first that takes the Support out and leaves the Socket its point. The Read-out line stays for what a panel cannot say: why a change was refused and what a change cleared. It no longer reads out the focused piece. Inside a Dungeon a lock plate in the header shows before pressing, and the panel's buttons are drawn locked and faded; a press still says why on the Read-out line (review of 13 December 2026, overruling the old rule that a button is never faded for the Dungeon lock).
5. **Each Node has a position the developer sets by hand** in the editor.
6. **Dragging only.** No pinch-zoom in this step.
7. **No notice when a Skill level is gained**, as for a Character level: no toast, no sound, no pause. The point gained is seen in play instead: a Skill slot on the HUD whose Skill has points left carries the Points badge at its upper left, off its face and Cooldown wedge, clear of its Button badge and inside the safe area; so does that slot in the Skill bar view, at its upper right, clear of its tag. The pause menu's Skill bar tile carries the badge with the points left of every slotted Skill together, a Skill in several slots counted once. Settled by the developer on 13 December 2026, from the play-test. On a slot the badge reads the number alone ("2", where a tile reads "2 POINTS"), so it fits beside a slot: Claude's call, not the developer's; overrule it.
8. **Taking back removes one point per press.**
9. **Death and restart keep** Skill levels, Skill Experience and Ranks, as the Build is kept today.
10. **Points left show where the Skill is picked.** The Character card and the pause menu line lose "points left". A Skill tile whose Skill has points left shows their number in a small badge, the Points badge. Tapping or clicking that badge opens the Skill's page instead of putting the Skill in the slot, through a thumb-sized area around it that leaves the tile its size; the rest of the tile picks as before, and on a controller nothing changes (the page button already opens the focused tile's page). Settled by the developer on 13 December 2026, from the play-test. Nothing else on that screen changes.

Frames for these cases, under the four reference frames on the board:

- [The Skill as root](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9q4zyg2p7kqmf1cpgdrfck5) (case 1, and the header of rule 20)
- [A Node that is not open](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9q4zygqfggrn1jgx430m6zb) (case 2)
- [Picking a Support inside the panel](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9q4zyh9yvqagm6mtf0rbdcx) (case 4)
- [Inside a Dungeon](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9q4zyhrtm998h7w7bn5ggkh) (rule 25: the lock shows before pressing, the reason after)

The look, on two of those states redrawn (the developer, 13 December 2026: the page must have the pencil-drawn look the rest of the UI has):

- [A Node that is not open, pencil-drawn](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9q59b6xn2sthseqxx2kremx)
- [Picking a Support, pencil-drawn](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9q59b67jccq3kab0gb9wm56)

Every piece of the page is a Sticker: Nodes, Sockets, the panel, its rows and buttons, the pills on the Connections, with Hatching on the lower faces. A Connection is drawn with the Ink line and Cut edge too. The other frames show layout and behaviour only; their clean drawing is not the look.

Case 10's badge has no frame. The drawn examples with "Replay example" in the frames mark where a preview would go; rule 27 builds none.

### Removing the other Skills

On 13 December 2026 the developer decided to remove every Skill but two and to design Skills one by one from here: "Remove all the other skills we've developped so far. We'll start designing skills 1 by 1."

- **Removed**: Teleport, Spark, Shards, War cry, Nova, Leap and Raise, and with Raise the Ally, a Character of the player's Faction (`characters/ally`). The Standee lost the effects only those Skills used (the Ally's cut edge, tint, lunge and rise, Teleport's pop-up and empty cut-out, and Leap's card offset), and Character lost its `standee` accessor, which only the movement Skills read.
- **Kept**: Fireball, which carries the test Skill tree (rule 29), and the Attack, the Main slot's Skill. Keeping the Attack is the orchestrator's reading, not the developer's word: the developer can overrule it.
- **The starting Skill bar**: the Attack in the Main slot and Fireball in Slot 2, where Teleport was.
- **Shared rules kept with no Skill using them yet**: the Aim modes Around and Spot (Steer and Line stay in use by the Attack and Fireball) and the Movement tag. They still work for any Skill that picks them, as data, so the next Skills, designed one by one, may use them; the developer can overrule this and have them removed. Burst, Timed Modifiers and every Support stay too.
- **Shared rules removed with them**: the Landing spot (`skills/landing_spot.gd`, its glossary entry and its tests) and the Trigger moments DEPARTURE and LANDING. Only the removed movement Skills worked out a Landing spot or fired those moments, so a Skill picking them would do nothing. Its `world` layer constant moved to Hurtbox, which uses it for sight.

## Glossary

New: **Skill tree**, **Node**, **Rank**, **Connection**, **Skill Experience**. Reworded: **Socket**, **Support**, **Build**, **Skill level**, **Character level**, **Character card**, **Synergy**, **Modifier**, **Skill colour**, **Skill page**, **Socket picker**, **Read-out line**. Retired: **Fork**, **Branch**. The rename finishes, with the code, in a search for "Fork" and "Branch" across code, tests and docs.

## Done when

- A slotted Skill gains Skill levels from kills, and each gives a point only that Skill can spend.
- On Fireball's page the player drags the tree, inspects any Node, invests, takes back, and sees cut-off Nodes cleared and their Supports returned. At a Node at 2/3 with points left, both Invest and Take back show: the player can spend a point and change their mind.
- A Socket takes a point, stays usable empty, and keeps its point when its Support is swapped or removed.
- Inside a Dungeon the page inspects everything and refuses changes with a reason.
- No other screen looks or behaves differently, apart from the points that left the pause menu.
- `tools/check.sh` passes.
