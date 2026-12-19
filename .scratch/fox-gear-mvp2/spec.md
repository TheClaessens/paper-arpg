# Fox Gear · MVP 2 · Pause and Gear

Status: ready-for-agent

Thomas approved the landscape touch designs below. They settle how to show
and change Gear. The rules for finding Gear and carrying it are still open,
and this feature leaves them so: no loot, drops, pickup, limit, statistics,
economy or storage. Gear stays cosmetic, as in the
[first experiment](../fox-gear/spec.md). These are captures from an offline
design study using renders from Godot. The [Briar Post art direction](../../docs/art/ART_DIRECTION.md) and
[Standee construction](../../docs/adr/0005-briar-post.md) still apply.

## Pause

![Approved Pause at 667 × 375](screenshots/Pause-667.png)

The Character card on the left shows the actual Standee in the garden.
Keep its Cut edge, cardboard backing, slotted foot, shadow and Joins visible.
The Level badge and five Experience pips sit beneath it.

The right side is dotted stationery with three postal tags, in order.
Gear shows the shared count. Skill bar and More follow. Keep the punched
eyelets, short cords, paper edges and Hatching. Resume is a separate red
button below the perforation. Omit the Map tile from Pause. The HUD Map
button, Tab and controller Back still operate the Map overlay.

Gear opens the screen below. Back returns to Pause with the same Appearance
and count. Resume returns to play wearing the same pieces.
[Pause after three changes](screenshots/Dressed-568.png) shows this at 568 × 320.

## Gear

![Approved comparison at 667 × 375](screenshots/Compare-667.png)

1. **Left.** Show what the fox wears. Keep the Standee clear of pins,
   floating labels and tooltips. Tap its head, casting paw or tail to open
   Headwear, Casting paw or Back. The arrows beside the heading offer the
   same choice. Tapping the fox returns to the first piece in that area.
2. **Middle.** Show three pieces across. The first tile shows the current
   piece with a green check, including the bare head or natural part when
   appropriate. Gold marks the selection. Keep the illustrations free of
   numbers. The whole grid scrolls vertically, including the first tile.
   The heading and shared count stay visible. Use the smaller art and
   generous tap areas in the [568 × 320 study](screenshots/Gear-568.png).
   There are no pages or separate limits for each area.
3. **Right.** Show the selected piece and its name. For a spare, compare
   it with the current piece in that area. Keep the same columns for the
   old and new values. The [long description](screenshots/Scrolled-568.png)
   scrolls independently, keeping the name and action in reach. Browsing
   leaves the fox unchanged.

Equip puts the chosen piece on the fox. The previous Gear takes its place
among the spares. Return to the top with the new piece checked. A brief
rock of the Standee and paper scraps mark the change. The
[confirmation stamp](screenshots/Equipped-568.png) holds the result, so a
second tap in the same place cannot remove it. Select the checked piece
to inspect it and use Remove. A bare head is allowed. Removing a replacement
restores the fox's own paw or tail. Those natural parts always belong to it.

## Decisions (2026-12-19)

The developer accepted these before any code was written.

1. **What the fox owns without loot.** The fox owns every existing Gear piece
   from the start. The Spares of an area are its Gear pieces that the fox is
   not wearing. The natural parts (the fox's own paw and tail, and the bare
   head) are never Spares and never count. The shared count shows the number
   of Spares over 30, for display only: 30 is provisional and no limit is
   enforced. How many pieces the fox can carry, and how it finds them, stay
   open.
2. **The details without statistics.** Each piece has a name and a one-line
   description, and no statistic rows. Under the name, the worn piece reads
   "Equipped" and a Spare reads "Replaces" and the worn piece's name. Gear
   stays cosmetic. The names and descriptions below are in use as
   proposed, **pending the developer's word**.

   | Piece | Area | Name | Description |
   | --- | --- | --- | --- |
   | Postal cap | Headwear | Postal cap | The Briar Post's own cap, its brim bent by a thousand rounds. |
   | Airmail hat | Headwear | Airmail hat | A soft flying hat in airmail stripes, for letters that cannot wait. |
   | Bare head | Headwear | Bare head | Nothing but ears, and the wind between them. |
   | Natural paw | Casting paw | Natural paw | The fox's own paw, warm from every Fireball it has thrown. |
   | Zombie hare paw | Casting paw | Zombie hare paw | A hare's paw stitched on at the wrist. It no longer belongs to the hare. |
   | Natural tail | Back | Natural tail | The fox's own tail, russet to the white tip. |
   | Clockwork tail | Back | Clockwork tail | A tail of brass and paper, with a winding key at its root. |

3. **More** opens a small page that holds the Seed plate, with Back.
4. **The Seed plate** moves off Pause onto the More page.
5. **Controller focus.** On Pause, the three Postal tags and Resume form one
   vertical list. Resume has focus when Pause opens, as today, and B resumes.
   On the Gear screen, focus stays in the grid and moving it selects the
   piece. A equips or removes, B goes back, and the shoulder buttons change
   area. Tapping the fox's head, paw or tail works by touch only.

Also settled:

- The Character card shows the actual Standee, in 3D, standing in the
  courtyard. It replaces the first experiment's fixed crop of the Idle print.
- The Map tile leaves Pause. The HUD Map button, Tab and the controller's
  Back button keep turning the Map overlay on and off.
- The build is two steps, each on its own branch with its own PR: first
  Pause, then the Gear screen. In the first step the Gear tag opens a bare
  Gear screen with only its heading and Back.

## What is still open

- How many pieces the fox can carry, what counts toward that limit, and the
  choices when it is full: removing a worn piece, replacing a natural part,
  finding several pieces together, and leaving the Level with Gear still on
  the ground. Finding Gear at all.
- The names and descriptions above, in use as proposed until the developer
  confirms or changes them.
- The sample recolours, trims, numbers and badge values of the study test
  readability only. They establish no changes to Skills or Health, order of
  Spares, rarity, economy or storage. The existing Drop and Collection rules
  apply to Supports.
- Physical touch and controller input still need a check on a handheld
  before shipping. Touch emulation passed at both sizes in the study.
