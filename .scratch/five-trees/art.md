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
