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

## The Skill page: the whole tree (the follow-up, from the Paraframe frames)

Frames on the board "Paper ARPG UI, bold arcade pencil": `frame:nhrdvt9ozc` (Fireball at Skill
level 3, Wide swings taken), `frame:mijwje3di6` (the middle path taken to the end),
`frame:270j8yz1s8` (Leap, two paths that never meet, nothing chosen).

- Every Fork is drawn, from its Skill level's mark. One column per Skill level from the first
  Fork's; a Fork on the line stands on it, and the Forks that follow a Branch stack down their
  column, each path in its own lane, in the order of the first Fork's Branches.
- The path the player is on (taken Branches and the Forks they offer) is full size (80 across) and
  lit in the Skill colour as far as the Skill level reaches. A Fork that follows a Branch not chosen
  is small (60), dashed and dim, its icons readable. With no Branch taken, every path is alike.
- A Branch that can't be chosen refuses and says why on the read-out line: "Follows <Branch>" or
  "Closed until Skill level <n>". Focus and a press still reach it, to read it.
- Paths that stayed apart meet just before the mark of the next Fork on the line; paths that
  never meet end apart, one end ring each.
- Ticks carry their number under them. The next Skill level to buy shows "1 POINT" by its tick:
  on the path taken, or on every path while none is chosen there; over a lane's tick, under the
  number of a tick on the line (clear of the Sockets).
- One caption for the focused Branch: beside it where it covers no piece, tick or stroke, else in
  the band over the tree between the title and the Points pill, else on the read-out line (a
  caption over 320 wide goes there too).
- The Socket picker opens over the dimmed tree rather than keeping clear of the Branches.
- It fits inside the safe margin at 16:9 and at an iPhone 17 Pro's 1409 × 648 with its notch and
  home indicator (content 1161 × 566).

## Console

`branch <skill> <fork> <n|none>` numbers Forks in the Skill's list, so it reaches every Fork:
for Fireball, `branch fireball 1 2` (The ball pierces), then `branch fireball 3 1` (Lance of fire).
A Fork whose Branch isn't chosen is refused with which Branch it follows.

## Out of scope

- The Branch content of every Skill but Fireball's placeholders (later sessions).

## Trees for the Attack, Teleport, Spark and Shards (content, branch `claude/skill-tree-content-a`)

Built from the orchestrator's candidates, each workshopped with a scratch bot (`tools/simulate.gd`'s
approach): the player walks at the nearest Enemy of a Pack in the sandbox and in Dungeon 3, presses
the Skill whenever it is ready, and the bot reports how long the Pack took. "Solo" is without the
Attack; the Attack and Teleport runs use the Attack. The bot walks in straight lines, so a run
stuck behind a wall corner in the Dungeon says nothing about the Branch; those are left out.
`tests/test_attack_teleport_spark_shards_trees.gd` walks every path and checks each Branch against the same path
without it.

**Decided here: the Attack's and Teleport's first Fork opens at Skill level 1**, as it did before
this step, so their trees are one Skill level lower than the shape asked for: Forks following a
Branch at 2, the Fork on the line where paths meet at 3. Moving their first Fork to 2 would have
taken a choice away from a new player.

Gifts that shorten a Cooldown are "less", not "reduced": reduced stacks by adding, so with War
cry's 50% reduced or Finisher's they reached the shortest Cooldown, 0.1 s (decided here).

### Attack

| Skill level, follows | Branch | Made of | Branch test, and what the bot showed | Kept / replaced |
|---|---|---|---|---|
| 1, line | Lance (today) | 150% more Range, 75% less Sweep | | kept |
| 1, line | Counts as a Spell (today) | adds Spell | | kept |
| 2, Counts as a Spell | Spell blade | kill Trigger gives "Spells have 50% less Cooldown" for 2 s | Passes: on this path the Attack is a Spell, so each kill quickens the blade itself and any Spell thrown after it. 4.8 s became 4.2 s | kept, changed: reduced became less (with War cry's 50% reduced it reached 0.1 s). A first build gave it only to Projectile Spells; review caught that it then only raised other Skills' numbers, which fails the Branch test |
| 2, Counts as a Spell | Bursting blade | kill Trigger bursts | Passes: each kill spills into the Pack. 4.8 s became 4.3 s (3.8 s in the Dungeon) | kept |
| 2, Lance | Pin | 200% more Knockback, +0.3 s Stagger | Passes: Enemies are thrown back out of the lance's reach, so the player holds them off rather than clearing fast (Lance 9.2 s, Pin 10.1 s) | kept |
| 2, Lance | Scythe | the lance swings all round (Sweep to 360°), 100% more Cooldown | Passes: one long slow circle. Cleared in 4.3 s with 6 swings, against Lance's 9.2 s with 20 | kept |
| 3, line | Blood rush | kill Trigger gives "Melee Skills have 40% less Cooldown" for 3 s | Passes, just: the player goes for the weakest Enemy to keep the rush. Lance → Pin went from 10.1 s to 8.9 s | kept, changed: less, not reduced |
| 3, line | Hop and strike | Synergy, Movement Skills: a landing Trigger gives "Melee Skills have +1320 Sweep" (all round, even under the lance's 75% less) for 1.5 s | Passes: hop, then swing. Checked in the test: Teleport and Leap carry the gift. The bot doesn't hop | kept |

Unbuilt alternatives: **Riposte** (a kill Trigger gives "Movement Skills have 50% less Cooldown" for 2 s: kill, then hop to the next); **Cleaver** (adds Pierce-like through-hits: needs a new rule); **Execution** (more Damage below a Health share: needs a new number).

### Teleport

| Skill level, follows | Branch | Made of | Branch test, and what the bot showed | Kept / replaced |
|---|---|---|---|---|
| 1, line | Arrival burst, Departure burst, Swing all round (today) | | Teleport alone with the Attack took 15.4 s; with Arrival burst 4.8 s | kept |
| 2, Arrival burst | Crater | 100% more Burst radius, 100% more Cooldown | Passes: one hop into the middle of a Pack, not many. 2.4 s from 3 hops | kept |
| 2, Arrival burst | Stunning arrival | 100% less Knockback, +0.75 s Stagger | Passes: they stand stunned around the player, to swing at. The bot keeps hopping instead of swinging, so it cleared slower (12.7 s) | kept |
| 2, Departure burst | Parting shot | 200% more Knockback | Passes: the way out throws the Pack back | kept |
| 2, Departure burst | Smoke | 100% less Knockback, +1 s Stagger | Passes: the Pack left behind stands frozen where the player left it, to throw at or walk away from. 2.1 s | **replaced** "Long hop" (100% more Range: it only goes farther, the same way), then "Run and gun" (leaving gives Projectile Skills +2 Projectile count): review caught that Teleport fires no Projectiles, so it only raised other Skills' numbers |
| 2, Swing all round | Long whirl | the activation also gives "Melee Skills have +1320 Sweep" for 6 s, 100% more Cooldown | Passes: one hop, then a long whirl. 14.4 s became 4.6 s | kept |
| 2, Swing all round | Blink strike | the activation gives "Melee Skills burst on kill" for 3 s | Passes: hop in, swing, and each kill spills. 14.4 s became 6.8 s in the Dungeon | kept |
| 3, line | Double hop | 50% less Cooldown, 30% less Range, 50% less Damage | Passes: short, quick hops to dodge. On the arrival-burst path, the Damage cut keeps the area damage per second where it was | kept, changed: 50% less Damage added. Without it, Arrival burst doubled its damage per second |
| 3, line | Trail | Synergy, Movement Skills: burst where they leave, +15 Damage, 100% more Cooldown | Passes: every hop and Leap hits where it starts, a Leap out of a Pack hits it. Crater → Trail cleared in 2.0 s from one hop, then waits 2 s | kept, changed: 100% more Cooldown added. Without it, Crater and Trail cleared a Pack every second |

Unbuilt alternatives: **Run and gun** (fails, see above); **Long hop** (100% more Range: it fails, see above); **Blink back** (a second Teleport within 1 s returns: needs a new rule); **Decoy** (Enemies chase where it left: needs a new rule).

Known edges, across Skills, left as they are: Long whirl on a 1 s Cooldown keeps the whirl on all the time, which leaves War cry's swing-all-round Branch little to add. Trail on the departure-burst path adds only +15 Damage (one Burst lands per Trigger) and doubles Leap's Cooldown through its Synergy: on that path, Double hop is the pick. War cry's Restless (75% less) with Double hop brings Teleport to the 0.1 s floor for 6 s, as Restless alone nearly does (0.125 s).

### Spark (solo)

| Skill level, follows | Branch | Made of | Branch test, and what the bot showed | Kept / replaced |
|---|---|---|---|---|
| 2, line | Three bolts, Long chain (today) | | Spark alone took 6.8 s | kept |
| 3, Three bolts | Piercing bolts | adds Pierce | Passes: the spray goes through the front rank. Three bolts' 8.1 s became 5.6 s | kept |
| 3, Three bolts | Crackle | an end Trigger bursts, 50% less Burst radius | Passes: each bolt pops where it ends, a carpet over the Pack. 3.1 s | **replaced** "Storm" (+2 Projectile count again, 30% less Damage). It repeats Three bolts instead of taking it further |
| 3, Long chain | Chain's end | an end Trigger bursts | Passes: the player aims so the chain ends inside the Pack. Long chain cleared in 7.4 s either way: the chain ends where the bolt runs out, often past the Pack | kept |
| 3, Long chain | Overcharge | kill Trigger gives "Projectile Spells have 50% less Cooldown" for 1.5 s | Passes: kills keep the bolt coming. 15.8 s in the Dungeon became 7.4 s in the sandbox | kept, changed: Projectile Spells, and less, not reduced: with Finisher's reduced it reached 0.1 s |
| 4, line | Rapid | 40% less Cooldown, 40% less Range | Passes: a close stream, not a far chain. Three bolts → Piercing → Rapid took 3.9 s | kept |
| 4, line | Fork lightning | kill Trigger gives "Projectiles fan out" for 4 s (the existing Modifier) | Passes: the first kill turns the bolt into a spray. Three bolts → Crackle → Fork lightning took 2.5 s | kept, with the existing 4 s Modifier rather than a new 3 s one |

Unbuilt alternatives: **Storm** (see above); **Static** (the bolt staggers, more Stagger and no Damage: a crowd-control Spark); **Arc** (Chain jumps farther: needs a new number).

### Shards (solo)

Its paths never meet: both later Forks follow a Skill level 2 Branch.

| Skill level, follows | Branch | Made of | Branch test, and what the bot showed | Kept / replaced |
|---|---|---|---|---|
| 2, line | Ring of shards, One spear (today) | | Shards alone took 10.8 s; Ring 7.7 s; Spear 18.4 s | kept |
| 3, Ring of shards | Bone wall | 400% more Knockback, +0.3 s Stagger | Passes: the ring throws the Pack off the player. 6.2 s | kept |
| 3, Ring of shards | Grinder | 50% less Cooldown, 50% less Range | Passes: stand in the Pack and pulse. 3.9 s | kept |
| 4, Ring of shards | Chaining ring | +1 Chain | Passes: each shard flies on, so the ring reaches past the first rank. Ring → Bone wall → Chaining ring took 4.6 s | kept |
| 4, Ring of shards | Bone burst | kill Trigger bursts | Passes: kills inside the ring spill. Ring → Grinder → Bone burst took 2.4 s | **replaced** "Marrow" (a kill gives +2 Projectile count for 3 s). On a ring of 24, two more shards change nothing |
| 3, One spear | Twin spears | +1 Projectile count | Passes: two piercing spears in a V cover two lanes. 18.4 s became 9.2 s | kept |
| 3, One spear | Spear burst | an end Trigger bursts | Passes: aim past the Pack so it ends behind it. 12.3 s | kept |
| 4, One spear | Javelin | 100% more Range and Projectile speed, 50% more Cooldown | Passes: a sniper from across a room. It doesn't clear faster (13.7 s); the player stays out of reach | kept |
| 4, One spear | Impaler | 500% more Knockback, +0.2 s Stagger | Passes: throws each Enemy back down the corridor, so they come back one by one. 15.4 s | kept |

Unbuilt alternatives: **Marrow** (see above); **Bone cage** (the ring stays a moment: needs a new rule); **Shatter** (the spear splits on its first Hit: needs a new rule).

Spark across Skills: Long chain → Overcharge → Rapid is 0.36 s; with the Attack's Spell blade and Nova's Finisher both on it reaches the 0.1 s floor for a moment. Left as it is: three Skills' gifts at once.

### Most fun paths (from the bot and the tests; not played by hand)

- Attack: Counts as a Spell → Bursting blade → Hop and strike.
- Teleport: Swing all round → Long whirl → Trail.
- Spark: Three bolts → Crackle → Fork lightning.
- Shards: Ring of shards → Grinder → Bone burst.
