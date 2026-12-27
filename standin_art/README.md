# Stand-in art

Temporary art for the prototype. Replace each sheet or icon together with the resources that refer to it.

## Briar Post

The fox experiment lives in `briar/`. The three character sheets and the six garden textures are original
PNG outputs from built-in imagegen. The effects are hand-authored SVGs. No sound assets changed.

- [Character prompts and alignment](../.scratch/briar-post/characters.md) cover the fox and hares.
  In `characters/standee/frames/`, the atlas regions cut out the poses and the margins place the paws.
  The pause portrait uses its own tighter crop of the idle drawing.
- [Garden prompts](../.scratch/briar-post/garden.md) cover the scenery, props and surface textures.
  `rendering/garden/garden.gd` holds the sheet rectangles for flowers, windows and the arch.
  The shared postbox crop lives in [SceneryPrints](../rendering/scenery_prints.gd).
  Each sandbox prop scene selects a region of `props.png`.
- `briar/effects/` contains the flaming letter, Drop and paper scrap.
  The remaining marks are drawn in shaders.

See the [original studies](../.scratch/briar-post/studies.md) for the visual references behind the prompts.
The [art guide](../docs/art/ART_DIRECTION.md) shows how the finished prints look in Godot.

## Briar Post menus

The [approved landscape study](../.scratch/briar-post-ui/spec.md) supplies the garden arch, night
garden and paper texture in `post/menu/`. The courtyard print is an imagegen edit of the study's
tea break painting. The fox's replaceable pieces are drawn by [CharacterCard](../ui/character_card.gd).
Keep the subjects and attachment points aligned when replacing the illustration.

## Fox Gear · MVP 1

[Temporary modular fox](fox_gear/README.md) for the approved art experiment.
The 24 transparent exports comprise six poses, six Portraits, six pieces, five
paper details and one separate Fireball. The active Briar Post fox is unchanged.
The [source archive](../docs/art/references/fox-gear/README.md) records the
ImageGen studies, prompts, cuts and reuse. [Attachment data](fox_gear/attachments.json)
and the [offline viewer builder](../tools/art/fox_gear/pack.cjs) share the same exports.

## Carrotmancer

`carrotmancer/` holds the stand-ins for the first Class, made for the developer with Codex. In use, for
Carrot Throw: the thrown carrot (`effects/carrot.png`) and the left-behind carrot
(`effects/left_behind_carrot.png`), with the leaves picking it up shows (`effects/leaf.svg`). For Super
carrots: the thrown one (`effects/super_carrot.png`), the four frames of it breaking where it hits
(`effects/super_hit.png`) and the row over the fox (`hud/super_carrot_full.png`,
`hud/super_carrot_empty.png`). For Burrow popping up and each carrot that sets off: its four frames
(`effects/carrot_burst.png`) and the juice on the ground, seen from straight above, whose rim is the Burst
radius (`effects/carrot_burst_ground.png`). Both throw the four pieces of `effects/carrot_bits.png`. Each is
set on its scene or on the Skill tree's file, so new art replaces it there. The PNGs are prints from Codex's
built-in imagegen, with their [prompts](../.scratch/carrotmancer/art.md).

`burrow/` holds the stand-ins for Burrow, drawn by Codex in the style of the Briar props: the mound of its
ridge (`mound.png`, its flat foot on the picture's bottom edge), the hole seen from straight above, as it
lies flat on the ground (`hole.png`) and one clod of the dirt it throws up (`scrap.png`). They are set on
the scenes in `skills/burrow/`.

`sprout/` holds the stand-ins for Sprout's two Allies, drawn by Codex: the poses of the small one
(`sprout.png`) and the big one (`big_sprout.png`), cut out in `characters/standee/frames/`. `leaves.png` and `big_leaves.png` say which part of each print is which leaf, for the
Standee's wear map: five greys, the darkest falls first. New poses need a new map laid out as their sheet.
The prompts are kept, those of the throwing pose [apart](../.scratch/five-trees/art.md) from
[the others](../.scratch/sprout/art.md).

`carrot_patch/` holds the stand-ins for Carrot Patch, drawn by Codex, with their
[prompts](../.scratch/carrot-patch/prompts.md): its bed seen from straight above (`bed.png`), a carrot top that
stands on it (`tuft.png`), both golden for a Super carrot (`bed_super.png`, `tuft_super.png`). `roots.png` holds an Enemy in place, and `nettles.png` stands on the
bed with Nettles ([prompts](../.scratch/five-trees/art.md)). They
are set on the scenes in `skills/carrot_patch/`.

`carrot_rain/` holds the stand-ins for Carrot Rain, drawn by Codex, with their
[prompts](../.scratch/carrot-rain/prompts.md): a carrot as it falls (`fall.png`), golden for a Super carrot
(`fall_super.png`), and the three frames of the earth it throws up (`land.png`). `giant_carrot.png` falls for The big one, `storm_cloud.png` hangs over the Rain
with Storm cloud, and `crater.png` is the broken ground of Crater ([prompts](../.scratch/five-trees/art.md)). They are set on the
scenes in `skills/carrot_rain/`.

## Skill pictures

`pictures/` holds the icons of the Skills and of their trees' Nodes, drawn by Codex in one style: a Skill's
own (`carrot_throw.png`), its Nodes' in a folder of its name, and the signs that the Travel nodes of all
trees share, one per number (`travel_*.png`). The [spec](../.scratch/skill-pictures/spec.md) has the look and the
[brief](../.scratch/skill-pictures/art.md) the prompts. Each fills its square to the corners;
`ui/skill_picture.tscn` cuts it to its button.

## Conversation

The [Conversation spec](../.scratch/dialog/spec.md) uses two stand-ins from the developer.

- `briar/portraits/` holds the fox and bunny Portraits, one PNG per Expression, named
  `<animal>_<expression>.png`. They come from the developer's two sheets of six heads.
  Each head keeps the sheet's own cut-out alpha along its Cut edge, unchanged, and nothing is keyed.
  Each head sits whole on a transparent 512x512 canvas. Each head is shifted by whole pixels, with
  no scaling, so the six Expressions of one head line up with its neutral one.
- `briar/ribbon.png` is the developer's folded paper strip, cropped to the strip and warmed toward cream as in the sketch.

## Fishing village

The [five prints in coast](coast/) are temporary built-in ImageGen outputs for the one-room study.
[Prompts and sources](../.scratch/fishing-village/prints.md) pair the two surface textures with
three transparent sheets. Replace the textures in the [quay scene](../rendering/coast/quay.tscn)
and update the [crops](../rendering/coast/quay.gd) together. The game reuses the garden postbox,
Characters, effects and controls.

The [folded quay comparison](../.scratch/folded-quay/spec.md) maps the same sheets onto
four OBJ meshes in `coast/`. The [model source](../tools/art/quay_models.cjs) records
the folds and texture coordinates. Follow the [guide](../docs/art/folded-card.md)
when editing or replacing them. The boats and lighthouse remain on the source
sheets and are unused in both versions.

## Skill tree icons

The nine SVGs are the icons of the Supports (every file of `skills/modifiers/`), each named after its
Support's file. They are the glyphs of Paraframe's frame "Skill tree glyph
sheet" (id `01m9eazvf72chd5rqzvfda3nbe`, `frame:b4ugekhspa`, board "Paper ARPG UI, bold arcade pencil"), drawn by Paraframe's
designer, copied as they are but for the Ink line and tile the sheet draws around them: each is the
white shape alone. The page draws its own Ink shadow. Where the sheet paints a hole in Ink (a
skull's eyes), the file cuts a real hole.

Imported at `svg/scale=8` (128 px), so they stay sharp at the 40-70 px the page draws them.

## The first act

`first_act/` holds the stand-ins for the first act, drawn by Codex, with their
[prompts](../.scratch/first-act/art.md): the title screen's painting (`title.webp`, also behind the ending), the
Class screen's with its three stands (`class.webp`), the first Boss's four poses (`undelivered.png`, cut out in
`characters/standee/frames/undelivered.tres`) and the ribbon across an Exit, whole and torn
(`ribbon.png`, `ribbon_torn.png`). `level_up/` holds the Level up's rosette and its four paper scraps.

## Gear, Stamps and the chest

`loot/` holds the seven kinds of Stamp, the chest shut and open, and the postmark an empty Socket shows. The seven newer
pieces in `fox_gear/gear/` (`return-to-sender`, `candle-helmet`, `flowerpot`, `hedgehog-coat`, `postmark-paw`,
`slingshot-paw`, `carrot-basket`) are of the same set. Drawn by Codex, with their [prompts](../.scratch/gear-and-loot/art.md).

## Painted scenery of the first act

`garden_gate/`, `fallen_arch/`, `kitchen_garden/`, `greenhouse/`, `mill_pond/` and `long_garden/` hold the painted scenery
of a Level each: `paint.png`, one sheet, a `.glb` for each piece, and the two materials that show them. The models are from
three CC0 packs in `assets/` or our own (`tools/scenery_shapes.py`), bent in Blender; Codex painted them. Don't edit these
files: `tools/paint_scenery.py` makes them from the paintings. The specs have the steps and the prompts: the
[Garden gate](../.scratch/garden-gate-scenery/spec.md) and [the other five](../.scratch/level-scenery/spec.md).
