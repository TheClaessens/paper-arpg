# Previews on the Skill page

Status: in progress. The player is built; the films are the developer's to record.

It fills in rules 26 and 27 of [the Skill tree's Nodes](../skill-tree-nodes/spec.md): the developer makes a Node's
Preview, and which Nodes get one is the developer's call per Node.

## Rules

1. A Node can carry a Preview (`TreeNode.preview`), a film the developer recorded of the real game. None is staged
   by code. A live scene was weighed too: it would never go stale, but it is a staged demonstration, and it costs a
   second world on the phone while it shows.
2. It starts by itself as the Node's panel opens, loops, and makes no sound.
3. It takes the place of the Node's icon at the top of the panel. The title, the text, the numbers and the buttons
   stay in view under it, at phone size too. A Node without a Preview looks as it did.
4. It takes the height the words and the buttons leave it, at least 128 of the panel's units, with the Rank on its
   corner. The film, 16 wide to 9 high, covers that: what doesn't fit falls off its edges.
5. Putting a point in or taking it back lets it play on. Another Node's starts from the beginning.
6. It costs only while it shows. A closed panel or a left page lets the film go, and the pause menu draws nothing
   again while nothing moves ([performance](../performance/spec.md), rule 6).
7. It plays inside a Dungeon and on a Node that isn't open yet: looking is always allowed.

## Recording one

1. On the phone, start a screen recording and play the Skill with the Node. Keep the action in the middle: the
   edges fall away. 3 to 6 seconds is enough. First without the Node and then with it shows the
   difference best.
2. `tools/make_preview.sh <recording> <start> <length> skills/<skill>/previews/<node>.ogv`
3. Set the film as the Node's Preview in the editor.
