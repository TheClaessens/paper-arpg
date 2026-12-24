# The five trees' art

Codex drew it with its built-in imagegen, from the prints that were there as the references: the throwing pose of
both Sprouts, the roots that hold an Enemy on a Patch and the one giant carrot of Carrot Rain. The poses are added
to the right of their sheets at the sheets' own scale, with their leaves added to the wear maps. Codex wrote the
Nodes' icons as SVGs, after those that were there.

These are the exact prompts for the four selected images. Each used the built-in image generator with `transparent_background` set to `true` and a single reference. Crop coordinates start at the upper left. Both throws use the standing figure’s full height, with the visible silhouette centered horizontally and both soles on row 1240.

## `small_throw.png`

The only input was the 478 × 630 crop at (0, 0) of `ref/sprout.png`. The export is 1536 × 1280 with a 613 px figure.

```text
Use case: identity-preserve. Edit the attached single standing carrot squire sprite. This cropped character is the sole reference and the actual edit target. Produce one new frame of this exact drawing, facing screen RIGHT, after an overhand throw. Preserve every detail outside the arm pose. Extend the transparent canvas sideways as necessary.
Pose change: he has just released his throw. His near orange arm reaches across in front of his upper chest immediately below the chin and stretches out straight to screen RIGHT, finishing well past his face silhouette at shoulder level. Small OPEN rounded brown cartoon mitt, thumb and three short soft finger lobes extended to the right in follow-through. The other little orange arm reaches BACK to screen left for balance below the scarf tail. Exactly two arms, both hands EMPTY, nothing thrown visible. Very slight lean toward the right. Keep his two short brown legs in the original stance, both flat soles planted on the same baseline.
Identity lock: keep the exact orange carrot shape, original head size and small body proportions, right-looking white eyes, heavy angled eyebrows, confident little closed smirk, cheek dash, lightning-shaped highlight, tilted ridged brown bottle cap with its notch, dark royal blue scarf with its single tail flowing left, and the twisted tan rope belt with the same knot. Trace the existing fan of EXACTLY FIVE leaves in the same positions, sizes, shapes and greens. Two sweeping left, one curved tall middle blade, two pointing right with the bottom right blade darker. No extra leaves or details.
Preserve the reference's irregular dark chocolate-brown hand-inked outlines and thin-to-thick interior marks, flat paint in two or three solid values per color with the same fine crumpled-paper fibre throughout every fill. Crisp cut edge ending at the ink. No gradients, glow, shadows, ground, cream rim, outer sticker border, action marks, text or props. Transparent RGBA background, fully transparent gaps. Center a single complete full-body figure on a roughly 6:5 canvas, with clear margin at all tips, use the full available height.
```

## `big_throw.png`

The only input was the 641 × 658 crop at (0, 0) of `ref/big_sprout.png`. The export is 1536 × 1280 with a 640 px figure.

```text
Use case: identity-preserve. Perform a local pose edit on the attached cutout. The only image is the target, a golden carrot champion standing facing screen RIGHT. Copy the original character exactly, including the original flat paper paint and ink outline. Single clean game sprite on a truly TRANSPARENT empty canvas. Absolutely clear pixels immediately outside the dark brown ink. Flat graphic color only, no lighting or halo of any kind.
Only change his arm pose. He's just hurled something heavy overhand to the right, with a little forward lean. Swing his near muscular gold arm forward across the chest from under the big green shoulder leaf. Reach straight outward toward the right edge, slightly up, ending in an OPEN chunky dark brown cartoon mitt with a short thumb and three short rounded fingers extending right, splayed in release. Keep the big tan crossed rope wraps on his wrist. His second arm is pulled back for balance under the cape, mostly hidden. EXACTLY two arms, empty hands. Keep the face and knotted belt fully visible. Both short booted feet planted exactly as drawn, soles flat on the same baseline.
PRESERVE the five crown leaf silhouettes in place above his head (2 left, 1 tall center, 2 right) and exactly TWO shoulder leaves in the entire drawing (the large original single lime leaf on the left shoulder and one smaller partly hidden behind on the right, NO added leaves). Keep the same stocky proportions, same head and carrot point, same confident smirk, eyes, brows, cheek mark and angular shine, same notched brown brow plate. Match his royal-blue folded scarf with its two-tailed cape flowing left, brown feet and rope belt exactly.
Flat hand-inked chocolate-brown outlines, crisp tapered marks, fine crumpled-paper fibre in every fill, only two or three solid values per color like the reference. No extra strokes or objects. Edge ends at ink. No cream border, gradients, glow, haze, shine around the silhouette, effects, ground, shadows, text or scenery. Transparent PNG. Keep the entire figure visible with margin on all sides. Expand the transparent canvas sideways to fit the throwing hand.
```

## `roots.png`

The only input was `ref/bed.png`. The export is 768 × 768.

```text
Use case: illustration-story. One compact, unified game sprite of a circular snare of FIVE short, thick, reddish brown carrot roots bursting up and curling INWARD to grab a pair of invisible ankles. Look from the front and a little above at a wide, low oval arrangement about twice as wide as it is high. The middle of the oval must be a clear EMPTY transparent space. No person, no feet.
Arrange the five distinct roots staggered around the edge of this ellipse like the five curved fingers of a hand about to close. Two at the back reaching up and curling forward, two big flanking arcs on the left and right reaching in with their tips bent upward, one short one at the front curving back toward the opening. Asymmetric and lively, close to each other, some overlap. Chunky tapered hooked shapes, a few short curved carrot grooves and tiny forked rootlets. Each has a few crumbling dark clods of earth at the base, with a couple loose clods tossed up. No solid patch of ground or dirt connecting them. The attached soil print is only a swatch for the clod colors and the tooth of the paper. Do not copy its shape or stripes.
Match its flat matte paper game style. Bold, slightly irregular dark chocolate-brown hand-inked contours. Warm mid brown on the roots, darker red-brown on the soil, in two or three flat paint values with crisp separations and fine crumpled-paper fibres in every fill. No gradients. Only browns, absolutely no green. Clean cut directly along the brown ink with no cream or white border. No text, ground plane, shadows, glow, effects, disc, or hole. Isolate the complete group on genuine transparent alpha including the empty center. Do not clip anything.
```

## `giant_carrot.png`

The only input was `ref/fall.png`. The export is 768 × 1536.

```text
Use case: style-transfer. Draw a single comically enormous, fat, very heavy carrot falling vertically POINT DOWN for the same paper game as the attached little falling carrot. Use this sole reference for the exact vivid tangerine-orange paint, burnt orange side facet, warm light peach lightning-shaped glint, yellow-green and dark olive-green leaves, chocolate-brown ink and cut-paper silhouette. Reimagine only the proportions and detail for a much bigger print. Omit the reference's cream outer trim and the three detached falling marks. The very outside edge must be the brown ink itself.
One straight upright carrot on its tip, no tilt. Absurdly wide plump round shoulders and a swollen nearly spherical upper belly tapering quite abruptly to a short stout centered point, like a heavy falling weight. Make the orange body about as wide as it is tall, taking up nearly the entire canvas width. Three big expressive pointed leaves like the original cluster, stretching and streaming vertically UP with momentum. Thick simple curling lobes, a few crisp two-tone folds in the leaves. Keep this a simple graphic carrot, no face. At this giant scale add several well-spaced tapered curved carrot scoring strokes of varying lengths on the orange belly, the single bold cut glint and a few small nicks. Deliberate large shapes, clean readable silhouette.
Exactly match the hand-inked dark chocolate outlines of the sample, tapered brush marks inside, flat paint in two or three discrete values with fine crumpled paper grain and fibres visible through EVERY fill. No smooth rendering or gradients, no glow, cast shadows, ground, text, cream or white outline, extra objects, motion lines, flying flecks or detached marks. A single centered isolated print on true transparent RGBA, tall 1:2 portrait composition. Leave a small clear safety margin on all four sides. Entire leaf tips and point visible.
```

## `crater.png`

1024 × 1024 px with a centered 980 × 980 px footprint.

References in order

1. `ref/bed.png`
2. `ref/hole.png`
3. `ref/fall.png`

```text
Make a matching terrain variant of image 1 (bed.png). Replace its straight furrows with a patch of churned and cracked soil after a carrot impact. Keep the same dark warm reddish chocolate earth palette, simple flat print, fine crumpled-paper fibres and creases, slightly wobbly dark chocolate-brown ink perimeter and exact camera angle. Image 2 (hole.png) is a reference for the rough circular footprint, overhead angle and little broken clod shapes only. Image 3 (fall.png) supplies orange and green for the crumbs only.
One round very shallow impact crater viewed from STRAIGHT ABOVE, orthographic map view. The whole rough circle lies FLAT on the ground, equally wide and tall. It is walkable cracked muddy ground. Fill the middle with solid medium brown ground broken into irregular patches of soil and loose clods. Make the same warm earth colour extend all the way through the middle. Show impact by several irregular tapering jagged cracks branching outwards from just off centre, naturally distributed, cracks narrow enough that the soil dominates. A few dark chestnut patches of churned earth and scattered clusters of small chunky soil clods, especially near the centre. Pressed flat into the dirt are just a few small orange chipped carrot crumbs and torn olive green leaf fragments scattered over the surface, including one or two in the middle. Completely flat shapes of colour like the little soil flecks in image 1. Absolutely no offset shapes or shadows under any of the fragments. Keep lots of open brown surface. Very simple bold shapes readable from far away. Two or three discrete flat paint values in the soil with subtle real paper grain throughout, like image 1.
Square 1024 x 1024 game print. Centre the fully visible roughly 980 px diameter silhouette with a small clear margin on every side. True transparent background right up to the dark ink. Everything lies within the circle. No hole, no dark empty centre, no lip or ring of rocks, no visible side wall, no perspective, no ellipse. No intact carrots or plants, no rows or furrows, no cream or white border, no sticker backing, no gradient, glow or shadow, no scenery, text or symbols.
```

## `nettles.png`

512 × 512 px with 10 px below the foot.

References in order

1. `ref/tuft.png`

```text
Make an alternate plant print from the supplied tuft.png. Keep the reference's exact hand-inked graphic language, line weight, fine crumpled paper fibre and bold simplicity. Replace the carrot and its foliage with ONE low angry-looking clump of stinging nettles, growing up from the same little two-tone mound of brown earth. Remove the cream backing entirely. The outside edge is the dark chocolate-brown ink itself, directly next to real transparency.
Front elevation. Four or five short distinct stems rise together from one central foot and fan out to left and right. Broad pointed, unmistakably SAW-TOOTHED dark green nettle leaves with a few big, vicious triangular serrations on each side and a very few tiny sticking-out stinging hairs. A sharp, bristly silhouette. Make the stems visible. One simple tapering curved stroke for each main leaf vein, like the tuft. Economical chunky shapes and open gaps, easily readable at 60 px high. The whole clump is a little wider than high. Small low earth mound at bottom centre. Square 512 x 512 canvas. Fill the width, with the complete plant inside the frame and 10 pixels clear below its foot.
Change the leaf colour palette from the reference to DARK GREEN throughout. Use two or three flat deep leafy greens: dark spruce green and rich forest green with a muted medium moss green. All four leaves clearly green with no yellow or lime or chartreuse leaves. Keep the greens distinct from the very dark ink. Fine softly creased paper texture visible inside every flat colour. Smooth confident variable-width dark brown hand-inked outlines like the tuft. No carrot, no face, no extra plants, no background, no scenery, no cream border, no pale keyline, no shadows, gradients, highlights, glow, lettering or symbols. Transparent PNG.
```

## `storm_cloud.png`

1024 × 512 px with 10 px on each side.

References in order

1. `ref/fall.png`
2. `ref/tuft.png`

```text
Turn the falling-carrot print in image 1 (fall.png) into a storm-cloud print from the same paper game. Keep the drawing style and exact orange carrot tips and olive green leaf shapes. Hide most of the carrots inside a single broad, chubby, grumpy-looking slate blue-grey storm cloud. Show only three short pointed orange carrot tips and a few small green leaves peeking DOWN out of its flat underside as though about to fall. They are tucked into the cloud, attached along the bottom, at slightly different lengths and angles. No floating objects. Remove motion lines and cream backing completely. Image 2 (tuft.png) is the style reference for bold tapered dark chocolate-brown ink, simple shapes and fine crumpled paper fibres.
Front view. Make a very wide, compact single cloud silhouette with just three or four plump round bulges across the top and a long flat bottom. Heavy and brooding through shape and colour alone, absolutely NO FACE. One broad dark slate blue-grey flat shape with a lighter slate blue-grey flat cut-paper band across the rounded top. Crisp colour breaks, fine crumpled paper texture in EVERY fill. Match the reference's hand-inked dark chocolate brown contour. Very simple, graphic, readable at a tiny size.
Wide landscape game sprite 1024 x 512. The complete cloud WITH its tips is just over twice as wide as high. Fill the width with 10 px of transparent space at either side. Keep the entire silhouette in frame. True transparent background touching the brown ink directly. No cream or white outline, no sticker backing, no gradients, glow, shadows, scenery, text, lightning, raindrops, eyes, mouth or symbols.
```
