# Previews on the Skill page

Status: in progress. Carrot Throw's two opening Nodes have a Preview; the other big Nodes follow once those are
approved.

It fills in rules 26 and 27 of [the Skill tree's Nodes](../skill-tree-nodes/spec.md). The developer first meant to
record the Previews in person, and on 25 December 2026 handed the recording over.

## Rules

1. A Node can carry a Preview (`TreeNode.preview`), a film of the real game. A live scene was weighed too: it would
   never go stale, but it costs a second world on the phone while it shows. A film that can be made again with one
   command comes close enough.
2. It starts by itself as the Node's panel opens, loops, and makes no sound.
3. It takes the place of the Node's icon at the top of the panel. The title, the text, the numbers and the buttons
   stay in view under it, at phone size too. A Node without a Preview looks as it did.
4. It takes the height the words and the buttons leave it, at least 128 of the panel's units, with the Rank on its
   corner. The film, 16 wide to 9 high, covers that: what doesn't fit falls off its edges.
5. Putting a point in or taking it back lets it play on. Another Node's starts from the beginning.
6. It costs only while it shows. A closed panel or a left page lets the film go, and the pause menu draws nothing
   again while nothing moves ([performance](../performance/spec.md), rule 6).
7. It plays inside a Dungeon and on a Node that isn't open yet: looking is always allowed.

## Filming one

1. Write its plan, `skills/<skill>/previews/<node>.cfg`: `tools/preview/stage.gd` says how. The Skill shows first
   without the Node and then with it, against the same Enemy, in 4 to 6 seconds. No luck: critical hits are off.
2. `tools/film_previews.sh <plan>` films it, or all of them without a plan. Do that again once their art, numbers
   or icons change.
3. Set the film as the Node's Preview in the editor.
