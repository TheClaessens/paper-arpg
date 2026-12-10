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

## Trees of War cry, Nova, Leap and Raise (workshop)

Built on `claude/skill-tree-content-b`, from the orchestrator's candidates. Shape: the Skill level 2
Fork each had; at 3, one Fork after each level 2 Branch; at 4, one Fork on the line (War cry, Nova,
whose paths meet) or one after each level 2 Branch again (Leap, Raise, whose paths never meet).
Raise's two Branches are now titled and filed `Placeholder:` like the others'.

**How it was simulated.** A scratch bot (not committed) plays the sandbox with its Pack grown to
18 zombies (13 placed at random around it, seeded). It walks at the nearest living Enemy and
presses each Skill on its bar the moment it is ready, aimed at that Enemy; the Attack only within
2 units. It reads out kills at 10 s and 20 s after first contact, when 12 are dead, and when the
Pack is cleared. Two zombies sometimes get stuck where a Skill alone never reaches them, so for
Skills played alone the 10 s / 20 s kills are the measure. The bot can't judge what a Branch is
for (holding Enemies off, getting away), so a Branch it scores worse can still pass.

Baselines: the Attack alone clears the 18 in 20.1 s; with War cry 14.5 s.

### War cry

| Follows | Branch | Made of | Branch test, and what the simulation showed | Kept / replaced |
|---|---|---|---|---|
| Swing all round | Bloodbath | the cry also gives "Melee Skills burst on kill" for 6 s | Passes: you cry, then dive in, so each kill spills over. Cleared in 8.7 s; swing all round alone took 12.9 s. | Kept |
| Swing all round | Wide circle | the cry also gives "Melee Skills have 50% more Range" for 6 s | Passes: you spin from the Pack's edge instead of its middle. Cleared in 5.7 s at 100%, so it was cut to 50%: 7.1 s. | Replaced "Short fury": a Timed Modifier's time isn't a number Modifiers change, and with the cry the Attack is already at its Cooldown floor, so a shorter Cooldown does nothing. |
| Restless | Hit and run | the cry also gives "Movement Skills burst where they land" for 6 s | Passes: Teleport becomes the blow. The bot teleports blindly and gave no clear signal (16.5 s against restless's 13.4 s). | Kept; not verified in play |
| Restless | Slipstream | the cry also gives "Movement Skills have 100% more Range" for 6 s | Borderline: numbers on another Skill. Read as "get across the room on the cry". The bot scored it worst (30.8 s), because it teleported past the Pack. | Kept as briefed; the first to replace |
| (on the line, 4) | Spell cry | the cry also gives "Spells burst on kill" for 6 s | Passes: a caster cries before a volley. 8.1 s with Fireball on the Bloodbath path. | Replaced "Spells have 30% reduced Cooldown": that only raised another Skill's numbers. |
| (on the line, 4) | Rallying cry | for 12 s the cry gives "a kill gives the cry anew" (a kill Trigger carried by a Timed Modifier) | Passes: you keep killing to keep the cry up. 7.5 s on Bloodbath (8.7 s without it), 7.0 s on Wide circle (7.1 s without). | Kept. A Timed Modifier can't give itself (the file would refer to itself), so the window is 12 s after the cry, not "as long as the killing does". |

Unbuilt alternatives: **Battle stance** (the cry roots you and doubles the cry's Damage; needs a
Modifier that stops walking). **Echo** (the cry repeats after 3 s; needs a delayed Trigger).
**Taunt** (Enemies within reach walk to you; needs a Modifier that steers Aggro).

### Nova

| Follows | Branch | Made of | Branch test, and what the simulation showed | Kept / replaced |
|---|---|---|---|---|
| Shove | Wall of force | 100% more Burst radius | Passes: a panic button that clears the screen around you. With the Attack it slowed the kill (31.4 s against 26.9 s for shove alone): it pushes Enemies out of the Attack's reach, as meant. | Kept |
| Shove | Stun | 200% more Stagger, 100% less Knockback | Passes: they stand still around you for 1.5 s while you swing. With the Attack 21.9 s, the best of the shove paths. | Kept |
| Finisher | Execution | 100% more Damage, 50% less Burst radius | Passes: a close kill tool that feeds Finisher. 6 kills at 20 s alone, against Finisher's 0. | Kept |
| Finisher | Rolling thunder | a Nova kill gives "Spells have 50% more Burst radius" for 3 s | Passes with Quick pulse: kills chain outward, 15 at 20 s, the best Nova path. Alone at level 3 it did nothing for the bot (0 at 20 s). | Replaced "Feeding" (Melee Skills get the Finisher's gift): that only raised another Skill's numbers. A kill burst can't stand in: nothing Nova kills bursts. |
| (on the line, 4) | Quick pulse | 50% less Cooldown, 30% less Burst radius | Passes: Nova becomes a pulse you keep firing. 12 to 15 kills at 20 s on the Finisher paths. 40% less radius left Execution at 1.05 wide, so it was set to 30% (1.2). | Kept, adjusted |
| (on the line, 4) | Aftershock | Nova gives "Spells burst where their projectile ends" for 3 s | Passes: Nova, then a Fireball volley that bursts. 12 at 20 s with Fireball, against 5 without. | Kept |

Unbuilt alternatives: **Implosion** (pulls Enemies in; needs a negative Knockback that Stagger
honours). **Delayed nova** (bursts again 1 s later; needs a delayed Trigger). **Nova on move**
(Movement Skills burst at departure as Nova; a Synergy, but it gives Teleport Nova's numbers, which
isn't how Synergies work).

### Leap (paths never meet)

| Follows | Branch | Made of | Branch test, and what the simulation showed | Kept / replaced |
|---|---|---|---|---|
| Kick off | Twin quake | 50% more Burst radius | Passes, narrowly: both Bursts cover a Pack, so you leap from one side across it. 16 at 20 s, against kick off's 13. | Kept |
| Kick off | Rebound | 50% less Cooldown, 50% less Range | Passes: short hops in and out every 2.5 s, a Burst at each end. 14 at 10 s, the best Leap path. | Replaced "Spring" (Movement Skills 75% less Cooldown for 1 s from the departure): Leap's own Cooldown is set before its departure, so it only helped Teleport. |
| Kick off (4) | Stunning landing | +0.7 s Stagger | Passes: Enemies stand where you land, for the next hop. Kills about level with Twin quake (13 to 16 at 20 s). | Kept |
| Kick off (4) | Leap and cleave | landing gives "Melee Skills swing all round" for 3 s | Passes with the Attack: land and spin. With Rebound 13.5 s. | Kept |
| Long leap | Meteor landing | 200% more Burst radius, 100% more Cooldown | Passes: a rare, wide blow from afar. 12 kills at 20.4 s alone, against long leap's 35.8 s. | Kept |
| Long leap | Skirmisher | 50% less Cooldown, 50% less Damage | Passes: Leap becomes getting around, every 2.5 s. Fewest kills (3 at 20 s), as meant. | Kept |
| Long leap (4) | Far strike | 100% more Damage, 50% more Cooldown | Passes: a heavier blow. On Meteor: 14 at 20 s. | Adjusted: briefed with less Burst radius, which on Skirmisher left 0.5, and Leap's Landing spot backs off Enemies, so it hit nothing (0 kills). |
| Long leap (4) | Light feet | landing gives "Melee Skills have 75% less Cooldown and 50% less Damage" for 2 s | Passes with the Attack: land, then a flurry. 85 swings in 18.9 s. | Replaced "Movement Skills 75% less Cooldown" from the landing: Leap's own Cooldown is set already, so it only helped Teleport. |

Unbuilt alternatives: **Bounce** (Leap again within 1 s for free; needs a Trigger that resets a
Cooldown). **Ground slam trail** (bursts along the arc; needs a Trigger in flight). **Carry**
(takes the nearest Enemy with you; needs moving another Character).

### Raise (paths never meet)

| Follows | Branch | Made of | Branch test, and what the simulation showed | Kept / replaced |
|---|---|---|---|---|
| Slam down | Crater | 100% more Burst radius | Passes: every raise is a wide aimed blow. 12 at 20 s, against Slam down's 10. | Kept |
| Slam down | Relentless | 50% less Cooldown, 30% less Damage | Passes: put down every 2 s, Raise becomes the throw. 13 at 20 s. | Kept |
| Slam down (4) | Shock rise | +0.8 s Stagger | Passes: Enemies stand while the Ally strikes. About level (12 at 20 s): it holds rather than kills. | Kept |
| Slam down (4) | Killing ground | where the Ally rises, Spells burst on kill for 3 s | Passes: raise, then Fireball into it. 15 at 20 s with Fireball, against 10 without. | Replaced "Spells have 50% reduced Cooldown": that only raised another Skill's numbers. |
| Bursting kills | Big bursts | 100% more Burst radius | Passes: put the Ally deeper into a Pack. 14 at 20 s, against 12. | Kept |
| Bursting kills | Frenzy | 40% less Ally cooldown, 30% less Damage | Passes: more kills, so more Bursts. 14 at 20 s. | Kept |
| Bursting kills (4) | Soul link | an Ally kill gives "Spells have 50% reduced Cooldown" for 3 s | Borderline: another Skill's numbers, but the Ally's kills pay for them, so you raise before casting. 15 at 20 s with Fireball, against 14. | Kept as briefed |
| Bursting kills (4) | Bone guard | +0.5 Knockback, +0.4 s Stagger | Passes: it holds Enemies off you. At +1 Knockback it halved the Ally's kills (7 at 20 s), chasing what it had pushed away; at +0.5 it got 13. | Kept, adjusted |

Unbuilt alternatives, needing new machinery: **Horde** (two Allies at a time). **Bodyguard** (the
Ally stays beside you and strikes only what comes close). **Corpse burst** (the Ally bursts when it
sinks: a Trigger at its sinking).
