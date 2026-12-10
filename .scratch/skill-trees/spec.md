# Skill trees whose paths stay apart

Status: built and awaiting the developer's review. The rules and Fireball's tree (PR 87), the Skill
page drawing the whole tree (PR 90), and the trees of the other eight Skills (PRs 88 and 89, joined
on `claude/skill-trees-all`). Every Branch is a placeholder.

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
branches = Array[ExtResource("5_branch")]([SubResource("scorching_swings"), SubResource("smother")])
```

## The tree shape every Skill gets

- Skill level 2: one Fork on the line, three Branches (each Skill's Fork today).
- Skill level 3: one Fork following each of those three Branches, two Branches each.
- Skill level 4: one Fork on the line, two Branches.

**Decided here: the Attack's and Teleport's first Fork opens at Skill level 1**, as it did before
this step, so their trees are one Skill level lower than the shape asked for: Forks following a
Branch at 2, the Fork on the line where paths meet at 3. Moving their first Fork to 2 would have
taken a choice away from a new player.

Gifts that shorten a Cooldown are "less", not "reduced": reduced stacks by adding, so with War
cry's 50% reduced or Finisher's they reached the shortest Cooldown, 0.1 s (decided here).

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

## How the trees were workshopped

**Attack, Teleport, Spark and Shards** (branch `claude/skill-tree-content-a`) were built from the
orchestrator's candidates, each workshopped with a scratch bot (`tools/simulate.gd`'s approach): the player walks at the nearest Enemy of a Pack in the sandbox and in Dungeon 3, presses
the Skill whenever it is ready, and the bot reports how long the Pack took. "Solo" is without the
Attack; the Attack and Teleport runs use the Attack. The bot walks in straight lines, so a run
stuck behind a wall corner in the Dungeon says nothing about the Branch; those are left out.
`tests/test_first_five_trees.gd` walks every path and checks each Branch against the same path
without it.

**War cry, Nova, Leap and Raise** (branch `claude/skill-tree-content-b`) were built from the
orchestrator's candidates. Shape: the Skill level 2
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

## Attack

As built (content-a):

```text
L1 Lance ─────────────┬ L2 Pin | Scythe ──────────────┐
L1 Counts as a Spell ─┴ L2 Spell blade | Bursting blade ┴ L3 Blood rush | Hop and strike
```

| Skill level, follows | Branch | Made of | Branch test, and what the bot showed | Kept / replaced |
|---|---|---|---|---|
| 1, line | Lance (today) | 150% more Range, 75% less Sweep | | kept |
| 1, line | Counts as a Spell (today) | adds Spell | | kept |
| 2, Counts as a Spell | Spell blade | kill Trigger gives "Spells have 100% more Range" for 2 s | Passes: on this path the Attack is a Spell, so each kill makes the blade reach 3.2 for 2 s: the player kills, then strikes the next Enemy from where they stand (and a Fireball thrown in those 2 s flies twice as far) | kept, changed twice. First its gift was "Spells have 50% less Cooldown"; with Blood rush on the same path that made the Attack 0.12 s on its own and 0.1 s with Nova's Finisher (the join's finding), so its gift is now Range, which nothing else on the path changes (decided with the orchestrator). Before that, a first build gave it only to Projectile Spells, which only raised other Skills' numbers |
| 2, Counts as a Spell | Bursting blade | kill Trigger bursts | Passes: each kill spills into the Pack. 4.8 s became 4.3 s (3.8 s in the Dungeon) | kept |
| 2, Lance | Pin | 200% more Knockback, +0.3 s Stagger | Passes: Enemies are thrown back out of the lance's reach, so the player holds them off rather than clearing fast (Lance 9.2 s, Pin 10.1 s) | kept |
| 2, Lance | Scythe | the lance swings all round (Sweep to 360°), 100% more Cooldown | Passes: one long slow circle. Cleared in 4.3 s with 6 swings, against Lance's 9.2 s with 20 | kept |
| 3, line | Blood rush | kill Trigger gives "Melee Skills have 40% less Cooldown" for 3 s | Passes, just: the player goes for the weakest Enemy to keep the rush. Lance → Pin went from 10.1 s to 8.9 s | kept, changed: less, not reduced |
| 3, line | Hop and strike | Synergy, Movement Skills: a landing Trigger gives "Melee Skills have +1320 Sweep" (all round, even under the lance's 75% less) for 1.5 s | Passes: hop, then swing. Checked in the test: Teleport and Leap carry the gift. The bot doesn't hop | kept |

Unbuilt alternatives: **Riposte** (a kill Trigger gives "Movement Skills have 50% less Cooldown" for 2 s: kill, then hop to the next); **Cleaver** (adds Pierce-like through-hits: needs a new rule); **Execution** (more Damage below a Health share: needs a new number).

## Fireball

As built (workshopped on `claude/skill-tree-fireball`):

```text
L2 Wide swings ───────────┬ L3 Scorching swings | Smother ──────┐
L2 The ball pierces ──────┼ L3 Lance of fire | Searing line ────┼ L4 Volley | Meteor
L2 Swing after the ball ──┴ L3 Fire then steel | Close throw ───┘
```

Fireball is the far, heavy throw (4 s Cooldown, Range 10, 20 Damage against 50 Health): its three
paths are three ways to use it. Wide swings makes it support for a Melee player, The ball pierces a
line through many, and Swing after the ball a throw followed by a fight where it landed. Played
with the loadout bot (below, "Across Skills"): the sandbox Pack grown to 24, kills at 10 s and at
30 s, with the Attack and alone. Alone, a single ball kills nothing in 10 s (three hits a zombie),
so the 30 s count is the measure there.

| Skill level, follows | Branch | Made of | Branch test, and what the bot showed | Kept / replaced |
|---|---|---|---|---|
| 2, line | Wide swings, The ball pierces, Swing after the ball (today) | | With the Attack each makes 11 kills at 10 s | kept |
| 3, Wide swings | Scorching swings | Synergy: Melee Skills burst on kill | Passes: the wide swing's kills spill into the Pack. With the Attack, 11 kills became 13 | kept |
| 3, Wide swings | Smother | +1 s Stagger, 50% less Damage | Passes: the ball stops being a killer and holds a Pack still for the blade, support taken further. With the Attack about level (11), alone almost nothing, as meant | **replaced** "Fire blade" (Synergy: Melee Skills count as Spells). It changes only which other Skills' gifts reach the Attack; in play nothing changed (11 kills, the same as Wide swings alone) |
| 3, The ball pierces | Lance of fire | 100% more Range and Projectile speed | Passes: a line down a whole corridor from out of reach. The bot's Pack surrounds it, so no change (11) | kept |
| 3, The ball pierces | Searing line | its kills burst | Passes: every Enemy the line kills spills sideways, so the line grows wide where it kills. Bursts went from 0 to 2 a second alone | **replaced** "Ends with a bang" (bursts where the ball ends): Blast and blade and Meteor burst there too, three Branches doing one thing, and on a piercing ball the end is past the Pack |
| 3, Swing after the ball | Fire then steel | where the ball ends, Melee Skills burst on kill for 3 s | Passes: throw, walk in, and the swings spill. With the Attack 11 became 12 | kept |
| 3, Swing after the ball | Close throw | 60% less Range, 50% less Cooldown | Passes: the ball lands at your feet every 2 s, so the swing-all-round it gives stays up while you fight: the throw becomes part of the fight. With Meteor, 15 kills at 30 s alone, the best Fireball path | **replaced** "Blast and blade" (bursts where the ball ends): the same Modifier as Ends with a bang, and Meteor's burst made it a third copy |
| 4, line | Volley | +2 Projectile count, 25% less Damage | Passes: three balls fan out, three lanes held (Smother), three lines (The ball pierces), or three landing spots, so the swing-all-round gift comes from wherever a ball ends (it is held once, not three times). Alone at 30 s: 2 on Smother, 10 on Searing line, 8 on Close throw | kept, adjusted: at 50% less Damage, Volley killed 0 to 1 alone at 10 s on every path while Meteor killed 7 to 11, so it was never the pick; at 25% less, the three balls carry 2.25 times one ball's Damage, against Meteor's 2 times every 1.5 times as long |
| 4, line | Meteor | 100% more Damage and Burst radius, bursts where it ends, 50% more Cooldown, 40% less Projectile speed | Passes: a slow, rare blast; now the one Branch on the tree that bursts where the ball ends. Alone at 30 s: 11 on Smother, 12 on Searing line, 15 on Close throw | kept |

Volley and Meteor across the three paths. On Wide swings, Volley holds three lanes with Smother,
and Meteor turns a support ball back into a blast. On The ball pierces, it is three lines or one
line ending in a blast. On Swing after the ball, it is three spots the gift can come from or a blast at your feet.
Meteor kills more in every path the bot played; Volley's use is reach across a wide Pack, which
the bot, standing in a ring of Enemies, doesn't measure. So "worth choosing on all three paths" is
met on paper (2.25 times a ball's Damage a throw, against Meteor's 2 times every 1.5 Cooldowns,
about 1.33) and not shown in play; on Swing after the ball → Close throw, Meteor is plainly the
pick (15 against 8 kills at 30 s alone). Left for the developer to play.

Smother passes on argument only: the bot showed no change (11 with the Attack), as it showed for
Fire blade; the difference is that Smother changes what the ball does to a Pack, which the bot's
kill count can't see, and Fire blade changed nothing about the ball.

Three Branches burst on kill: Scorching swings (the Melee swings, always), Fire then steel (the
Melee swings, for 3 s where a ball ends) and Searing line (the ball's own kills). They sit on three
different paths and never meet.

Rejected: Fire blade, Ends with a bang and Blast and blade (above); Volley at 50% less Damage.

Unbuilt alternatives: **Fire trail** (the ball leaves burning ground along its line: needs damage
over time). **Bouncing ball** (+1 Chain and no Pierce, from Enemy to Enemy: Chain is a Projectile
number already, but a ball that both pierces and chains needs a rule for which one wins).
**Kindling** (a Fireball hit gives "Melee Skills have 50% more Damage against it": needs a
Modifier on an Enemy).

## Teleport

As built (content-a):

```text
L1 Arrival burst ─────┬ L2 Crater | Stunning arrival ┐
L1 Departure burst ───┼ L2 Parting shot | Smoke ─────┼ L3 Double hop | Trail
L1 Swing all round ───┴ L2 Long whirl | Blink strike ┘
```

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

## Spark

As built (content-a, solo):

```text
L2 Three bolts ───┬ L3 Piercing bolts | Crackle ─┐
L2 Long chain ────┴ L3 Chain's end | Overcharge ─┴ L4 Rapid | Fork lightning
```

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

Spark across Skills: Long chain → Overcharge → Rapid is 0.36 s; with Nova's Finisher on it is 0.18 s for a moment. (Spell blade no longer shortens a Cooldown.)

## Shards

As built (content-a, solo):

```text
L2 Ring of shards ── L3 Bone wall | Grinder ──── L4 Chaining ring | Bone burst
L2 One spear ─────── L3 Twin spears | Spear burst ─ L4 Javelin | Impaler   (never meet)
```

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

## War cry

As built (content-b):

```text
L2 Swing all round ─ L3 Bloodbath | Wide circle  ┐
L2 Restless ──────── L3 Hit and run | Slipstream ┴ L4 Spell cry | Rallying cry
```

| Follows | Branch | Made of | Branch test, and what the simulation showed | Kept / replaced |
|---|---|---|---|---|
| Swing all round | Bloodbath | the cry also gives "Melee Skills burst on kill" for 6 s | Passes: you cry, then dive in, so each kill spills over. Cleared in 8.7 s; swing all round alone took 12.9 s. The Attack's kills only: Leap kills with its Burst, and nothing a Burst kills bursts. | Kept |
| Swing all round | Wide circle | the cry also gives "Melee Skills have 50% more Range" for 6 s | Passes: you spin from the Pack's edge instead of its middle. Cleared in 5.7 s at 100%, so it was cut to 50%: 7.1 s. | Replaced "Short fury": a Timed Modifier's time (`lasts`) isn't a number Modifiers change, so the cry can't be made shorter; and War cry at 6 s with its 6 s cry would never drop, so it would be up all the time. |
| Restless | Hit and run | the cry also gives "Movement Skills burst where they land" for 6 s | Passes: Teleport becomes the blow. Only Teleport: Leap bursts where it lands already, and its landing Triggers only give. The bot teleports blindly and gave no clear signal (16.5 s against restless's 13.4 s). | Kept; not verified in play |
| Restless | Slipstream | the cry also gives "Movement Skills burst where they depart" for 6 s | Passes: you get out of a Pack and leave a blast in it, with Leap or Teleport. 11 kills at 10 s, cleared in 15.2 s. | Replaced "Movement Skills have 100% more Range": numbers on another Skill, and the bot scored it worst (30.8 s), teleporting past the Pack. |
| (on the line, 4) | Spell cry | the cry also gives "Spells burst on kill" for 6 s | Passes: a caster cries before a volley. 8.1 s with Fireball on the Bloodbath path. | Replaced "Spells have 30% reduced Cooldown": that only raised another Skill's numbers. |
| (on the line, 4) | Rallying cry | for 12 s the cry gives "a kill gives the cry anew" (a kill Trigger carried by a Timed Modifier) | Passes: you keep killing to keep the cry up. It renews the cry's own gift (Melee Cooldown and Damage), not the path's Branch gifts. 7.5 s on Bloodbath (8.7 s without it), 7.0 s on Wide circle (7.1 s without). | Kept. A Timed Modifier can't give itself (the file would refer to itself), so the window is 12 s after the cry, not "as long as the killing does". |

Unbuilt alternatives: **Battle stance** (the cry roots you and doubles the cry's Damage; needs a
Modifier that stops walking). **Echo** (the cry repeats after 3 s; needs a delayed Trigger).
**Taunt** (Enemies within reach walk to you; needs a Modifier that steers Aggro).

## Nova

As built (content-b):

```text
L2 Shove ──── L3 Wall of force | Stun ─────────┐
L2 Finisher ─ L3 Execution | Rolling thunder ─┴ L4 Quick pulse | Aftershock
```

| Follows | Branch | Made of | Branch test, and what the simulation showed | Kept / replaced |
|---|---|---|---|---|
| Shove | Wall of force | 100% more Burst radius | Passes: a panic button that clears the screen around you. With the Attack it slowed the kill (31.4 s against 26.9 s for shove alone): it pushes Enemies out of the Attack's reach, as meant. | Kept |
| Shove | Stun | 200% more Stagger, 100% less Knockback | Passes: they stand still around you for 1.5 s while you swing. With the Attack 21.9 s, the best of the shove paths. | Kept |
| Finisher | Execution | 100% more Damage, 50% less Burst radius | Passes: a close kill tool that feeds Finisher. 6 kills at 20 s alone, against Finisher's 0. | Kept |
| Finisher | Rolling thunder | a Nova kill gives "Spells have 50% more Burst radius" for 5 s | Passes with Quick pulse: kills chain outward, 16 at 20 s, the best Nova path. At 3 s it ran out before Nova's 5 s Cooldown, so it was lengthened to 5 s, reaching the next pulse. Alone at level 3 the bot still got 0 kills at 20 s (12 at 30.5 s, against 35.6 s at 3 s): borderline until Quick pulse. | Replaced "Feeding" (Melee Skills get the Finisher's gift): that only raised another Skill's numbers. A kill burst can't stand in: nothing Nova kills bursts. |
| (on the line, 4) | Quick pulse | 50% less Cooldown, 30% less Burst radius | Passes: Nova becomes a pulse you keep firing. 12 to 15 kills at 20 s on the Finisher paths. 40% less radius left Execution at 1.05 wide, so it was set to 30% (1.2). | Kept, adjusted |
| (on the line, 4) | Aftershock | Nova gives "Spells burst where their projectile ends" for 3 s | Passes: Nova, then a Fireball volley that bursts. 12 at 20 s with Fireball, against 5 without. | Kept |

Unbuilt alternatives: **Implosion** (pulls Enemies in; needs a negative Knockback that Stagger
honours). **Delayed nova** (bursts again 1 s later; needs a delayed Trigger). **Nova on move**
(Movement Skills burst at departure as Nova; a Synergy, but it gives Teleport Nova's numbers, which
isn't how Synergies work).

## Leap

As built (content-b):

```text
L2 Kick off ── L3 Twin quake | Rebound ────── L4 Stunning landing | Leap and cleave
L2 Long leap ─ L3 Meteor landing | Skirmisher ─ L4 Far strike | Light feet   (never meet)
```

| Follows | Branch | Made of | Branch test, and what the simulation showed | Kept / replaced |
|---|---|---|---|---|
| Kick off | Twin quake | 50% more Burst radius | Passes, narrowly: both Bursts cover a Pack, so you leap from one side across it. 16 at 20 s, against kick off's 13. | Kept |
| Kick off | Rebound | 50% less Cooldown, 50% less Range | Passes: short hops in and out every 2.5 s, a Burst at each end. 14 at 10 s, the best Leap path. | Replaced "Spring" (Movement Skills 75% less Cooldown for 1 s from the departure): Leap's own Cooldown is set before its departure, so it only helped Teleport. |
| Kick off (4) | Stunning landing | +0.7 s Stagger | Passes: Enemies stand where you land, for the next hop. Kills about level with Twin quake (13 to 16 at 20 s). | Kept |
| Kick off (4) | Leap and cleave | landing gives "Melee Skills swing all round" for 3 s | Passes with the Attack: land and spin. With Rebound 13.5 s. | Kept |
| Long leap | Meteor landing | 200% more Burst radius, 100% more Cooldown | Passes: a rare, wide blow from afar. 12 kills at 20.4 s alone, against long leap's 35.8 s. | Kept |
| Long leap | Skirmisher | 50% less Cooldown, 50% less Damage | Passes: Leap becomes getting around, every 2.5 s. Fewest kills (3 at 20 s), as meant. | Kept |
| Long leap (4) | Far strike | 100% more Damage, 50% more Cooldown | Passes: a heavier blow. On Meteor: 14 at 20 s. | Adjusted: briefed with less Burst radius, which on Skirmisher left 0.5, and Leap's Landing spot backs off Enemies, so it hit nothing (0 kills). |
| Long leap (4) | Light feet | landing gives "the Attack has 50% less Cooldown and 50% less Damage" for 2 s (filter: the Attack tag) | Passes with the Attack: land, then a flurry. 85 swings in 18.9 s (at 75% less, to Melee Skills). Changed after the join: Leap is a Melee Skill too, so "Melee Skills" quickened Leap's next jump (0.62 s, a loop). The Attack tag reaches the Attack and not Leap, and 75% less put the Attack alone at 0.1 s, so it is 50% (0.2 s). | Replaced "Movement Skills 75% less Cooldown" from the landing: Leap's own Cooldown is set already, so it only helped Teleport. |

Unbuilt alternatives: **Bounce** (Leap again within 1 s for free; needs a Trigger that resets a
Cooldown). **Ground slam trail** (bursts along the arc; needs a Trigger in flight). **Carry**
(takes the nearest Enemy with you; needs moving another Character).

## Raise

As built (content-b):

```text
L2 Slam down ────── L3 Crater | Relentless ─ L4 Shock rise | Killing ground
L2 Bursting kills ─ L3 Big bursts | Frenzy ── L4 Soul link | Bone guard   (never meet)
```

| Follows | Branch | Made of | Branch test, and what the simulation showed | Kept / replaced |
|---|---|---|---|---|
| Slam down | Crater | 100% more Burst radius | Passes: every raise is a wide aimed blow. 12 at 20 s, against Slam down's 10. | Kept |
| Slam down | Relentless | 50% less Cooldown, 30% less Damage | Passes: put down every 2 s, Raise becomes the throw. 13 at 20 s. | Kept |
| Slam down (4) | Shock rise | +0.8 s Stagger | Passes: Enemies stand while the Ally strikes. About level (12 at 20 s): it holds rather than kills. | Kept |
| Slam down (4) | Killing ground | after the Ally rises, Spells burst on kill for 3 s (anywhere, Raise's own kills too) | Passes: raise, then Fireball into it. 15 at 20 s with Fireball, against 10 without. | Replaced "Spells have 50% reduced Cooldown": that only raised another Skill's numbers. |
| Bursting kills | Big bursts | 100% more Burst radius | Passes: put the Ally deeper into a Pack. 14 at 20 s, against 12. | Kept |
| Bursting kills | Frenzy | 40% less Ally cooldown, 30% less Damage | Passes: more kills, so more Bursts. 14 at 20 s. | Kept |
| Bursting kills (4) | Soul link | an Ally kill gives "Spells burst where their projectile ends" for 3 s | Passes: the Ally's kills turn your Fireballs into blasts, so you raise, then throw at its fight. 12 kills by 9.5 s and 16 at 20 s with Fireball, against 14. | Replaced "Spells have 50% reduced Cooldown": that only raised another Skill's numbers (15 at 20 s). |
| Bursting kills (4) | Bone guard | +0.5 Knockback, +0.4 s Stagger | Passes: it holds Enemies off you. At +1 Knockback it halved the Ally's kills (7 at 20 s), chasing what it had pushed away; at +0.5 it got 13. | Kept, adjusted |

Crater and Big bursts are the same Modifier, on paths that never meet: on Slam down it widens the aimed blow, on Bursting kills the spill-over.

Unbuilt alternatives, needing new machinery: **Horde** (two Allies at a time). **Bodyguard** (the
Ally stays beside you and strikes only what comes close). **Corpse burst** (the Ally bursts when it
sinks: a Trigger at its sinking).

## Across Skills, once joined

Played on `claude/skill-trees-all` with a scratch bot (not committed): the Attack and four other
Skills on the bar, each at its highest Skill level on a chosen path, against a sandbox Pack grown to
24. It walks at the nearest Enemy, presses every Skill the moment it is ready, and reads out the
shortest Cooldown each Skill got, the most Projectiles alive at once and the most Bursts in a second.
Ten loadouts, chosen for the gifts several trees give: "Spells burst on kill" (Spell cry, Killing
ground), "Melee Skills burst on kill" (Bloodbath, Scorching swings, Blink strike, Fire then steel),
"+2 Projectile count" (Volley, Three bolts, Fork lightning's fan) and every Cooldown cut.

Nothing was changed. Kills never chain (nothing a Burst kills bursts), and no combination moved the
bot's kills much. What it found, for the developer to judge:

- **Light feet quickens Leap itself.** Leap is a Melee Skill too, so the landing's "Melee Skills have
  75% less Cooldown" for 2 s covers the next Leap, and each landing gives it anew: on Long leap →
  Skirmisher → Light feet, Leap goes every 0.62 s from the second jump on (0.38 s with the Attack's
  Blood rush). The workshop thought Leap's own Cooldown was out of its reach.
- **Shards' ring of 24 near the floor.** Grinder (0.75 s), the Attack's Spell blade (0.38 s) and
  Nova's Finisher bring the ring to 0.19 s; with Spark's Overcharge too, 0.1 s. At most 25 shards
  are alive at once (Grinder halves their reach).
- **The Attack at the floor**: Counts as a Spell → Spell blade → Blood rush is 0.12 s on its own,
  and Finisher's 50% reduced takes it to 0.1 s. Finisher is the one Cooldown gift still "reduced".
- **Aftershock on the ring**: Nova's "Spells burst where their projectile ends" bursts every shard,
  24 Bursts a ring, up to 49 a second with Grinder. 14 kills at 20 s against 12 without.
- **Teleport at the floor** with War cry's Restless and Double hop, as content-a noted.
- Projectiles: at most 30 alive at once (a ring of 24 with Fork lightning's +2, Spark and Volley).

### Decided after the join (orchestrator, branch `claude/skill-tree-fireball`)

- **Finisher is "less"**: "after a Nova kill, Spells have 50% less Cooldown for 3 s". Alone it
  halves a Cooldown as before; it no longer adds up with War cry's 50% reduced to reach 0.
- **Spell blade gives Range, not Cooldown**: "a kill gives Spells, this Attack among them, 100%
  more Range for 2 s". Counts as a Spell → Spell blade → Blood rush is now 0.24 s on its own (was
  0.12 s) and 0.12 s with Finisher.
- **Light feet reaches the Attack, not Leap**: "after a Leap lands, the Attack has 50% less
  Cooldown and 50% less Damage for 2 s". The Attack tag is the Attack's and not Leap's, so the loop
  is gone; 50% rather than 75%, because 75% put the Attack alone at the 0.1 s floor.
- **Known and accepted by the orchestrator, for the developer to overrule**: War cry's cry (50%
  reduced) and Finisher (50% less) on a Spell-path Attack make 0.4 × 0.5 × 0.5 = 0.1 s, the floor,
  with no Attack Branch past Counts as a Spell. It is two other Skills' gifts in a short window,
  which is what the floor is for. The cry itself is left as it is.
- **Shards' ring with Grinder and Aftershock is left as it is**: 48 Bursts a second, but 15 kills at
  10 s against 13 for the ring alone and 14 for Spark's Crackle path: it looks dramatic and clears
  about as fast. Grinder's ring with the other gifts is 0.375 s in play; 0.19 s needed Spell blade's
  Cooldown, which is gone.
- **Teleport with Restless and Double hop stands**: on a path without Crater it is 0.0625 s, so the
  0.1 s floor, against 0.125 s for Restless alone. But Double hop halves the Damage, so the arrival
  bursts deal about 10 × half (5 hits' worth a second) against Restless alone's 8: more hops, less
  harm. The bot agrees: 14 Bursts a second against 8, and the same kills (15 against 15 to 16).

Before and after, the same scratch bot (the sandbox Pack grown to 24, the Attack plus the Skills
named, each at its highest Skill level on the path given, 30 s; "shortest" is the shortest Cooldown
a Skill got):

| Loadout | Before | After |
|---|---|---|
| Attack: Counts as a Spell → Spell blade → Blood rush; War cry; Nova: Finisher → Rolling thunder → Quick pulse; Leap: Long leap → Skirmisher → Light feet; Fireball | Attack 0.1 s, Leap 0.19 s; 14 kills at 10 s | Attack 0.1 s (the cry and Finisher, accepted), Leap 0.75 s; 16 |
| Attack; Leap: Long leap → Skirmisher → Light feet | Attack 0.1 s | Attack 0.2 s |
| Attack: Lance → Scythe → Blood rush; Leap: Long leap → Skirmisher → Light feet | Attack 0.12 s, Leap 0.38 s; 14 | Attack 0.24 s, Leap 1.5 s; 12 |
| Attack: Counts as a Spell → Spell blade; Shards: Ring → Grinder → Chaining ring; Nova: Finisher; Spark: Long chain → Overcharge | Shards 0.375 s, Attack 0.2 s; 13 | Shards 0.375 s, Attack 0.4 s; 14 |
| Attack; Shards: Ring → Grinder → Bone burst; Nova: Finisher → Rolling thunder → Aftershock | 48 Bursts a second; 15 kills, cleared at 28.1 s | 48; 15, cleared at 25.8 s |
| Attack; Shards: Ring → Grinder → Bone burst (for comparison) | 13 | 13 |
| Attack; Spark: Three bolts → Crackle → Fork lightning (for comparison) | 14 | 14 |
| Attack; Teleport: Arrival burst → Crater → Double hop; War cry: Restless → Slipstream | Teleport 0.125 s, 14 Bursts a second; 15 | the same |
| Attack; Teleport: Arrival burst → Crater; War cry: Restless → Slipstream | Teleport 0.25 s, 8 Bursts a second; 15 | 0.25 s; 16 |
| Attack: Counts as a Spell → Spell blade; Spark: Long chain → Overcharge → Rapid; Nova: Finisher | Spark 0.18 s; 13 | the same |
| Attack; Fireball: The ball pierces → Lance of fire → Volley; War cry: Swing all round → Bloodbath → Spell cry; Spark: Three bolts → Crackle → Fork lightning | 8 Projectiles at once, 13 Bursts a second; 15 | 7, 14; 15 |

## Most fun paths

- Attack: Counts as a Spell → Bursting blade → Hop and strike.
- Fireball: Swing after the ball → Close throw → Meteor.
- Teleport: Swing all round → Long whirl → Trail.
- Spark: Three bolts → Crackle → Fork lightning.
- Shards: Ring of shards → Grinder → Bone burst.
