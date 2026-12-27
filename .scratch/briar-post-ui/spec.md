# Briar Post · Landscape UI redesign

**Design approved · 27 December 2026**

Baseline `bafc3896` on master. The fourth Godot study is the visual reference. It carries forward the third study’s combat HUD, courtyard, Gear and Skill tree. The new Skills screen and automatic Previews complete the design.

| In play | In the courtyard | While paused |
| --- | --- | --- |
| [Combat](#combat) | [Pause and More](#pause-and-more) | [Gear](#gear) · [Skills](#skills) · [Skill tree](#skill-tree) |

**Four decisions after the study take precedence over the pictures.** More replaces Help. Empty comes last in Skills. The Gear comparison scrolls on the right above a fixed action while the fox and grid stay put. Pressing the folded map toggles the live, see-through Map overlay.

This replaces the layouts in [UI overhaul](../ui-overhaul/spec.md), [Pause and Gear](../fox-gear-mvp2/spec.md), [Skill drawer](../skill-drawer-room/spec.md) and the older Skill page studies for these surfaces. Preserve the current game rules, including [changes anywhere, even in a Dungeon](../first-act/spec.md), [one pool of points](../shared-points/spec.md), [Gear and loot](../gear-and-loot/spec.md) and [Three Acts](../three-acts/spec.md). An omitted indicator or a hard-coded example in a picture cannot change what the player owns or can do.

## How the screens fit together

- Pause, Esc or Start opens the courtyard over a stopped game. End this menu session with Resume, Back from the courtyard or an explicit departure in More. A child screen never briefly unpauses the world.
- The chest opens Gear. The fox resumes play. The practice dummy opens Skills. The three Postal tags give the same choices. More is at the top right.
- Gear → Gear Socket → Stamps. Skills → Skill tree → Node → Socket picker where applicable. Back from Gear, Skills or More returns to the courtyard. Keep the parent’s selection, scroll and focus on return from a child.
- Learn remains a separate route from the HUD. A player can inspect and invest in any Skill they have, including one absent from the Skill bar. The Learn screen owns learning.
- The same Character, Appearance, Satchel, Skill bar and Build back all views. Changes take effect through their existing owners and follow the existing Save rules. No Apply step on exit. No parallel inventory, saved menu history or Save migration.

## Shared presentation and controls

The player should be able to recognise the fox courier’s world with the captions covered. Let the paintings, ink and cut paper carry the personality. Give the player’s hands and the action the moving parts.

| Part | Direction |
| --- | --- |
| World and paper | Sunny garden for Pause and the equipped fox. Dark blue garden behind the tree and the fan. Cream paper for comparison and inspection. Keep light behind text even when the picture underneath is busy. |
| Header | Navy cloth, one stitched seam, red and blue airmail trim, blue Back seal, left-aligned title. Level and five Experience pips plus remaining points on Skills and the Skill page. Gold on Gear. |
| Ink and colour | Navy `#183561`, dark ink `#192F42`, paper `#FFF3D7`, blue `#254C80`, vermilion `#BD3926`, gold `#FFCE66`, green `#146652`. Vermilion marks the main action. Green checks mark what is in use. Gold draws attention to a selection or invested path. Pair colour with shape, mark or words. |
| Type | Sturdy slab serif for names, headings and large actions. Rounded bold sans for instructions, numbers and descriptions. At reference size aim for 45 units for page titles, 32–35 for names, 25–31 for actions and 20–25 for body copy. Use project-cleared fonts with the needed glyphs. Wrap names before shrinking. |
| Depth and motion | Small paper shadows, clipped corners, perforations, wax and occasional printed leaves. Keep type straight. Pressed paper sinks a few units and releases promptly. Keep feedback local to a press, hit, assignment, rank or equipment change. No idle bobbing, swaying labels, repeated sparkles or staggered entrances. With reduced motion, place things immediately and retain their state marks. |
| Sound | Use the game’s existing button, focus, action and refusal sounds once per event. Previews remain silent. A scroll past ten entries triggers no series of selection sounds. |

Follow [Briar Post](../../docs/adr/0005-briar-post.md) and the [art guide](../../docs/art/ART_DIRECTION.md). The captures are design evidence only. Use separate game controls, live text and replaceable, cleared prints. Keep the HUD sharp with either world resolution. The study’s system fonts, backgrounds, painted fox and sample text confer no shipping rights or final art approval.

### Landscape and reach

- The pictures use a 1136 × 640 drawing surface. Coordinates below are guides in that space. Use the game’s expanding landscape canvas, [SafeArea](../../ui/safe_area.gd) and [Theme](../../ui/theme/sticker.tres). Respect the greater side inset on both sides, the top and bottom insets and the 24-unit margin. Bleed scenery to the edges.
- Give every action at least 72 × 72 units of usable space or an equivalent circular target. Extend the hit region around small art. Keep neighbouring regions disjoint. A small close mark, Gear Socket and Undo need the same care as Equip. Scrollable text must not push an action below the screen.
- On wider phones, give the open world and middle content the spare space. Anchor the outer controls to the safe corners. On tablets, keep thumb reach and use the height for more rows. Keep art in proportion. If height is tight, reduce ornamental space first, then scroll content within its column. Leave headers and primary actions reachable.
- A press belongs to its initiating finger. A swipe or cancelled touch never also selects, assigns, equips or invests. Stop a moving list on contact. Consume the release which opened or closed a screen. Decorative paper never takes input. Ignore menu shortcuts taken by the Console.
- Match the [Device in use](../../GLOSSARY.md). A tap hides controller focus. Controller navigation reveals focus and the appropriate Controller hints and Button badges. Keep focus visually distinct from selection and equipped checks. Back means B, Esc or Start in the pause stack. The visible header arrow follows the rules for each page below.

## Combat

![Combat with movement, aimed Burrow, a cooling Skill and the folded map](screenshots/combat.jpg)

**Read the fight first.** Keep the middle clear for the fox, Wind-ups, targets and Landing spots. The art shows one instant during a drag. Neither the route drawn on the map nor the enemy positions are fixed.

- **Top left.** Square Pause, the fox portrait and a red Health strip with readable current Health. Preserve the Level badge, Points badge, five Experience pips, Gold when held and the Learn button when due. Keep recent damage, low Health and level gains legible. Reserve the top middle for the active Tip, Banner or Level up.
- **Top right.** In a Dungeon the entire folded Minimap is the Map button. Tap to show the [Map overlay](../../ui/map_hud.gd) under the controls. Hide the small map and leave a latched folded control in reach to close it. Keep the clear zone around the player, camera orientation, Explored cells, Fog of war and Map reach. Movement, aiming, attacks and enemies continue. Tab and controller Back still toggle it. Hide both maps outside a Dungeon.
- **Left thumb.** The Touch stick appears at the first free touch on the left half, clear of the HUD. Preserve its existing movement response. The right thumb can cast at the same time.
- **Right thumb.** Share one layout between the combat Skill bar and Skills. Use the five positions below in the same order. Keep the centres fixed through Cooldown, assignment and pickup. A large red wax envelope identifies Attack in the main slot. A different Skill there uses its own picture at the larger size. Small slots use round paper rims. Show hatched paper for Empty.

| Slot | Main | 2 | 3 | 4 | 5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Centre x | 973 | 811 | 836 | 918 | 1020 |
| Centre y | 492 | 510 | 406 | 341 | 339 |
| Reference touch diameter | 120 | 92 | 92 | 92 | 92 |

Reserve room for Pick-up before anchoring the group. The gap inside this tighter fan is too narrow for a 72-unit button. A working reference centre is **(1060, 425)**, between the upper-right edge of the main slot and the right edge of the screen. Check the edges with the controller badge present. Never move a Skill when a Drop comes into reach.

**Fit example.** For a 24-unit margin on this canvas, place the 178 × 72 Undo target at (945, 580) and move the whole group up 16 units in both views, including the reserved pickup position. This leaves 8 units between the main touch circle and Undo. Keep that space when Undo is absent. Calculate the common offset from the safe rectangle on each device.

**Activation follows the Skill’s Aim mode.** Keep Auto-aim for a tap, hold and steer for Attack, direction for Line and a ground marker for Spot. Show the real allowed path and endpoint. After aiming out, dragging back onto the originating slot and releasing cancels. Retain the current deadzone, Range, line of sight, early Carrot Throw timing, payment and readiness rules. One held Skill and another thumb’s permitted action can coexist. Only one drag aims a Skill waiting for lift.

Darken a cooling picture under a sweeping wedge and show time left. Keep held, ready-again, unaffordable and Super carrot states distinct. Duplicate slots reflect the same Skill and Cooldown. A changed slot, lost finger or loss of focus ends the affected input. Pause drops pending throws and aims. A held repeating Skill resumes only under the existing continuous-hold rule. A release while paused never fires.

**Context wins on touch-down.** Preserve the main slot’s current interaction with a Reachable and spend that whole touch. Pick-up takes the named Drop. Keep Boss name, Health, phase marks and Recovery bonus clear of both thumbs along the bottom. Preserve world Health bars, Floating numbers, Beams, Drop names, Reach hints and enemy warnings. Test these together in a fight.

## Pause and More

![Courtyard with chest, resting courier and practice dummy. The final top-right button reads More.](screenshots/pause.jpg)

**Replace Help with More in this frame.** There is no Help toggle. The game’s Tips remain available through More.

- Cover play with the garden courtyard. Place the open chest, seated fox taking a break and straw dummy from left to right. Preserve the tea break pose, the slotted feet and contact shadows. Show the player’s current Headwear, casting paw and Back. The study uses one fixed illustration. The game must update the fox after a change.
- Align Gear, Resume and Skills under their subjects, centred near x 236, 568 and 902 at y 523. Use cream paper for the outer actions and a larger red Resume in the middle. An object and its caption are one logical action with two hit regions and one focus stop. Tapping the garden between them does nothing.
- Place the Level badge and five Experience pips at the top left. Show unseen Gear by Gear and points left by Skills when the counts are positive. Keep them clear of the art and targets.
- **More** opens the existing page in the same paper treatment. Keep Sounds, Music, Tips, the Seed when supplied, and the game’s current departure label and destination, including Back to title or Back to Depot. Back from More returns to Pause without departing. Preserve setting persistence and the existing departure and Save paths.
- Start controller focus on Resume. Left and right reach Gear and Skills. Up reaches More and down returns to the previous action. A activates, B resumes from the courtyard. Returning from a child restores its opener. Update Tip arrows to point at the actual controls.

## Gear

![Gear with the worn fox, a mixed grid, a selected cap and its comparison](screenshots/gear.jpg)

[Long power](screenshots/gear-long.jpg) · [Changed Appearance and a second comparison](screenshots/gear-swap.jpg)

**The fox always tells the truth about what is worn.** Tapping a Spare changes the comparison alone. Only an explicit action changes the Appearance and Stats.

| Region at reference size | Contents and behaviour |
| --- | --- |
| Left, x 0–334 | Keep the equipped fox large beneath the garden arch. Preserve Joins, Cut edge, shadow and foot. Head, Paw and Back show the three worn choices, including bare head or natural parts. Press one or the matching part of the fox to select and reveal that worn choice in the grid. |
| Middle, x 334–727 | A single mixed grid, three across and about four rows visible. Group by Headwear, casting paw and Back. Keep matching kinds together and rarer pieces first within a kind. Preserve each rolled piece’s identity. Show checks on worn choices, the double paper edge on the selection, Rarity, Gear Socket and unseen marks. Keep the count meaningful as the grid grows. |
| Right, x 727–1136 | A single paper comparison. Scroll only its contents while reading them. The fox, grid, header and bottom action stay fixed. A separate swipe within the grid browses more pieces without scrolling the comparison. |

**Selection.** The grid labelled Inventory shows Gear from the Satchel. Show Gold at the top. Count actual owned pieces, including worn Gear, once each. Bare head and natural parts are available choices and add nothing to that count. Retain the loose Stamp count. Open on an unseen piece when applicable, otherwise the worn choice for the last area. A focused or tapped tile selects that exact piece. When selection changes, reset the comparison to its top. Keep the grid anchored to the selection through a refresh.

**Comparison, in reading order.** Area, full rolled name, Rarity, relevant power and bonuses, then the worn piece under Replaces. Include its power. Show current and resulting values for damage, critical chance, critical damage, cooldown, health, armour, speed and health per kill, one Stat per line. Use signed changes and words alongside colour. Include ranks, Gear Sockets and their contents. An already worn choice says Equipped and shows current values. Allow long names, translated copy and two pieces of the same kind with different rolls. Nothing scrolls behind the action.

**Commit.** Equip puts on the selected Spare. Remove restores bare head, natural paw or natural tail. There is no Remove on a natural choice. Refresh checks, comparison, Stats and Appearance together. Hold the Confirmation stamp after Equip until selection changes. Two quick presses at the same place cannot reverse the action. Leave the selected piece in view and return to Pause wearing it.

**Stamps.** Press a Gear Socket to show its contents and loose Stamps in the middle. Keep the owner and Socket identifiable. Use the existing order, grade stars, copy counts and conditions for Stick in, Take out and Press. Moving between Sockets stays on the same piece. Back restores that piece, grid position and comparison. Keep Workbench upgrades, trade, salvage and crafting in the Depot.

**Controller.** Focus follows the grid and scrolls the selected piece into view. Retain shoulder access to areas or Sockets, A for the shown action, X for a Gear Socket and Y for Press where available. Make the full comparison scrollable with the controller as well. B closes the Socket first. A Console change or a vanished piece must refresh the selection before accepting another action.

## Skills

![Skills with named rows, a playing film and the five combat positions](screenshots/skills.jpg)

[After assigning Carrot Rain](screenshots/assign.jpg) · [Paused film](screenshots/paused-film.jpg)

**Choose a Skill, then choose its place.** This reverses the old slot-first flow. The dummy opens this screen directly. The recorded Preview replaces the practice encounter.

1. **Browse on the left, x 0–338.** Show All skills and the number the player has. Each learned or otherwise owned Skill appears once, including Attack and any unslotted Skill. Use named, perforated pictures in rows about 106 units high. Show points already invested when positive, a green check for a Skill present anywhere on the bar and cream paper around the selected row. The count excludes Empty.
2. **Inspect in the middle, x 338–744.** Show the selected name, an approximately 360 × 202 film, base Cooldown and Range when meaningful, a short effect description and the red Skill tree action. Use the actual Skill data. For a Skill with no Nodes, use a short control cue in the space instead of an inactive tree action. Attaching an empty tree resource does not count as having Nodes.
3. **Assign on the right, x 744–1136.** Name the selected Skill above the same fan used in combat. Ring every slot already holding it. Pressing a destination replaces only its contents, immediately. There is no drag requirement, practice cast or confirmation dialog. A displaced Skill remains in the drawer. Duplicates are allowed. A press on an identical assignment changes nothing.
4. **Clear.** Append **Empty** after the final Skill, even when every slot is full. Selecting it stops the film and replaces the middle sheet with a hatched slot and a clear instruction. Hide the tree action. Tap any slot to clear it, including the main slot. Selecting Empty alone leaves the bar untouched. Clearing an empty slot is a no-op.
5. **Undo.** After a real change, show Undo below the fan without moving any slot. Restore one previous assignment or clear per press, most recent first. Remove Undo when the history is exhausted. Browsing and visiting a tree preserve it. Exiting Skills for Pause ends this history. A change to the bar outside this view invalidates stale history. Undo never changes points, Gear, learning or elapsed Cooldowns.

Open on the last selected Skill if still available. On a first visit prefer Carrot Throw when owned, then the main slot’s Skill, then the first owned Skill. Keep a valid selection in view. With no owned Skills show Empty alone. Returning from a Skill page restores the same row, scroll offset and updated counts. The header counts **points left**. A row counts **points spent on that Skill**.

**Growth.** Show part of the next row where possible and a visible gold position marker while there is more to scroll. Support swiping, dragging the marker and a mouse wheel. Render the visible range with a small buffer. Scrolling past a row does not select it or start its film. The chosen Skill stays available in the middle even if its row scrolls away. No seven-Skill limit.

**Controller.** Up and down browse rows. A on a row enters the fan, starting on a matching slot or the main slot. Direction chooses a destination and A assigns. B cancels choosing a destination and returns to the row. From the list B returns to Pause. Retain Y to open an available tree. Make Undo and film pause reachable, with Controller hints reflecting the current action. Moving focus alone never changes a slot.

## Skill tree

![Carrot Throw overview with a shared pool of points and two paths into Bunch](screenshots/tree.jpg)

[An inspected Node with an automatic Preview](screenshots/preview.jpg) · [Locked Node](screenshots/locked.jpg) · [Refund affecting Bunch](screenshots/refund.jpg) · [Carrot Rain layout](screenshots/rain-tree.jpg)

**Keep the approved map.** Use the dark garden, readable Skill title, Level badge, Experience and remaining points. Place the root on a red seal. Use authored Node positions and Connections. Fit the whole tree with labels when possible. For a larger tree open on the root and first choice, then allow panning in both axes. Preserve readable targets instead of shrinking the entire tree.

| State | Visible result |
| --- | --- |
| Root | Skill picture. Inspect for the Skill’s own film and current numbers with the Build applied. No point actions. |
| Invested | Solid gold paths along satisfied Connections between invested Nodes. Gold Rank tab. |
| Available | Pale dashed path, full-contrast picture and current / maximum Rank. |
| Locked | Muted dashed path and lock mark. Still inspectable. Give all alternative requirements by name and required Rank. |
| Travel node | Smaller circle with the actual step below. Show current and next values in the panel. Keep its touch target large. |
| Socket | Square shape. Show its Support or vacancy. Once invested, use the existing Socket picker and its explanations. |
| Selected | Bright ring independent of Rank or eligibility. Move just enough of the tree to place it left of the panel. |

**Inspection.** Tap a Node to open the paper panel from x 722 to the right edge. Show its title, close mark, Preview or icon, effect, Rank, relevant numbers, requirement or refund, then actions. Long content scrolls above the actions. A different Node replaces the contents. Dragging the exposed tree keeps the panel open and never presses a Node on release. Tap blank map space or × to dismiss the panel. The header arrow returns straight to Skills. Controller Back closes the picker or panel first, then the page. Return focus to the inspected Node.

**Points.** Invest 1 spends one shared point when the Node is open and below its maximum Rank. At maximum show Max rank. At zero available points or a locked path, show the reason and retain inspection. Take back appears above Rank zero. Both actions may be available at once. Preserve all Connection thresholds, multi-rank Nodes and alternative paths.

Before Take back, show the total refund including the selected point, the dependent Nodes that would be cleared and affected Supports. Use the same rules as [Build](../../characters/player/build.gd) without changing live state to calculate the result. Name the lost Nodes when they fit and make a long list readable in the panel. Recheck on action, return released Supports to the Collection and update the paths, ranks, numbers and points together. The Read-out line reports refusals and consequences. A refusal leaves selection, ranks and points intact.

**Worked check.** With one point in Nimble paws, none in Sharper carrots and one in Bunch, taking back the only path through Nimble paws also clears Bunch and refunds two. If Sharper carrots still supplies a valid path, Bunch survives and the refund is one. Repeat with Nimble paws at Rank 2 and a remaining Rank sufficient for the Connection.

**Controller.** Start on the root or last inspected Node. Navigate by direction and bring the focused Node into view. A opens the panel. Give focus to the first applicable action, with Take back, the picker and the film reachable. A Support used elsewhere says where it is and cannot be taken from that Skill here. Empty in the Socket picker removes the Support only. B steps back without performing the focused action.

### Preview playback

1. **Start on selection.** Skills plays the active Skill automatically. The Skill page plays the selected root or Node automatically, even if locked. No initial play prompt. A Node film shows the Skill without the change first, then with the change while the Node picture appears in the corner.
2. **Use footage only.** Reuse [Preview](../../ui/preview.gd) and the existing [recording workflow](../node-previews/spec.md). Keep the world paused. Never spawn the player, enemies or a practice Level in a menu. A film demonstrates the recorded case. The live numbers on the sheet remain authoritative.
3. **Play one visible film across Skills and its Skill page.** Silent loop, proportional scaling, centred crop and no distortion. Tap the film once to pause on its frame with a play mark, again to resume. A redraw or Rank change on the same selection keeps the current time and pause state. A different selection starts at the beginning. Stop and release the old stream on replacement, hiding or exit. Re-entering starts automatically.
4. **Fallback.** A Travel node uses its numbers. If another film is missing or fails, keep the correct picture and all text and actions available. Never show the previous film in the next selection. A local recording failure must not block opening Skills or spending a point.
5. **Reference coverage.** Seven Skill films and 25 Node films across five populated trees. The game already has 27 of these recordings. The remaining five [filming plans](filming.md) reproduce the study’s examples. Supply the corresponding local assets during implementation. New Skills and trees use their own data and films.

## Integration and limits

The five illustrated surfaces define this redesign. The following connected screens keep their functions. Apply shared ink, type, paper, focus, sound and touch rules wherever they share a changed control. The study did not settle new layouts for them.

| Surface | Required continuity |
| --- | --- |
| Learn, Tips and Level up | Keep Checkpoints, eligible choices, card Previews and learning on placement. Point arrows at the new controls. A Tip can guide a player to an unslotted Skill, a Spare or Gear Socket. Newly earned points still land on the HUD Points badge. |
| Loot card, Reveal and conversation | Keep pickup feedback, direct Equip on Reveal, portraits, interaction priority and exit behaviour. Refresh the same Appearance and Satchel after a change. |
| Title, Class, ending, Depot, Workbench and Map device | Keep travel, Save, confirmation, trade, crafting, upgrades, Boss power and reward rules. Do not duplicate these actions on Pause or Gear. |
| Console and interruptions | Closing the Console restores the underlying pause owner. Death, Level changes, app focus loss and cancelled input cannot deliver a pending tap to another screen. Stop hidden pictures and films. |

### Implementation choices to verify

The four follow-up decisions at the top are settled. The study used a small sample Satchel, single-language text and simulated touch. The defaults below fill gaps in the study. They are implementation proposals, separate from the approved artwork.

- **Initial selection and history.** Restore the last valid Skill during the session, keep Undo local to the current Skills visit and discard stale history. Verify switching Skills → tree → Skills after a change and changing the bar through the Console.
- **Real content.** Use the existing unseen-piece preference, group Gear by area and give natural choices no weight in the owned count. Verify the densest real rolled comparison and empty Satchel before settling spacing.
- **Reach and focus.** Test the pickup placement, controller route to Undo and films, scrolling a long comparison and keeping the fan aligned with combat on a phone. The reference centres above are a starting point for the physical check.
- **Art.** The seated fox in different Gear and the scale of the paper texture need a first in-game comparison. Keep the current Appearance in every view. Agree any new production prints or fonts separately.

If a case changes a game rule or requires a different interaction, record it here and settle it with the developer before coding that case.

## Build order and acceptance

Start from the game’s editor-built scenes and typed components. The study supplies composition and interaction evidence. Keep input, eligibility, point changes, equipment, map data and Save ownership in the game. Follow [Godot conventions](../../docs/agents/godot-conventions.md). Keep each step independently playable and review it before beginning the next.

| Step | Where to start | Completion check |
| --- | --- | --- |
| 1. Shared paper and reach | [Theme](../../ui/theme/sticker.tres), [Sticker](../../ui/sticker.gd), [SafeArea](../../ui/safe_area.gd), [Skill slots](../../ui/skill_slot_button.gd) | Use one real screen to compare type, paper, focus and pressed states against the captures. Check the five slot centres and pickup clearance. Keep unaffected screens working. |
| 2. Combat | [Status](../../ui/status_hud.gd), [Skill bar HUD](../../ui/skill_bar_hud.gd), [maps](../../ui/map_hud.gd) | Move with one finger. Aim, cancel and repeat with another. Pick up, talk, toggle the live map, pause mid-aim and resume. Check Cooldown, Super carrot, Boss bar, device switch and lost touches. |
| 3. Pause and More | [Pause menu](../../ui/pause_menu.gd), [Character card](../../ui/character_card.gd), [Tips](../../ui/tips.gd) | Both object and label work for all three choices. More shows the correct settings, Seed and departure. Return to the same stopped world. Verify new Gear and point counts. |
| 4. Gear | [Gear screen](../../ui/gear_screen.gd), [tiles](../../ui/gear_tile.gd), [Stats](../../ui/stat_list.gd) | Compare duplicate pieces with different rolls. Scroll to the last Stat while the action stays put. Equip twice quickly, remove, use a Gear Socket and return. Check the fox in play and Pause. |
| 5. Skills | [Skill bar view](../../ui/skill_bar_view.gd), [Skill tiles](../../ui/skill_tile.gd), [Preview](../../ui/preview.gd) | Test one Skill, the current roster and 70 test entries. Reach the final Skill and Empty. Swipe without assignment, clear the main slot, duplicate, undo repeatedly, return from a tree and resume with the same fan. |
| 6. Skill page | [Skill page](../../ui/skill_page.gd), [Node button](../../ui/skill_node_button.gd), [Build](../../characters/player/build.gd) | Inspect all five populated trees. Test missing films, locked Nodes, looping past the last frame, rapid switches, panning, pause and resume, rank limits, both refunds, Supports and refusals. Verify no hidden film keeps playing. |

**For each step.** Update affected tests in [tests](../../tests/) where the approved interaction replaces earlier expectations. Keep the behavioural tests for input, progression, Save, pause ownership and accessibility. Run [the project checks](../../tools/check.sh). Compare real captures at 568 × 320 and 1420 × 800, plus a wide phone with asymmetric insets and a 4:3 tablet. Check touch, controller, mouse and keyboard, long copy, reduced motion and both world resolutions. Review on a physical touch device for reach, missed taps and playback hitches. Record which checks were simulated and which were performed on hardware.

## Approved follow-up to the first in-game review

The player approved these three changes together after reviewing the working game at `ef607d6f`. They refine the same six steps. Use the existing paper, ink and movement budget. The pictures above show the first pass.

### Aim in the garden

Give the Landing spot the strongest contrast. Use a cream paper ring, thin ink outline and small notch pointing along the Aim. Keep the Range guide finer and quieter. When a drag returns to its originating slot and releasing would cancel, cross out the mark. Distinguish cancellation by shape even in monochrome. Follow the actual Aim for Line and Spot. Keep the current targeting, clamping, steering, cost, release and interruption rules. Check movement and aiming together, the live Map overlay, cancellation and re-aiming at both world resolutions.

### Selected piece above the Gear action

When the comparison heading scrolls out of view, carry the selected piece’s full rolled name and Rarity mark onto a paper strip immediately above the fixed action. Remove the strip when the heading returns. Leave room to read the last Stat and keep the action, grid and fox still. The strip takes no input. Update it with the same exact piece as the comparison, including when switching identical kinds with different rolls. Leave no stale name in a Gear Socket, on a natural choice or after an equipment change. Check touch and controller scrolling on a short screen.

### Refund on the Skill tree

While inspecting an invested Node, mark the Rank tabs that would lose points with a torn paper corner. Include the inspected Rank and dependents that would be cleared. Use the same refund result as the text. Keep a surviving path gold and its protected child intact. Preserve legible numbers, focus and lock marks. The marks are still, add no confirmation and clear on dismissal. Recompute after a change. Check Bunch with only Nimble paws, with Sharper carrots also invested and with a sufficient Rank remaining. Verify inspection never changes the Build.
