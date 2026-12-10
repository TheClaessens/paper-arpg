# Skill trees whose paths stay apart

Status: ready-for-agent

## What the developer asked

"allow skills to branch off more as they level -> for each skill, prefab and workshop a few
possible branches. I'd also like the branching tree to not always converge back together."

This step builds the rules and data for it, and gives Fireball one real tree to prove them. The
orchestrator session settled the design below; the build session settled what is marked
"decided here".

## The rules

1. A Fork is **on the line** (offered whatever was chosen before it, as every Fork was before this
   step) or **follows a Branch** (offered only while that Branch is chosen). Choosing a Branch can
   lead to a Fork of its own, so paths need not meet again; a later Fork on the line is where paths
   do meet.
2. A Fork that follows a Branch is open when its Skill level is reached AND its Branch is chosen.
   Choosing another Branch, or none, at a Fork **lets go** of every Branch chosen in the Forks that
   follow the one given up, all the way down. Lowering the Skill level closes Forks as before.
3. A Skill's highest Skill level stays the Skill level its highest Fork opens at.
4. Content rules, checked by `tests/test_content.gd`:
   - along every path through a Skill's tree, each Skill level from the first Fork's to the highest
     offers exactly one Fork (a point never buys nothing, and two Forks never open at once on one
     path);
   - a Fork follows a Branch of an earlier Fork of the same Skill: earlier in the Skill's list of
     Forks, and opening at a lower Skill level;
   - no Branch is offered twice in one Skill.
5. Synergies and own Modifiers apply for exactly the Branches chosen on open Forks, as before.

A path is one Branch chosen in every Fork it offers. Choosing none is the player's choice and is
no path: a Skill level whose Fork follows a Branch the player left unchosen offers nothing to
them, and that is theirs to fix (decided here).

## The data (decided here)

`Fork` gains `@export var after: Branch`: the Branch it follows, or null for a Fork on the line.
The Skill keeps its flat `forks` list, so `Skill.chosen`, `Player.choose_branch()`, the `branch`
Console command and every saved scene stay as they are: a scene that doesn't set `after` has every
Fork on the line, as before. A Branch holding its own Forks was the other way; it would have made
`chosen` a tree and changed every caller.

A scene writes a Fork that follows a Branch by pointing `after` at that Branch's sub-resource:

```
[sub_resource type="Resource" id="fork_2"]
script = ExtResource("4_fork")
skill_level = 3
after = SubResource("wide_swings")
branches = Array[ExtResource("5_branch")]([SubResource("scorching_swings"), SubResource("fire_blade")])
```

## The tree shape every Skill gets

- Skill level 2: one Fork on the line, three Branches (each Skill's Fork today).
- Skill level 3: one Fork following each of those three Branches, two Branches each.
- Skill level 4: one Fork on the line, two Branches.

Fireball gets it now, with placeholder Branches (Modifier files
`skills/fireball/branches/placeholder_*.tres`, icons reused from `standin_art/`):

| Follows | Branch | What it is |
|---|---|---|
| Wide swings | Scorching swings | Synergy: Melee Skills burst on kill |
| Wide swings | Fire blade | Synergy: Melee Skills count as Spells |
| The ball pierces | Lance of fire | 100% more Range, 100% more Projectile speed |
| The ball pierces | Ends with a bang | the ball bursts where it ends |
| Swing after the ball | Fire then steel | where the ball ends, Melee Skills burst on kill for 3 s |
| Swing after the ball | Blast and blade | the ball bursts where it ends |
| (on the line, level 4) | Volley | +2 Projectile count, 50% less Damage |
| (on the line, level 4) | Meteor | 100% more Damage and Burst radius, bursts where it ends, 50% more Cooldown, 40% less Projectile speed |

"Fire then steel" was briefed as "Melee Skills have 50% more Damage for 3 s": that only raises
another Skill's numbers, which the glossary's Branch test refuses, so it gives a burst on kill
instead (decided here).

## The Skill page (smallest change, decided here)

The page draws the Forks a path offers: every Fork on the line, and a Fork that follows a Branch
only while that Branch is chosen, in its place on the line. Choosing a Branch shows the Fork it
leads to; giving it up hides that Fork again. What a change let go of is read out as "Cleared".
The page's real look for trees comes in a follow-up brief.

## Console

`branch <skill> <fork> <n|none>` numbers Forks in the Skill's list, so it reaches every Fork:
for Fireball, `branch fireball 1 2` (The ball pierces), then `branch fireball 3 1` (Lance of fire).
A Fork whose Branch isn't chosen is refused with which Branch it follows.

## Out of scope

- The Branch content of every Skill but Fireball's placeholders (later sessions).
- The Skill page's new look (a follow-up brief, from Paraframe's designer).
