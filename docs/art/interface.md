# Interface • Postal stationery

[Art direction](ART_DIRECTION.md) · [Production and review](production.md)

![The Fireball Skill page uses red seals, navy type and a steady pale ground](references/fireball.png)

Use ivory paper for the reading surface, dark ink for text, and blue, red and
gold to organise controls, Skill identity and emphasis. Airmail stripes and
perforations belong on the edges. Keep labels steady when a Sticker tilts.
The [pause menu](references/pause.png) shows how the same materials work over a
darkened world.

## A correction at play size

| Earlier take | Revised take |
| --- | --- |
| ![A sword and a dark Cooldown blend into the edge of the canopy](references/slots2.png) | ![Satchel icon and cream Cut edge keep the Cooldown visible](references/slots5.png) |

These are identical crops of frame 25 from takes 2 and 5. The sword promised a
different Attack from the satchel swing. The edge of the dark Cooldown vanished
over leaves. The satchel and cream Cut edge fixed both problems without moving
the touch targets.

## Where to make a change

- Start with the [Theme](../../ui/theme/sticker.tres) for colour and type.
  [Sticker](../../ui/sticker.gd) exposes paper settings. The
  [shader](../../ui/theme/pencil.gdshader) cuts half-round holes at 12-unit
  intervals on a perforated edge. Layout and interaction keep their rectangles.
- The [HUD](../../ui/status_hud.tscn) places the Health number beside the track.
  An earlier opaque number covered the centre. The [layout test](../../tests/test_status_hud.gd)
  checks that the two rectangles stay separate.
- Compare empty, equipped, held and cooling Skill slots on light ground and
  dark leaves. Inspect the map, menu and Skill page with touch and controller
  controls. Keep the safe area clear, the focus visible and all five slots usable.
  Preserve costs, ranks and information when changing decoration.

For a proposed UI change, show the developer the design and interaction in an
artifact before writing the feature spec. Keep the accepted states with the
working notes so the implementation has a clear visual target.
