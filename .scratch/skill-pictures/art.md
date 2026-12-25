# The brief Codex drew the pictures from

One brief for the look, and one list of pictures per run. The first ten, which set the look, came from an
earlier brief with the same rules; they were the style reference for the rest.


A paper-craft action RPG for phones. A fox postie fights zombie hares with carrots. The pictures are the faces of round buttons, 55 pt across: five Skills on the skill bar, and the Nodes of each Skill's tree, which change what the Skill does. The game's director has **approved the look in `approved/`**. Look at all of those first, especially `contact_small.png`. Your pictures join that set and must seem drawn on the same afternoon.

## The look, as approved

- **One action, one actor, one glance.** At most three shapes you could name. The actor fills 75 to 85% of the circle and may be cropped by it. Cover any part with a thumb: if the picture still says the same, that part goes.
- **The backdrop is one flat colour**, exactly the one given. No sun, ground strip, horizon, texture or gradient.
- One bold dark brown contour (`#3a1f14`, about 3% of the picture), few inner lines, no pale cut edge, no drop shadow. Two flat values per colour, light from the upper left, one highlight patch on a carrot, a trace of paper fibre in the actor only.
- Soft, chalky colours. Gold is only for the Super carrot, and it is always gold: `ref/super_carrot.png`.
- The same fox, carrot, hare and carrot fighter as in `ref/` and `approved/`. The fighter is called Sprout: an orange round carrot head, leaves on top, a scowl, dark fists, a blue scarf, a bottle cap for a hat where there is room.
- Never: letters, numbers, arrows, plus signs, clocks, skulls, sparkles, glow, gloss, speed lines, 3D, postage stamp shapes.

## The backdrops are a code

| In every tree | Backdrop |
| --- | --- |
| First opening Node | `#A9D3D2` mint |
| Second opening Node | `#5F86B5` blue |
| The Node that spends a golden Super carrot | `#8D6FA6` purple |
| First deep Node | `#E2A08F` rose |
| Second deep Node | `#D9CF8A` straw |

Within one tree the five must also differ in **silhouette**: check them in black. They stand side by side and the player chooses between them.


| File | Backdrop | What it does | Show |
| --- | --- | --- | --- |
| `node_rapid_carrots` | blue | Throws much faster, each carrot weaker | **Redraw.** The approved one's second carrot is too small and vanishes. Three slim carrots of nearly the same size in single file, nose to tail on one diagonal rising to the right, overlapping if needed, the first and last cropped by the circle. Never a fan: `node_bunch` is that |
| `skill_carrot_patch` | `#A5C46C` | A bed on the ground that slows enemies | **Redraw, much bigger.** The approved one is a small biscuit in an empty button. The bed fills the circle from edge to edge and is cropped by it, two wide furrows, three big tufts of leaves with orange shoulders. A flat place, not a face |
| `node_garden` | mint | The bed grows 3 carrots to pick up | Three fat ripe carrots standing half out of one strip of soil, shoulder to shoulder |
| `node_grabbing_roots` | blue | Enemies that step on the bed get stuck | One thick root coiled tight round a hare's foot |
| `node_golden_bed` | purple | Spends a Super carrot for a stronger bed | One golden carrot planted in a broad heap of soil, only its big shoulders and leaves showing. Low and wide |
| `node_ripe` | rose | When the bed ends, its carrots burst | One carrot bursting apart: the root split into three or four big chunks flying out from the middle |
| `node_nettles` | straw | Nettles hurt every enemy on the bed | One big nettle leaf with bold saw teeth and a few fat stinging hairs, upright |
| `travel_health` | ivory `#FFF3DA` | +8% health of the ally | One plain heart, as a sign |
| `travel_duration` | ivory `#FFF3DA` | +10% how long it lasts | A burning candle stub, as a sign. Not an hourglass: that is cooldown |
| `travel_size` | ivory `#FFF3DA` | +8% radius | One large ring with a small solid dot in its centre, as a sign |

The three `travel_` signs are **much simpler than Nodes on purpose**: a flat printed sign in dark brown with one accent in airmail red `#E0513F`, no outline, no shading, about 60% of the circle, exactly in the manner of `approved/travel_cooldown.png`, `travel_damage.png`, `travel_range.png` and `travel_speed.png`.


**Burrow**: the fox dives into the ground, tunnels ahead unseen and pops up elsewhere (`approved/skill_burrow.png`). These are its Nodes.

| File | Backdrop | What it does | Show |
| --- | --- | --- | --- |
| `node_popping_carrot` | mint | The fox pops up in a burst that also sets off carrots lying near | The fox's furious face shooting up out of a burst of soil, seen from the front, cap on. Tall, bursting upwards |
| `node_plough` | blue | Hits and shoves aside everyone in the path | A tunnel ridge as a wedge, like a ship's bow, coming at us low and wide with ear tips on top, flinging one hare aside or two clods. Broad and pushing sideways |
| `node_harvest` | purple | Carries every carrot along the path to where he comes up | The fox's dark paw coming up out of the soil, gripping a bunch of orange carrots by the leaves. (Purple by its place in the tree. No gold here) |
| `node_trapdoor` | rose | The entrance stays open and traps the first enemy on it | A round dark hole with two hare ears and two paws at its rim, sinking in |
| `node_second_tunnel` | straw | He may burrow once more straight after | Two mounds side by side, ears poking out of one, tail tip vanishing into the other |

**Sprout**: a small furious carrot fighter who grows out of the ground and fights beside the fox (`approved/skill_sprout.png`). These are its Nodes. He is in most of them, so **pose and crop must tell them apart**, not the face.

| File | Backdrop | What it does | Show |
| --- | --- | --- | --- |
| `node_slinger` | mint | He throws small carrots from a distance | Sprout in profile, arm back, a small carrot in a sling or in his hand about to fly |
| `node_bodyguard` | blue | Enemies go for him first; tougher, hits softer | Sprout square behind a big round shield made of a jam-jar lid, only eyes and leaves over it |
| `node_big_sprout` | purple | Spends a Super carrot for a giant who slams everyone round him | Seen from below: an enormous **golden** Sprout, both fists over his head, too big for the circle |
| `node_twins` | rose | Two of them, each weaker | Two small Sprouts back to back, a symmetrical pair |
| `node_last_crunch` | straw | When he dies he bursts | Sprout's head cracking apart in big pieces from the middle, one last grin. Round and flying outwards |


**Carrot Rain**: carrots fall points-first from the sky on an area.

| File | Backdrop | What it does | Show |
| --- | --- | --- | --- |
| `skill_carrot_rain` | `#5FB0B3` | The Skill itself | **Redraw, fuller.** The approved one has a lot of empty button and the cloud is a scrap at the edge. Three big carrots, points down, at staggered heights, overlapping the lower edge of one broad dark blue cloud that fills the top quarter |
| `node_planted_rain` | mint | Two of the carrots stay in the ground to pick up | Two carrots stuck **point down** in one strip of soil at different leans, like darts, whole roots showing |
| `node_big_one` | blue | One giant carrot instead of many | One colossal orange carrot straight down, filling the circle, its point just touching the head of one tiny worried hare. The difference in size is the joke |
| `node_golden_rain` | purple | Spends a Super carrot for twice as many over a wider area | Many small golden carrots, five or six, points down in an even slant. No cloud |
| `node_storm_cloud` | rose | The rain follows the nearest enemy | One grumpy dark blue cloud with a scowl, leaning forward, one carrot hanging from it. A cloud with a face, no other weather |
| `node_crater` | straw | Where carrots land the ground slows enemies | A wide cracked crater seen from above at a slant, a carrot's leaves just showing in the middle. Low and wide |

The big one and `approved/node_super_throw.png` are both one huge carrot: orange against gold, straight down against sideways, with a hare against none.

## How to work

1. Write one line per picture first: what it shows, its silhouette, what in its tree it could be mistaken for. Fix clashes there. The table's "show" column is a strong suggestion; a clearer idea that is as simple is welcome.
2. Built-in image generation for every illustration, with two or three fitting pictures from `approved/` attached as the style each time, and the finished ones of your own as you go. Code only for cropping, resizing, flattening the backdrop to its exact colour and contact sheets. A Python with PIL is in `~/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/bin/python3`.
3. Put yours in circles at 120 px and 64 px in one sheet together with `approved/`. Redo what is smaller, busier, softer or differently inked than its neighbours, and what you would have to explain. Expect to redo at least three.

## Deliver in `final/`

Each picture as `<file>.png`, **512 × 512, opaque, full-bleed**, sRGB. The game cuts it to a circle, so nothing that matters in the corners. In the tree a small tag covers the middle of the bottom edge and a small badge the top right: nothing essential there. Also `contact_small.png` (circles at 120 and 64 px, tree by tree). Work only in this folder, trials in `work/`. About 20 minutes.

# The second round: four redraws

Four were too small or unclear on a phone. The brief was the same, with this list.

| File | Backdrop | What it does | What is wrong, and what to show |
| --- | --- | --- | --- |
| `node_rapid_carrots` | blue | Throws much faster, each carrot weaker | A thin string of beads: small, and half the circle is empty. Show **two big carrots close behind each other** on a diagonal rising to the right, parallel and overlapping, the front one whole and the back one half hidden behind it and cropped by the circle. Together they fill 85% of the width and at least half the height. Not a fan from one point: that is `node_bunch` |
| `node_harvest` | purple | Carries every carrot along the path to where he comes up | The arm is the same orange as the carrots and reads as one more carrot. Show **the fox's happy face, seen from the front, peeking out of a mound with three carrots crosswise in his mouth**, or a clearer idea of the same simplicity. The fox's face must differ from `node_popping_carrot`: cap off, eyes closed, content, mouth full |
| `node_golden_rain` | purple | Spends a Super carrot for twice as many over a wider area | Six tiny carrots, a pattern. Show **four large golden carrots**, points down, slanted alike, overlapping the circle's edge so it looks as if there are many more, the front one nearly half as tall as the circle |
| `node_crater` | straw | Where carrots land the ground slows enemies | A small biscuit. Show the crater **much bigger**: its rim runs from edge to edge of the circle and is cropped by it left and right, thick cracks run from it towards us, and one orange carrot top with leaves stands in the hole, all in the upper two thirds |

The signs of the Travel nodes, The big one, Storm cloud and Ripe were then moved up in their square, as the
Rank covers the lower edge of a button.

# The third round: Attack and Fireball

| File | Backdrop | What it does | Show |
| --- | --- | --- | --- |
| `skill_attack` | `#E8C45A` mustard | The postie swings a quick blow at close range | The fox's dark fist gripping one big sealed envelope like a hatchet, mid swing, on a diagonal |
| `skill_fireball` | `#D9705A` soft red | Throws a burning letter that bursts | One folded letter with a blue seal, wrapped in one simple flame of two flat tones, flying to the right |
