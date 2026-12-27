# Sounds

The game's Sounds (see `GLOSSARY.md`), made by Codex, an AI, for the developer. Each `.tres` is one Sound and picks one of
its takes in `takes/`. Which moment plays which is set where the moment is: `.scratch/sound/spec.md` lists them.

Codex mixed them from the recordings below, with part of each Sound computed in code: the `make_sounds*.js` files in
`.scratch/sound/` made the takes (`loot_sounds.js` and `gold_sounds.js` those of the loot), and `.scratch/sound/level.js` set how loud each is. The recordings are the MP3 previews of CC0 sounds on
Freesound, decoded to 48 kHz mono, and aren't in this repository. CC0 asks for no credit; they get it here anyway.

| Sound | Takes | What it is made of | Recordings |
|---|---|---|---|
| `throw` | 3 | A paper flick and a cardboard swing give a passing swish a springy start. | 389438, 450043, 463763, 523230 |
| `hit` | 3 | A carrot bite and two snaps crunch over a box knock and a rabbit thump, followed by a little squash crackle. | 106392, 174941, 383110, 386007, 465450, 764585 |
| `super_throw` | 3 | Flapping paper drives a foil shimmer over a box slap, a cardboard swing and two swishes. | 389438, 463763, 465450, 523230 |
| `super_hit` | 3 | Carrot snaps, a bite, two cardboard impacts and a fall on dirt drive a deep thud and a foil ring as pepper, squash, carrot and celery fragments bounce away. | 106392, 174941, 251648, 364932, 383110, 385965, 504626, 542556, 764585, 862073 |
| `dive` | 3 | Paper, a cardboard swing and a swish drop with a lip pop into a dirt thud before quickening trowel strokes through soil and leaves. | 202230, 210867, 260130, 384362, 389438, 463763, 523230, 696531 |
| `pop` | 3 | A cork pop rises over a hollow box knock, a paper flap and a reversed cardboard swing as loose soil and leaves patter down. | 260130, 384362, 389438, 465450, 523230, 676000, 696531 |
| `sprout` | 3 | A trowel scrape, pulling roots and a carrot snap give way to a rising lip pop, a springy box tap and two paper flicks. | 174941, 202230, 387083, 389438, 450043, 465450, 696531 |
| `swing` | 3 | A sliding sheet and two paper flicks give a passing swish a fluttering edge. | 389438, 450043, 463763, 464302 |
| `headbutt` | 3 | Two muted cardboard taps, a rabbit foot and a muffled carrot snap excite a hollow knock that springs back. | 364932, 386007, 465450, 764585 |
| `land` | 3 | A carrot snap, a tiny box tap and a spade strike give way to a few grains of soil and a rustle of leaves. | 174941, 260130, 384362, 465450, 696531 |
| `hurt` | 3 | A box kick and two cardboard knocks give a low thud as layers of flapping paper crumple together. | 251648, 389438, 450043, 465450, 487999 |
| `down` | 3 | Flapping sheets, pulled root fibres and cardboard taps fold into a descending paper slide with a muffled swish underneath. | 387083, 389438, 450043, 463763, 464302, 465450 |
| `patch` | 2 | Shovelled soil and trowel strokes lift a bed of roots, leaves, snapping celery and paper fronds on rising cardboard resonances. | 260130, 384362, 387083, 389438, 465450, 696531, 862073 |
| `pickup` | 3 | A carrot snap and bite, a second crispy bite and a celery fleck surround a short rising lip pop with a springy resonance. | 106392, 174941, 202230, 718593, 862073 |
| `super_gain` | 1 | A carrot snap, two bites, a lip pop and a celery fleck lead into box taps and paper flicks with modelled wood and foil resonances. | 106392, 174941, 202230, 364932, 389438, 450043, 465450, 718593, 862073 |
| `level_up` | 1 | Paper flicks, a cardboard swing, box strikes, carrot snaps and celery build to a broad stamp with modelled wood and foil resonances. | 174941, 364932, 389438, 450043, 465450, 523230, 764585, 862073 |
| `ui_focus` | 3 | A soft tap on a box flexes a modelled card under a faint brush of sliding and rustling paper. | 450043, 464302, 465450 |
| `ui_press` | 3 | A hand tap on a box bends the card while a paper flap, a rustle and tiny squash crackles seal the sticker. | 364932, 383110, 389438, 450043 |
| `ui_back` | 2 | Tiny tears from a squash give sliding and rustling paper a sticky pull before the last corner flicks free. | 383110, 389438, 450043, 464302 |
| `ui_open` | 2 | Two flapping sheets spring open along a bending crease over the sound of paper sliding and rustling. | 389438, 450043, 464302 |
| `ui_close` | 2 | A sliding sheet and two flaps fold against a muted cardboard tap that resonates through the spine. | 389438, 450043, 464302, 465450 |
| `ui_refuse` | 2 | Two pairs of muted box taps make the hollow sides vibrate, with the second knock a little lower. | 364932, 465450 |
| `point_spent` | 2 | Box strikes and a paper flap drive a rubber stamp with a rising lip pop and a bright paper lift. | 202230, 364932, 389438, 450043, 465450 |
| `slot_set` | 2 | Paper slides into a cardboard groove and a carrot snap locks it against a springy box tap. | 174941, 450043, 464302, 465450 |
| `set_out` | 1 | A box stamp and lip pop lead into paper and squash pulling taut, carrot snaps, a cardboard swish and a satchel thud with rising foil shimmer. | 174941, 202230, 251648, 364932, 383110, 389438, 450043, 463763, 464302, 465450, 523230, 764585 |
| `step` | 6 | Each box tap sets cardboard and stone vibrating briefly while sliding paper and loose soil make the scuff. | 464302, 465450, 696531 |
| `postbox` | 2 | A modelled iron flap rattles on a sticky spring hinge with muted box impacts at the stops and loose paper sliding and fluttering inside. | 389438, 450043, 464302, 465450 |
| `learn` | 1 | Carrot and celery snaps twang like string as paper, pepper and squash rip apart to reveal a card with a box tap and ringing foil. | 383110, 385965, 389438, 450043, 464302, 465450, 764585, 862073 |
| `ribbon_tear` | 2 | Paper, pepper, squash and pulled plant fibres stretch over a vibrating ribbon until two carrot snaps release the ends. | 174941, 383110, 385965, 387083, 389438, 450043, 464302, 764585 |
| `roots` | 3 | Pulled plant fibres, soil and snapping celery drive a woody creak before a rabbit thump and a box strike land together. | 386007, 387083, 465450, 696531, 862073 |
| `grow` | 3 | Trowelled soil and a pulled root squeak into a tiny lip pop with a springy centre and a fleck of leaf. | 202230, 260130, 387083, 696531 |
| `sting` | 3 | Slivers of snapping celery and torn squash set tiny thorns vibrating over a crackle of dry leaves. | 260130, 383110, 862073 |
| `wind_up` | 3 | Sliding sheets and flapping paper drive a rising card creak with little catches of pulled root fibre and a final paper tick. | 387083, 389438, 450043, 464302 |
| `big_step` | 3 | A rabbit thump and two box taps drive a heavy card sole as a loose paper cuff scuffs the ground. | 364932, 386007, 389438, 450043, 465450 |
| `roll` | 3 | Rippling sheets and a low passing swish wrap around repeated box taps that rattle like a paper tube over tile joints. | 389438, 463763, 464302, 465450 |
| `crash` | 3 | A box kick and a stiff box slap meet a dry carrot snap as flapping paper and pulled root fibres buckle together. | 174941, 251648, 387083, 389438, 450043, 465450 |
| `plane_throw` | 3 | A paper flick launches a swish and a sliding sheet through a whistling fold with little flaps along the trailing edge. | 389438, 450043, 463763, 464302 |
| `plane_hit` | 3 | A pinched carrot tip and a small cardboard tap jab together before two paper corners fold shut. | 174941, 389438, 450043, 465450 |
| `boss_wake` | 1 | Sliding and flapping sheets gather over a hollow swish and a card swing until box strikes and a carrot snap lock the last deep fold. | 251648, 364932, 389438, 450043, 463763, 464302, 465450, 523230, 764585 |
| `boss_wind_up` | 2 | A box flex, sliding sheets, pulled root fibres and a low swish feed a rising card creak that tightens right up to the slam. | 364932, 387083, 389438, 450043, 463763, 464302, 465450 |
| `boss_slam` | 3 | A box kick, cardboard strikes and a heavy fall set a modelled stone floor ringing as a swing and a swish scatter flapping sheets. | 251648, 364932, 389438, 450043, 463763, 464302, 465450, 504626, 523230 |
| `boss_step` | 3 | A rabbit thump, heavy box strikes and a box kick bring a stack of flapping and sliding letters down in layers. | 251648, 364932, 386007, 389438, 450043, 464302, 465450 |
| `boss_unfold` | 2 | Three box slaps and dry carrot snaps close giant folds with a sliding sheet and a rush of flapping paper between them. | 364932, 389438, 450043, 464302, 465450, 764585 |
| `boss_dive` | 2 | A cardboard swing and two swishes sweep past with air resonating in the folds as a sliding sheet and loose wing edges flutter. | 389438, 450043, 463763, 464302, 523230 |
| `boss_bounce` | 3 | A muffled box impact, a rabbit foot and a box strike compress a hollow ball as crushed pepper and layers of paper crunch and spring back. | 385965, 386007, 389438, 450043, 465450, 487999 |
| `boss_down` | 1 | Box taps and pulled fibres let paper folds go one by one before a cardboard swing and swishes lift a shower of sheets that falls to a single soft landing. | 387083, 389438, 450043, 463763, 464302, 465450, 523230 |
| `drop` | 3 | Box taps and fluttering paper give a wrapped parcel a hollow hop, two small knocks and a rustling settle. | 389438, 450043, 465450 |
| `drop_rare` | 2 | A paper parcel hops on box taps and settles with a larger card strike that sets modelled wood and foil ringing. | 364932, 389438, 450043, 465450 |
| `drop_legendary` | 1 | A box hits the dirt, a cardboard swing sends paper scraps flying up, and box taps and paper flicks set a wood and foil chord ringing. | 251648, 364932, 389438, 450043, 464302, 465450, 504626, 523230 |
| `gold` | 4 | Cardboard taps give two or three short brass clinks as a sheet slides and folds around the coins. | 364932, 389438, 450043, 464302, 465450 |
| `gold_lands` | 2 | Cardboard taps with a muffled brass ring patter over rustling paper, dry leaves and soft soil. | 260130, 364932, 389438, 450043, 465450, 696531 |
| `equip` | 3 | Carrot snaps rattle a modelled brass buckle before a trowel brush and sliding sheets pull like cloth and cardboard taps pat the strap flat. | 174941, 389438, 450043, 464302, 465450, 696531, 764585 |
| `shield_block` | 3 | Two carrot snaps and a cardboard knock set a modelled tin lid wobbling with a paper flick on the rebound. | 174941, 389438, 465450, 764585 |
| `bell` | 2 | Cardboard taps drive a modelled brass bell and its bouncing clapper, with paper flicks and a swish at the handle. | 389438, 463763, 465450 |
| `dig` | 3 | Three trowel scrapes through dirt and leaves end in a rabbit thump, a shovelful of earth and little clods bouncing off the ground. | 260130, 384362, 386007, 696531 |
| `fuse` | 1 | Sliding paper and rustling leaves hiss under a quickening spray of pepper and celery cracks with little puffs of air. | 260130, 385965, 464302, 862073 |
| `bang` | 3 | A carrot snap and a box slap burst through flapping paper with a pressure thump, a sliding swish and a patter of paper scraps. | 364932, 389438, 450043, 463763, 464302, 542556 |
| `scurry` | 4 | A sped-up cork pop squeaks against a sliding sheet as two paper flaps crumple together. | 389438, 450043, 464302, 676000 |
| `quills` | 3 | A root tug and a celery snap launch swishes edged with sliding paper before tiny carrot snaps prick cardboard. | 174941, 387083, 463763, 464302, 465450, 862073 |
| `secret` | 1 | Carrot cracks, dirt falls and spade strikes become tumbling stones under a dusty swish of leaves and paper before box taps pluck a wooden spring. | 210867, 260130, 364932, 384362, 450043, 463763, 464302, 504626, 764585 |
| `stamp` | 3 | A tiny paper flick leads into a soft cardboard tap that rises in pitch as the stamp curls up. | 389438, 450043, 465450 |
| `gear` | 2 | Sliding paper and snapping root fibres make the parcel tear, followed by two rising box taps with a warm wooden resonance. | 364932, 387083, 389438, 450043, 464302, 465450 |
| `chest` | 2 | Short cardboard taps, sliding paper and pulled root fibres make the lid creak between the latch knock and a swish of paper scraps. | 364932, 387083, 389438, 450043, 463763, 464302, 465450 |
| `stick` | 3 | A lip pop, pepper and squash give the paper a wet pat before layered cardboard strikes make the stamp thump against a wooden desk. | 202230, 364932, 383110, 385965, 389438, 450043, 464302, 465450 |
| `reveal` | 1 | Flapping sheets, swishes and a cardboard swing gather into a broad stamp made from box strikes and a box kick, with modelled wood and foil ringing over the settling paper. | 251648, 364932, 389438, 450043, 463763, 464302, 465450, 523230 |

## Arena Sounds

`.scratch/sound/arena_sounds.js` remixes the existing takes below. It runs on the repository WAVs and
uses the same `level.js` for loudness. The short folds leave space between hits even on an Express map.

```sh
mix=$(mktemp -d)
node .scratch/sound/arena_sounds.js "$mix"
node .scratch/sound/level.js "$mix" sounds/takes
```

| Sound | Takes | What it is made of | Source Sounds |
|---|---|---|---|
| `harpoon_track` | 2 | A rising, drawn-out creak with small catches of paper fibre. | `boss_wind_up`, `wind_up` |
| `harpoon_lock` | 2 | A sharp click as cardboard catches in a groove. | `plane_hit`, `slot_set` |
| `harpoon_release` | 2 | A quick paper flick and two sharp swishes as the cable pays out. | `plane_throw`, `quills` |
| `harpoon_snag` | 2 | The post gives with a dry snap and a short metallic rattle. | `crash`, `shield_block` |
| `wave_swell` | 2 | A broad rush rises under a low paper creak. | `boss_dive`, `boss_wind_up` |
| `wave_front` | 2 | A low impact gives way to air rushing through the folds. | `boss_slam`, `boss_dive` |
| `fold_mark` | 2 | Paper fibres pull apart as the sheet tightens. | `ribbon_tear`, `wind_up` |
| `fold_strike` | 2 | A sharp cardboard slap on a short hollow impact. | `boss_bounce`, `boss_unfold` |

The Hedge Warden's `warden_roll_warning` and `warden_thorns_warning` use the `ribbon_tear` and
`roots` takes. `heron_leap_warning` uses the `wind_up` takes. Each warning has its own resource
so cancelling it leaves other uses of the same takes playing.

## Recordings

- 106392: [carrotnom.wav](https://freesound.org/people/j1987/sounds/106392/) by j1987
- 174941: [Snapping Carrot.wav](https://freesound.org/people/ABouch/sounds/174941/) by ABouch
- 202230: [Pop sound](https://freesound.org/people/deraj/sounds/202230/) by deraj
- 210867: [Falling In Dirt.wav](https://freesound.org/people/FocusBay/sounds/210867/) by FocusBay
- 251648: [kick cardboard box.wav](https://freesound.org/people/myluckyfeet/sounds/251648/) by myluckyfeet
- 260130: [Hand digging dirt, leaves crunch.wav](https://freesound.org/people/SpliceSound/sounds/260130/) by SpliceSound
- 364932: [hit-tap-strike-cardboard-box-13-times.wav](https://freesound.org/people/newagesoup/sounds/364932/) by newagesoup
- 383110: [Squash Breaking and Ripping - Senn K6 SD 788T.wav](https://freesound.org/people/lunchmoney/sounds/383110/) by lunchmoney
- 384362: [Digging a Hole and Shovelling Soil/Dirt 2](https://freesound.org/people/Ali_6868/sounds/384362/) by Ali_6868
- 385965: [Long Wet Pepper Crunch with Rip.wav](https://freesound.org/people/minituffy/sounds/385965/) by minituffy
- 386007: [Rabbit Thump on Soil](https://freesound.org/people/kessir/sounds/386007/) by kessir
- 387083: [Pull Plant](https://freesound.org/people/Jofae/sounds/387083/) by Jofae
- 389438: [Papers Flapping; Intense; 2.wav](https://freesound.org/people/RossBell/sounds/389438/) by RossBell
- 450043: [paper sheets handling flapping grab pick up.wav](https://freesound.org/people/kyles/sounds/450043/) by kyles
- 463763: [throw swish x12 HZA 07-03-2019.wav](https://freesound.org/people/hz37/sounds/463763/) by hz37
- 464302: [PaperSlide.wav](https://freesound.org/people/eyesonlegs/sounds/464302/) by eyesonlegs
- 465450: [foley_Cardboard Box Hit.wav](https://freesound.org/people/ittou/sounds/465450/) by ittou
- 487999: [Cardboard_Small Impact_06.wav](https://freesound.org/people/BenDrain/sounds/487999/) by BenDrain
- 504626: [BODY FALL - V HVY - DIRT](https://freesound.org/people/leonelmail/sounds/504626/) by leonelmail
- 523230: [Hard Swing 1](https://freesound.org/people/magnuswaker/sounds/523230/) by magnuswaker
- 542556: [OWI_Carrot Snap.wav](https://freesound.org/people/matthewHoldenSound/sounds/542556/) by matthewHoldenSound
- 676000: [S24-24 Comedy cartoon cork pop.wav](https://freesound.org/people/craigsmith/sounds/676000/) by craigsmith
- 696531: [Digging Into Soft Soil with Small Trowell.wav](https://freesound.org/people/dhallcomposer/sounds/696531/) by dhallcomposer
- 718593: [Crispy bite](https://freesound.org/people/JoMungus/sounds/718593/) by JoMungus
- 764585: [Carrots Snapping](https://freesound.org/people/elricadavis/sounds/764585/) by elricadavis
- 862073: [260710- Celery Stalk Snap 1](https://freesound.org/people/Valerie-Vivegnis/sounds/862073/) by Valerie-Vivegnis
