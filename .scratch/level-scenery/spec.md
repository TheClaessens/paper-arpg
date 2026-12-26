# Scenery for the opened-up Levels

Status: ready-for-human. On 25 December 2026 the developer asked for painted scenery in the five Levels that were opened
up after the Garden gate (`.scratch/garden-gate-scenery/spec.md`, whose look and rules hold here too). What each Level
is, and where everything stands, is Claude's own choice, to be judged by playing.

## A place each

Each Level looks like its name, so nobody takes one for the Garden gate or for another.

| Level | The place | What you remember |
|---|---|---|
| Fallen arch | The ruins of a great hall | The pier that still stands, the crown of the arch on the ground, the stone hare's head |
| Kitchen garden | A vegetable garden | The shed, the beehives, the scarecrow in its field, woven fences instead of flowers |
| Greenhouse | A glasshouse | Glass walls, the lily basin, lemon trees, benches of seedlings, a stove |
| Mill pond | A water mill | The mill and its wheel over the wall, the rowing boat, reeds, willows |
| Long garden | A grand formal garden | Trees clipped into hares, the summer house, rose beds, cypresses in a row |

## Rules

1. Nothing about the fights changes: the Enemies, chests, Pots, pillars, Parcels, Entrances and Exits stand where they
   stood, and so does the floor.
2. What is solid stays at least 0.75 from an Enemy, the Entrance and the Exit. Openings stay at least three tiles wide.
3. What is tall stands against the north and west walls or outside them, where it hides no ground to fight on.
4. The middle of each place has something to fight around and something on the ground to know it by. What lies on the
   ground (a field, a floor, a flower pattern) is quiet, and marks show over it.
5. No carrots lie about: a carrot on the ground is something to pick up (see the glossary).
6. A path of paving slabs leads from the Entrance onward. In the Fallen arch it leads to the rubble Burrow goes under.
7. What floats on the Mill pond stands in water nobody can walk on, so it needs no box.
8. Each Level has its own sheet of paintings, in `standin_art/<level>/`, so a Level loads only its own. Pieces two
   Levels share have the same painting on both sheets.

## How it is built

As the Garden gate, with two things more:

1. The packs have no shed, no mill and no glasshouse, so most models are our own, built from boxes, cones and balls in
   `tools/scenery_shapes.py`. `tools/scenery_pieces.py` lists each Level's pieces, from the packs and our own.
2. `tools/paint_scenery.py` takes the Level's name: `views <level> <folder>`, then `lay <level> <folder> <out>`.

The prompts are in `prompts.md` and the paintings, made smaller, in `paintings/`.

## Measured

On a Mac at 1600x900, a view as in play, before and after. The iPhone was not measured again.

| Level | Draws before | Draws after | Triangles after |
|---|---|---|---|
| Fallen arch, first room | 134 | 140 | 52,000 |
| Fallen arch, second room | 102 | 108 | 52,000 |
| Kitchen garden, middle | 243 | 213 | 78,000 to 105,000 |
| Greenhouse, middle | 182 | 187 | 72,000 |
| Mill pond, by the mill | 160 | 169 | 90,000 |
| Long garden, middle | 200 | 212 | 103,000 |

The Garden gate, which was measured on an iPhone, has 155 draws and 91,000 triangles in its middle.

Bots played each of the five Levels to its end several times. What could be walked to before can still be walked to.
Two things came out of it:

- They hung in two places, both since changed: a lamp in an opening of the Long garden took every carrot meant for an
  Enemy behind it, and a corner of the Mill pond behind the flour sacks hid an Enemy. So what is tall stays out of the
  openings between rooms, and a piece in a corner fills it.
- At the Mill pond a bot that starts there at Character level 1 died in 2 of 12 runs, and in none of 8 before. That is
  too few to tell; watch it when playing.
