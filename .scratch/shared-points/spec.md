# One shared pool of points

Status: **settled**

Replaces, on 2026-12-24, the rule that each Skill earns points of its own (`.scratch/skill-tree-nodes/spec.md`, rules 10 to 13). The developer: "each time you level up, you get 1 skill point to spend, across all skills. This is a direct counter to what was said earlier in the project."

## Settled by the developer

1. **Each Character level gained gives exactly 1 point.** Nothing else in play gives points.
2. **The points are one pool, the player's**, and can be invested in the Skill tree of any of the player's Skills.
3. **A point taken back returns to the pool**, so it can go into another Skill. Taking back stays free, outside a Dungeon only.
4. **Skill level and Skill Experience are removed.** Giving points was all they did. This is a tentative yes ("Unsure at the moment. I'd say yes"), so it may be revisited: the removal is a commit of its own, to be reverted as one.
5. **The points left show in one place**: a Points badge on the HUD's Level badge, and the same number on the pause menu's Skill bar tile and in the Skill page's header. Skill slots and Skill tiles carry none.

## What follows

6. **The Skill page's header shows the Character level and its Experience**, where it showed the Skill's.
7. **A Skill tile, the page button and the Skill's own panel say how many points the Skill holds** out of what its tree takes in all, "2 / 6 points". A Skill without Nodes says nothing there.
8. **Slotted or not, any Skill can take a point**, as before.
9. **A point gained inside a Dungeon waits** until the player is outside, as before.
10. **Death, restart and a Level change keep the points.** Nothing is saved to disk, so there are no old saves to convert.
11. **The pace stays**: Character level *n* needs 5 × *n* Experience, 1 per kill (both placeholders), with no highest Character level. The Carrot Throw tree holds 6 Ranks and Burrow's 2, so today Character level 9 (180 kills) owns everything. The travel nodes add to that.
12. **The Console command is `grant <n>`**, with no Skill.

## Out of scope

The trees themselves and how the Skill page draws them (the travel nodes' step), saving, a level-up notice, and any change to the pace.
