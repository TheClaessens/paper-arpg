# Art prompts for the first act

Codex's built-in image generation made these on 24 December 2026, from these prompts, with prints already in the game
as references: the fox for the style, the garden sheets for the world, and the Boss's approved study.

## Title and Class screens

```text
Paint two wide backgrounds for a paper action RPG on a phone held sideways. STYLE, match ref/fox_style.png exactly: dark brown ink line, flat paint in 2 or 3 values, crumpled-paper fibre. Use your built-in image generation. No SVG, no shapes drawn in code. No readable words or letters anywhere. Their world is ref/world.png: a ruined limestone garden with dark teal leaves, poppies, daisies and red postboxes. Hero: the fox postman in ref/fox_style.png.
1. title.png, 2048x1024: the title screen. The fox seen from behind and a bit to the side stands small at the garden gate on the RIGHT third, cape in the wind, holding one letter. Beyond the arch the garden rises like a pop-up book, layer behind layer of cut paper, and far off, half hidden in dusk light, the silhouette of a giant hare's ears made of folded letters. The LEFT half is calm dark teal foliage with low detail, because the title and buttons go there. Keep everything important out of the outer 8 percent.
2. class.png, 2048x1024: a table top seen from the front and slightly above, warm paper garden paving on a round board, with exactly THREE empty round navy game stands (flat discs with a dark slot across the top for a paper figure) in a row: the middle one bigger and nearer, in a pool of warm light, the two others at its sides in shade. No figures at all. The middle stand's top is at the exact horizontal centre of the picture, about 70 percent down. Dark teal foliage behind, low detail.
Save both in the current folder as PNG.
```

## The Boss

```text
Draw the sprite sheet of a game boss. STYLE, match ref/fox_style.png exactly: dark brown ink line, flat paint in 2 or 3 values, crumpled-paper fibre. Use your built-in image generation. No SVG, no shapes drawn in code. No readable words or letters anywhere.
ref/boss_hare.png is the approved design: a giant hare folded out of undelivered letters. Keep that creature exactly: airmail ears, red wax seal eyes, jagged torn-paper mouth, stamps, twine.
Make boss_sheet_poses.png: 2048x2048, truly transparent background, a strict 2x2 grid of 1024x1024 cells, one full-body drawing per cell, all facing RIGHT, the same size, feet on the same line 60 px above the bottom of each cell, at least 50 px clear on every side, nothing crossing into another cell.
Top left: standing, heavy and hunched, front paws hanging, breathing, menacing (idle).
Top right: walking, one big foot lifted, leaning forward (walk).
Bottom left: crouched and coiled low to jump, ears flat back, paws pulled in (about to leap).
Bottom right: slamming, both front paws and its weight smashed down on the ground in front, ears flying up, a few loose envelopes shaken off close to the body (slam).
No ground, no floor shadow, no base, no border, no glow. Save the file in the current folder, check the corners are transparent and write to notes.txt the pixel bounds of the drawing in each cell and the x of the middle between its feet.
```

## Parcel and ribbon

```text
Draw three separate game props, each its own PNG with a truly transparent background. STYLE, match ref/fox_style.png exactly: dark brown ink line, flat paint in 2 or 3 values, crumpled-paper fibre. Use your built-in image generation. No SVG, no shapes drawn in code. No readable words or letters anywhere. Also match how the objects in ref/props.png and ref/abbey.png are painted. No floor shadow, no border, no glow.
1. parcel.png, 1024x1024: a small brown paper parcel tied with red twine, one blue airmail stamp with only a picture of a carrot, a corner torn open with warm light and a carrot leaf peeking out. Seen from slightly above, friendly and tempting. Fills 80 percent, bottom of the parcel 60 px above the lower edge.
2. ribbon.png, 1536x512: a barrier to close a garden arch: a wide airmail ribbon with diagonal red, cream and blue stripes, tied across, slightly sagging, with a big red wax seal in the middle and torn ends left and right. Straight front view. Fills the width.
3. ribbon_torn.png, 1536x512: the same ribbon torn open in the middle, both halves hanging down at the left and right, wax seal broken.
Save them in the current folder.
```

## The Level up: the rosette and the scraps

```
Generate two pictures with your image generation tool for a paper action RPG on a phone. Do not draw SVGs or code shapes.
Look first at the pictures in ref/: game_screenshot.png is the game, fox_action.png is the hero (a fox courier, the "Briar Post"), props.png the garden props.

STYLE, match ref/fox_action.png exactly: dark brown ink line, flat paint in 2 or 3 values, crumpled-paper fibre, and a cream cut edge (#fff5dc) all round as if cut out with scissors. Not 3D, not glossy, no glow, no gradients.

They are for the moment the hero gains a level. It must read in half a second at about 220 px high on a phone, on top of any part of the game.

1. rosette.png, 1024x1024, truly transparent background. A big festive prize rosette made like a postal seal: a round scalloped wax-red and marigold seal, two swallow-tailed ribbon ends hanging below in deep blue with cream airmail stripes, a small pair of paper envelope wings at the left and right, a laurel of two green garden leaves. The round middle, about 40% of the width, is a plain empty cream disc: a number is drawn on it by the game. No letters, no numbers, no text anywhere. Symmetrical, facing the viewer, centred, filling about 92% of the canvas.

2. bits.png, 1024x256, truly transparent background: a row of exactly four separate small paper scraps for confetti, each centred in its own 256x256 cell and about 170 px large, nothing crossing a cell border: a marigold star, a small folded red-and-cream envelope, a deep blue swallow-tailed ribbon scrap, a green leaf. Same style, cream cut edge.

Generate rosette.png first and use it as the style reference for bits.png. Check that both have real alpha transparency (corner pixels alpha 0) and the exact sizes; fix them with a script if not. Save both in this folder. Then list the files and say what you checked.
```
