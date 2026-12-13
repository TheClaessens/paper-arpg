# Stand-in art

AI-drawn stand-ins, and the project's one exception to the README's rule against AI-generated art.

## Player

`hero/` holds the player's temporary Standee. Replace the 96 × 128 transparent PNGs with
right-facing drawings, boots at the bottom. The Standee adds the Cut edge and mirrors the poses.
`hero.tres` sets their order and timing. At 100 frames per second each duration unit is 10 ms.
Idle shares Anticipation with Fireball. Walk begins on the second pose after the step out.
The five poses of `cast` sit inside `walk_cast`, which also plants the feet and lowers the arm.

## Skill tree icons

Replace each icon with a white shape on a transparent ground.

The 18 SVGs are the icons of the Supports (every file of `skills/modifiers/`) and, borrowed, of
the Nodes of Fireball's test tree. Each is named after the resource it was first drawn for: a Support
after its file, the rest after the Skill and the retired Branch they were drawn for. Two keep the name of a file that is no longer a Support:
`fan_for_a_while.svg` and `swing_all_round.svg` are named after the Timed Modifiers now in
`skills/timed_modifiers/`, which have no icon. They are the glyphs of Paraframe's frame "Skill tree glyph
sheet" (id `01m9eazvf72chd5rqzvfda3nbe`, `frame:b4ugekhspa`, board "Paper ARPG UI, bold arcade pencil"), drawn by Paraframe's
designer, copied as they are but for the Ink line and tile the sheet draws around them: each is the
white shape alone. The page draws its own Ink shadow. Where the sheet paints a hole in Ink (a
skull's eyes), the file cuts a real hole.

Nova's `nova_shove.svg` and Leap's `leap_long_leap.svg` were drawn by Claude in the same style, with
no sheet behind them, for Skills since removed; they stay as icons of Fireball's test tree.

Imported at `svg/scale=8` (128 px), so they stay sharp at the 40-70 px the page draws them.

