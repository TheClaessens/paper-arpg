# One shared pool of points

Status: **needs-info** (the two open questions below)

Replaces, on 2026-12-24, the rule that each Skill earns points of its own (`.scratch/skill-tree-nodes/spec.md`, rules 10 to 13). The developer: "each time you level up, you get 1 skill point to spend, across all skills. This is a direct counter to what was said earlier in the project."

## Settled by the developer

1. **Each Character level gained gives exactly 1 point.** Nothing else in play gives points.
2. **The points are one pool, the player's**, and can be invested in the Skill tree of any of the player's Skills.

## What follows from what the game already does

3. **Slotted or not, any Skill can take a point**, as `Build.invest()` allows today.
4. **A point taken back returns to the pool**, so it can go into another Skill. Taking back stays free and outside a Dungeon only.
5. **A point gained inside a Dungeon waits** until the player is outside, as today.
6. **Death, restart and a Level change keep the points.** Nothing is saved to disk, so there are no old saves to convert.
7. **The pace stays**: Character level *n* needs 5 × *n* Experience, 1 per kill (both placeholders), with no highest Character level. The Carrot Throw tree holds 6 Ranks and Burrow's 2, so today Character level 9 (180 kills) owns everything. The travel nodes add to that; their thread sets the counts.
8. **The Console command becomes `grant <n>`**, with no Skill.

## Open

- **A. Skill level and Skill Experience.** Giving points was all they did. Recommended: remove both, with `SkillExperience`. The Skill page's header then shows the Character level and its Experience, and a Skill tile and the page button say how many points the Skill holds instead of its Skill level.
- **B. The Points badge.** Every Skill would show the same number. Recommended: one badge in play, by the Level badge, and one on the pause menu's Skill bar tile. The Skill page's header keeps its points left. Slots and Skill tiles lose theirs.

## Out of scope

The trees themselves and how the Skill page draws them (the travel nodes' step), saving, a level-up notice, and any change to the pace.
