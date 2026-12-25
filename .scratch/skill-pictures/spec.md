# Skill pictures

Status: ready-for-agent

Every Skill and every Node gets a picture of what it does as its icon, in place of a white glyph on a
disc. The developer chose the look "Quiet scene" on 2026-12-25 out of four directions and two levels.

## The look

- One action, one actor that fills the button, one flat backdrop colour, a bold brown line.
- In a tree the backdrop says which Node it is: mint and blue for the two that open it, purple for the one
  after them (mostly the one that spends a Super carrot), rose and straw for the deep two.
- A Travel node shows a plain printed sign on ivory, clearly simpler than a Node's picture. The same sign
  means the same number in every tree.
- A Support keeps its glyph.

## The rules

1. A picture fills its button to just inside the edge, so the Skill colour shows as a ring around it. It is cut to
   the button's shape: a circle, or the diamond of the main slot.
2. On the Skill page a Node that holds points is in full colour. An open one without points is faded. One
   that is not open is a dark print in one colour. The ring, the tick and the lock stay as they were.
3. On the Skill bar a Skill On cooldown is that same dark print, and its colours come back
   clockwise from 12 o'clock with the wedge. The seconds stand on top.
4. Held, the picture sinks and shrinks with its face. Just came off cooldown, it grows for a moment.
5. The panel of a Node shows its picture in full colour, whether it is open or not.

## Files

`standin_art/pictures/`: a Skill's own 512 px across, a Node's 256, compressed for the graphics card, with
mipmaps. `ui/skill_picture.tscn` is the one place where a picture is cut and coloured.
