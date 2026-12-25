# Prompts for the Garden gate's paintings

Codex's built-in image generation painted over the pictures `tools/paint_scenery.py` takes. In `ref/` it had the
garden's own prints (`standin_art/briar/garden/`), the detail study, two pictures of the game, and four paintings of the first
round, which the developer liked but found too perfect.

## For every picture

Use your built-in image generation. No SVG, nothing drawn in code. Look at every picture in ref/ first.

You paint scenery for a storybook game made of cut and folded paper. ref/style.png is the chosen look; ref/props.png, ref/abbey.png and ref/garden.png are finished art of it: warm limestone with chipped blocks, chocolate-brown wood, deep teal, olive and lime leaves cut one by one from paper, moss, small daisies and poppies, matte gouache on fibrous card, light from the upper left.
ref/approved_*.png are paintings of our own that the developer likes, with ONE complaint: "it has to be a bit more imperfect". They are too neat, too even, too machine-clean. What we want now is the same style, colours and richness, made by hand by someone with scissors, glue and a brush:
- cut edges that waver, with a few nicks and a corner that is bent, torn or worn down to pale paper core
- no two blocks, planks, shingles or leaves alike: different sizes, tilts and gaps, one slipped, one missing its corner, one patched
- brushwork you can see: uneven pigment, dry-brush streaks, paint that stops just short of an edge here and there, a slight wobble in every joint line
- a few soft creases and fibres in the card
"A bit": it stays charming, clean and readable, never ruined, dirty or noisy. Bold masses first, wobble in the shapes rather than specks.

view.png is a plain toy model on white, already bent a little crooked on purpose, seen by the game's fixed camera. Paint over it.
The painting is laid back on the 3D model from the same camera, so the drawing MUST stay registered: same canvas, same place, same size, same crooked outline; every edge, post and opening where it is in view.png. Do not straighten, turn, move, scale or crop anything. Leaf tips, torn corners and chips may stick out past the outline by up to 2% of the canvas, so the outline becomes uneven and hand-cut. Cover all of the model with paint. No cream or white contour, no dark contour, no cast shadow on the ground, no ground, no text. Plain pure white background.
It is seen about about 150 to 420 pixels tall in the game, so details must read at that size.

## Painted one by one

- **hedge_north**: One block of a clipped garden hedge, repeated in a row: overlapping cut-paper leaves, deep teal in the shade, olive to lime on the sunlit top, a few tiny white blossoms, unevenly clipped, leaf tips sticking out along the top edge. The left and right ends look like leaves going on, so blocks join.
- **tree_round**: A small round garden tree: layered cut-paper leaf clusters, teal below, olive and lime in the sun, a few dark gaps, leaves sticking out all around the crown; a brown trunk with bark folds.
- **fountain**: A stone garden fountain: warm cream-tan limestone of separate chipped, unequal blocks, moss, a little ivy on the rim, deep teal cut-paper water with pale ripples, lily pads.
- **lookout**: A wooden lookout knocked together by hand: chocolate-brown weathered planks and posts with grain and darker ends, rope lashings where posts meet the floor, a navy-blue paper-shingle roof with uneven rows, a few worn paler or slipped shingles, a trail of ivy up one leg.
- **lawn_long**: A long lawn seen from above at the game angle, lying flat: a torn sheet of olive-green paper with a ragged, hand-torn rim, mown a little unevenly in broad quiet patches of olive and sap green, a few short tufts, a few tiny white clover flowers near the rim, two worn thin spots. Quiet and low in contrast: Characters walk on it.
- **lawn_short**: A lawn seen from above at the game angle, lying flat: a torn sheet of olive-green paper with a ragged, hand-torn rim, mown a little unevenly in broad quiet patches of olive and sap green, a few short tufts, a few tiny white clover flowers near the rim, one worn thin spot. Quiet and low in contrast: Characters walk on it.
- **crypt**: A small old crypt: warm tan limestone in separate chipped, unequal blocks, carved pointed arches on its front, a terracotta roof of uneven overlapping shingles with moss, a deep dark-brown doorway, ivy up one corner and over the eave, cracked slabs under it. No grey.
- **hedge_west**: as hedge_north, for the other wall: only leaves, no flowers, since it is repeated in a row.

## Painted as a sheet of four or six

- **leaves** (hedge_bloom, tree_large, bush_large, bush, plant, stones): garden greenery and a pile of loose stones. hedge_west: one block of a clipped hedge repeated in a row, small blossoms, its ends look like leaves going on. tree_large: a garden tree of layered leaf clusters. bush_large, bush: leafy bushes, olive and lime on top, teal below, a few tiny blossoms. plant: three big fresh lime-green leaves. stones: warm tan limestone rubble with moss, not orange.
- **ground** (grass, path_a, path_b, path_c, flowers_a, flowers_b): things on the ground. grass: a flat patch of grass seen from above, a torn piece of olive-green paper with ragged short blades at its rim and a few tufts. path_a, path_b, path_c: worn, cracked warm limestone paving slabs lying flat with moss at the rims; the gaps between them stay white. flowers_a: one ivory daisy-like flower with a gold heart. flowers_b: one pale blue flower with a gold heart.
- **wood** (bench, fence, target, flag, marker_a, marker_b): things knocked together from wood. bench: weathered chocolate-brown planks on limestone feet. fence: two stubby posts with rope between them. target: a practice target of painted boards in faded tomato red and cream rings, with a few dents. flag: a navy-blue paper pennant with a frayed end on a wooden post in a bucket. marker_a, marker_b: old wooden grave crosses, split and patched, marker_b with pale mushrooms.
- **camp** (rocks_deck, rocks_high, rocks_low, rocks_low_west, tent, tree_dead): a camp. rocks_deck: a warm tan limestone outcrop with a mossy earth ledge on top. rocks_high, rocks_low, rocks_low_west: warm tan limestone outcrops in chipped facets, moss on top, no purple, no grey. tent: a navy-blue canvas lean-to with patches, stitches and rope on wooden pegs. tree_dead: a bare dead tree, dark brown bark.
- **trees** (pine_tall, pine, autumn_red, autumn_red_small, autumn_gold, autumn_gold_small): pine trees built of layered, cut-paper branches with ragged tips. pine_tall, pine: deep teal with olive on the sunny side. autumn_red, autumn_red_small: rust and terracotta, muted, much less bright than a fox. autumn_gold, autumn_gold_small: ochre and mustard. Brown trunks.
- **graves** (grave_a, grave_b, grave_broken, gravestone, shrine, post_lantern): an old graveyard, sweet and not scary. grave_a, grave_b, grave_broken, gravestone: warm tan limestone gravestones, chipped and cracked, moss, a little ivy, the small carving stays. shrine: a stepped limestone shrine with dripping cream candles. post_lantern: a crooked brown wooden post with a dark lantern glowing amber.
- **iron** (arch, railing, railing_broken, lamp): garden stonework and iron. arch: a round arch of separate unequal limestone blocks on two pillars with some ivy. railing, railing_broken: warm tan limestone posts and base with dark teal-black hand-forged bars; the gaps between bars stay white. lamp: a garden lamp on a dark navy iron post with an amber glowing glass.
- **pumpkins** (pumpkin_lantern, pumpkin, pumpkin_small, pumpkin_yellow): pumpkins of cut paper segments. pumpkin_lantern: muted burnt orange, its carved grin glows amber. pumpkin, pumpkin_small: muted burnt orange, darker than a fox. pumpkin_yellow: ochre yellow. Brown stalks, one small teal leaf each.

`hedge_bloom` was painted as the west hedge and kept as a second one. The colours of `lawn_long` were matched to those of
`lawn_short` afterwards.
