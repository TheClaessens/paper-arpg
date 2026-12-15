# Characters • From drawing to Standee

[Art direction](ART_DIRECTION.md) · [Enemy brief](templates/enemy.md)

![Three concept poses with the same cap, cape, bag and tail](references/briar-post-poses.png)

Read the pose from the outside in. The fox coils around its back paw during
Aim. On release the arm and cape pull the silhouette in opposite directions.
The face adds expression after the player has already seen the movement.

## What the illustrator supplies

| Fox | Zombie hare |
| --- | --- |
| ![Four separate right-facing fox drawings](../../standin_art/briar/characters/fox.png) | ![Three alternate hare drawings and the Hit pose](../../standin_art/briar/characters/hare.png) |

These are the actual transparent sheets. For a new Character, use the [detail
study](references/briar-post-detail.png) to establish the material and the chosen
drawing of that Character to keep its identity across poses. For example, the
[second fox sheet](../../standin_art/briar/characters/fox_action.png) used the first
fox sheet as its reference. The [recorded prompts](../../.scratch/briar-post/characters.md)
describe both passes.

Keep ears, paws, hats and tails entirely inside their cells. Face right and
provide a consistent foot line. Leave air between silhouettes. Leave the Cut
edge, backing, foot, ground shadow and separately moving effects to Godot.
A recognisable solid silhouette is worth more than a new costume detail.

## A quick lineup at game scale

For a first look, use one drawing per Enemy. Place the fox and hare beside
the candidates, with the paws on the same line. These are approximate sizes
for flat prints before Godot adds the Cut edge, foot and tilt.

| Print | Crop in pixels (x, y, width, height) | At [1728 × 972](references/courtyard.png) | At half size |
| --- | ---: | ---: | ---: |
| [Idle fox](../../characters/standee/frames/adventurer.tres) | 72, 53, 438, 530 | 135 × 146 px | 68 × 73 px |
| [Hare, one ear up](../../characters/standee/frames/zombie.tres) | 135, 31, 379, 557 | 86 × 112 px | 43 × 56 px |
| Hare, ears swept back | 654, 91, 554, 496 | 125 × 100 px | 63 × 50 px |

Use the crop width and height without atlas margins. A 720 × 570 frame
includes empty space around each drawing. The [camera](../../scenes/game.tscn)
shows six metres vertically. At 972 px that gives 162 px per metre. For a rough
lineup, multiply the crop dimensions by 162 and the Standee's `pixel_size`
([fox](../../characters/player/player.tscn) 0.00193,
[hare](../../characters/enemy/zombie.tscn) 0.00141). Multiply the resulting
width by 0.989 and height by 0.879 for the turn and lean of the
[print](../../characters/standee/standee.tscn) under this camera. Scale both
dimensions with capture height if the camera stays the same.

Try a crowded Pack with the hare and two candidates. In the 1728 × 972 layout,
place their feet at offsets (−95, 0), (47, 2) and (0, −48) px from a common
point, with positive y down. Face them towards the fox and take turns putting
each drawing at the back. Cover the colour at half size. Can you still count
three heads? Then [check the game](production.md) with the Cut edges and HUD.
In the [study of two Enemies](../../.scratch/briar-post-enemy-study/spec.md),
changing just the order let the hare's ears cover the hedgehog's entire face.

## What Godot supplies

- [Standee](../../characters/standee/standee.tscn) groups the foot, slot, front
  and backing under `Card`. The two empty mesh slots in the editor are
  intentional. [The script](../../characters/standee/standee.gd) sizes their
  shared quad from the idle frame in `_ready()`.
- Each [AtlasTexture](../../characters/standee/frames/adventurer.tres) chooses
  a rectangle and adds margins so the feet stay over the slot. The release
  drawing is 566 × 477. Margins add 154 × 93, with the print offset by 53 × 93,
  for a 720 × 570 frame. The 1080 × 855 action frames have the same proportions.
  Godot accounts for the 1.5× scale. Use these as examples when measuring new art.
- The [shader](../../characters/standee/standee.gdshader) samples alpha in eight
  directions, 14 base pixels out, inside 16 pixels of padding. Both faces use
  the resulting cut. Check fine gaps between ears and feet on the rendered piece.
- [The hare](../../characters/standee/frames/zombie.tres) has three alternate
  prints at zero FPS. Starting position selects a print within each animation.
  The fourth drawing shows a Hit. The [zombie scene](../../characters/enemy/zombie.tscn)
  sets the plum foot, size and 6° walk tilt. The fox uses 4.5°. Compare the
  rhythm and proportions before reusing those numbers.

## A cast of ten

1. Place all ten silhouettes in one lineup with the fox and hare at game scale.
   Cover the colour. If two could trade places unnoticed, change the mass,
   posture, ears or negative space first.
2. Finish the two most different shapes, such as a low wide one and a tall
   narrow one. Judge them alone, beside the original cast and in a crowded
   Pack. Check each facing direction, movement, a Hit and the fall.
3. Produce the rest in small batches. Keep the original fox and hare in every
   comparison so the last batch still belongs with the first. Carry each
   selected drawing into its own pose sheet.

Different drawings can represent the same Enemy kind. A new Enemy kind inherits
[the base scene](../../characters/enemy/enemy.tscn) directly. The current
[Dungeon](../../scenes/dungeon.gd) uses one Enemy kind for every Pack. A preview
lineup can mix prints without deciding how encounters work. Keep behaviour and
Pack composition separate from the art brief.

When replacing the fox, also inspect the [pause portrait](references/pause.png).
It centres the illustration using a separate crop. A well-aligned foot says
nothing about where the ears land in that portrait.
