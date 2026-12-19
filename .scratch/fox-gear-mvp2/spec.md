# Fox Gear · MVP 2 · Pause and Gear

Status: needs-info

Thomas approved the landscape touch designs below. They settle how to show
and change Gear. The rules for finding Gear and carrying it are still open.
Keep the [first experiment](../fox-gear/spec.md) intact until those decisions
are made. These are captures from an offline design study using renders from
Godot. The [Briar Post art direction](../../docs/art/ART_DIRECTION.md) and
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

## What the pictures leave open

- There is one shared limit across Gear. The study uses 30 spares and
  excludes worn pieces. Settle the number, what counts and the choices
  when full before implementing them. Include removing a worn piece,
  replacing a natural part, finding several pieces together and leaving
  the Level with Gear still on the ground.
- The sample names, recolours, trims, numbers, descriptions and badge
  values test readability. They establish no changes to Skills or Health,
  order of spares, rarity, economy or storage. The existing Drop and
  Collection rules apply to Supports.
- The study shows the Skill bar and More tags. It leaves the contents of
  More and controller focus open. Resume uses a static courtyard in the
  study. Touch emulation passed at both sizes. Physical input still needs
  a check before shipping.
