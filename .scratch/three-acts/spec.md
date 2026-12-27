# Three Acts

Each Act has two mini-bosses and one finale. Keep all nine Levels of Act I. The approved study starts after Act I. In Godot, keep the same Character, Skills and Satchel through the whole campaign. The one-hour target covers the full campaign.

| Time target | Route | Test |
|---|---|---|
| 0–20 min | Garden gate → Hedge Warden → Heron → The Undelivered | Keep the current Act I route, Skills and letter delivery. |
| 20–26 | Depot → Fishing Quay → Net Sheds | Hookjaw aims a harpoon. Line up a post before the lane locks. |
| 26–33 | Tide Steps | Breakwater sends a wave through the arena. Find its moving gap. |
| 33–40 | Ferry Basin | The Mooring Crab combines the cable and wave. Free the ferry. |
| 40–47 | Depot → Causeway → Route Archive | The Cutter marks its strikes in order. Cross the first lane when it clears. |
| 47–54 | Survey Walk | The Binder alternates rows and columns. Move through a spent lane. |
| 54–60 | Signal Tower → Depot | The Blind Press closes the frame around the folds. Recover the chart to open the map device. |

Dying restarts the current Level beside its Postbox. Leaving the cleared Boss arena banks the first clear and returns to the Depot. The first mini-boss pays 40 Gold and 2 scrap, the second 55 and 3. Replaying a cleared mini-boss in the current Act pays 15 and 1. Each finale pays 80 and 4.

### Mooring Crab

- **Opening.** Sidestep the locked lane. The red disc at the claw punishes standing on the Crab. Follow the green gap when the wave breaks.
- **68% Health.** The second shot aims ahead. A snag cancels the rest of the volley. It exposes the Crab for 2.45 s. Use the other post next time.
- **36% Health.** Two waves. Walk through one gap and save Burrow for the other. The attack pattern changes at the next wind-up, never halfway through a warning.

### Blind Press

- **Opening.** Cross the numbered lanes in order.
- **68% Health.** Move inside the marked frame before the sides clamp down.
- **33% Health.** Six interleaved strikes. Cross spent lanes to reach the rollers.

Both finales take 70% more damage during Recovery. The white dot at the fox’s feet marks where to aim a dodge.

## Workbench

Select a piece, choose a stat and check the before and after values. Each rank adds one effect. Ranks can mix. Replace any one for 15 Gold and keep the others.

| Equipped piece | First choice | Second choice |
|---|---|---|
| Postmark paw | +2 hit damage at rank 1, +1 at ranks 2 and 3 | −0.03 s throw cooldown |
| Candle helmet | +11 health | −2 damage taken per hit |
| Clockwork tail | +12 move speed | −0.2 s Burrow cooldown |

| Rank | Gold | Scrap | Available |
|---|---:|---:|---|
| 1 | 25 | 1 | Depot |
| 2 | 50 | 2 | Depot |
| 3 | 85 | 3 | After the Mooring Crab |

**First purchase.** Two ranks on the paw cost the same as one rank on all three pieces. Take damage and cooldown for faster kills, or spread the upgrades to gain health and movement. A preview shows exactly what each choice changes.

**Spare gear.** Sell a tail for 22 Gold or salvage it for 1 scrap. Sell a socketed paw for 25 Gold, salvage it for 2 scrap, or consume it and 100 Gold to move its Socket to the helmet. Salvaging destroys the Socket. The helmet keeps its upgrades. Swap Compass for Clover freely to trade range for a chance to skip cooldown.

**Boss powers.** Each recipe costs 60 Gold to craft once. Only one can be equipped. Switching is free.

- **Shell** comes from the Mooring Crab. Block 10 damage on the next hit. Recharges in 10 s.
- **Echo** comes from the Blind Press. Every fifth throw fires twice.

## Maps replace Rounds

One map opens one location. Tier 1 clears also award 2 scrap. The Floodgate awards 4. In Godot, reuse the seeded Dungeon layout and Pack placement for the approach, with an arena suited to its Boss. The study plays the arena only. Keep the existing free Dungeon on the title screen separate.

| Destination | Clear reward | Reason to return |
|---|---|---|
| Ferry Basin | 45 Gold and a Clockwork tail | Sell the Spare or keep it for speed. |
| Signal Tower | 50 Gold and a Compass stamp | Increase range. In Godot, three matching loose Stamps already press into one better Stamp. |
| Floodgate | 90 Gold, a socketed paw and an Overprint | The Crab fights across folding lanes. Get a donor and a single-use map. |
| Floodgate Overprint | 90 Gold, a socketed paw and a Clover stamp | +20% Boss speed and +35% Boss damage. Consumes the map. |

Clear the first two in either order. The Floodgate stays open. Optional Seals cost Gold on entry.
Express costs 20 for +20% Boss speed and an extra Compass stamp. Fragile costs 30 for −25% Boss health,
+35% Boss damage and an extra socketed paw. The Overprint replaces the Seal. A failed attempt pays no clear reward.
A player with no Gold or maps can always reopen a plain destination.


## Godot integration

The developer approved the revised playable study on 27 December. This step covers the continuous
campaign and its endgame. The study's Chapter select and Practice are testing aids. Preserve the
title's unsaved Dungeon and the existing postboxes, pause menu, Gear screen and skill choices.

- Keep Act I and its ending. The Depot becomes available after the Undelivered. Start with 3 scrap.
- From the Depot offer the next encounter, the postmaster, Trade, the Workbench and, after Act III,
  the Map device. Return to the Depot after each new Boss or Mini-boss. Save each checkpoint.
- Use three ranks per piece. The paw uses native additive Damage percentages (+20%, +10%, +10%)
  or −0.03 s Carrot Throw cooldown per rank. Speed ranks grant +5% each. Other costs and limits
  match the preview. Only equipped Gear affects combat. A change to a rank keeps the other ranks.
- Use actual Gear and Stamps. Protect worn and unique rewards. Return inserted Stamps when a piece
  is consumed. Never charge for a refused action. The socket transfer takes a one-socket Spare
  and an unsocketed target. The two pieces must be distinct.
- A map has one generated Dungeon and its own Boss arena. The exit after a living player's victory
  pays once. No automatic chain of Dungeons. The old Depth stairs and Rounds retire together.
  Clearing an ordinary Floodgate grants one Overprint. Overprint clears grant Clover instead.
- Keep dialogue optional, with a specific objective per departure. Use one Stat per line.
- Test first clear, replay, loss, return, save and reload, trade, crafting, both map branches,
  Floodgate, Overprint, and the original standalone Dungeon. Inspect landscape controls in Godot.

## Save and combat decisions

- Start fresh on an old version 1 or 2 Save. Only the active game Save is reset. A version 3 Save
  resumes a campaign Level or the Depot. Opening a map spends its cost. On interruption, resume
  at the Depot without a clear reward.
- The first socketed paw follows the same rules as every other Spare. Keep drop weighting as it is.
  Return inserted Stamps. Protect worn Gear, natural parts, starting pieces and unique rewards.
- A damaging hit alerts a surviving Boss or Mini-boss even at range. Leave the Entrance safe until
  approached or attacked. A killing hit never starts the fight.

## Playtest revisions

Keep the campaign, map costs and version 3 Save. Test the following at normal speed and with Express.

- Carrot Throw accepts one press up to 0.15 s early. Keep a drag or stick Aim, otherwise Auto-aim
  when the throw goes off. Recheck readiness and payment then. Repeated taps still give one throw.
  Drop pending input on pause, focus loss, death, replacement or change of Level. Other Skills keep
  their timing. Auto-aim a Throw only at Enemies in sight. Let movement steer an unaimed Burrow
  during the short turn after a throw. Explicit Aim still wins.
- At release the claw hits once. The cable hits only as the tip passes. A wave must leave a gap
  reachable on foot inside the walls. Keep Floodgate strikes clear of the crossing. Make the Binder's
  second pair cut across a retreat. Test both directions. Keep a live warning above a spent mark,
  separate overlapping numbers and show when the frame will close.
- Match sound to the visible action. Distinguish tracking, lock, release and snag. Give the swell and
  wave front their own sounds. Play a short strike as each fold lands, including at the Floodgate.
  Silence cancelled attacks. Keep the existing Sounds volume and pause behaviour.
- Use one sound for a successful Depot transaction. Distinguish Gold, a fitted Stamp, a new rank,
  salvage and a change of power. A refusal never plays a purchase. Pay and sound a clear once.
- Use the folded quay in Act II and the Ferry Basin map. Keep the existing tile shapes, routes,
  active Postboxes and arena dimensions. Keep the comparison key in the village study only.
  Leave the Floodgate in its own light. Check both the approach and the fight at game scale.
- The developer chose the Boss bar with phase marks, Health percentage and a gold +70% countdown.
  Keep the ticket between the controls. Read the marks from the Boss's Skills. Round living Health up
  to a whole percent. Keep the name steady. Show the bonus once, while it applies, and drain the gold
  in time with Recovery. Clear it on death or leaving, including during a snag.
- Increase the Cutter from 400 to 750 Health and from 20 to 24 Damage. Increase the Binder from
  540 to 900 Health. A fox with Rapid carrots alone must be able to win both fights by reading the
  lanes. An upgraded fox that stands still and throws should have to move or use other Skills.
  Keep the two finales and the map Seals at their current strength.
- Keep the front of a mooring post distinct from a spent one. At the Signal Tower, light the edge
  of the room from the lanterns and leave the fold marks clear.
- Show the next two folds, keeping a strike visible until it clears. A clamp counts as the first
  attack. Each number appears at opposite ends so the Boss can cover one without hiding the order.
- A purchase stays in the Satchel without a second pickup cue or a delayed Loot card. A map clear
  still shows cards for the rewards. The whole payout plays one Sound.

## Garden and tower playtest

- Carry the approved Boss bar through Act I. During a Boss's Recovery, including a Mini-boss's,
  give the same +70% Damage and gold countdown as in the other Acts. Drop its Guard on the first
  frame. Guard a rolling or diving Boss while moving, never a Slam. Keep ordinary Enemies unchanged.
  Check the fights with Rapid carrots and with upgraded Gear before settling Health.
- Aim the Heron's Stab down an 8.5 by 1.4 lane for 0.8 s. Show where Feathers and each ring
  of Thorns will fly. Fire 12 thorns at speed 5, 0.55 s between rings. Give the Undelivered's
  Slam a 3.2 radius and 0.85 s warning. Test the fox's feet against the marked lanes and circle.
  Each pass hits once. After a bounce it must clear the fox before it can hit again.
- Give each Act I Boss distinct warnings. End them when the Skill starts or is cancelled.
  Sound each ring, landing and wall strike at contact. Distinguish the Blind Press closing from
  the individual folds that follow.
- At a wall, start the Blind Press's rows on the far side if the near side cuts off escape.
  Keep the cadence, mirror, clamp and number of strikes. Separate the Binder's numbers in
  corners. Check both directions on foot at normal speed and with Express.
- Give the sorting rooms and the route up the Signal Tower their own folded landmarks and
  lighting. Keep paths, sight lines, doors and attack marks clear in the campaign and maps.

## Standing still

- Repeat the Act I test against all nine campaign Bosses and the Bosses at the Map device.
  Start five units away, use Rapid carrots and the same three rare pieces. Aim each throw
  by hand as it comes ready. Keep summons, walls and props. Remove unrelated Enemies.
  The fox must die before the Boss when it stands still. A timeout proves nothing.
- Keep Health, Damage per Hit, Gear and the Recovery bonus unchanged. Change how a failing
  Boss attacks. Every attack must give the fox a fair chance to move. Test that on foot.
- The Hedge Warden marks a spot at the target's feet before each ring of Thorns. When
  the ring flies, thorns erupt once within 0.9 units of the spot. Lock the first spot at
  Wind-up and each following one as the previous ring flies. Leave the marks where they
  were aimed. Skip a hidden or unreachable target. Cancel unspent marks with the Skill.
- Hookjaw fires in volleys. Each harpoon tracks, locks and fires separately. A snag on
  any shot ends the volley and gives the full snag Recovery. The post stays down until
  the other one catches a harpoon. Sidestepping still works. Test both sides of a post.
- Breakwater sends two waves before Recovery. Let the first front clear, then mark the
  next crossing from the fox's new position. Prefer the other side. Keep the full swell
  and a gap reachable on foot. Keep the Mooring Crab and Floodgate patterns separate.
