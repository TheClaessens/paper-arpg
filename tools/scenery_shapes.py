"""Models for scenery no pack has, built from boxes, cones and balls (tools/paint_scenery.py bends and paints them).

Each function that takes a Shape adds one thing to it. Metres, in Godot's axes: x east, y up, z south, with the
thing's middle at x 0, z 0 and its foot at y 0. The camera sees the south, the east and the top. A colour only
tells Codex what is what. Plain is fine: the painting brings the detail, the model the outline and the shadow.
"""
import math
import random

from mathutils import Euler, Vector

STONE, MOSS, WOOD, DARK, SOIL = (.80, .68, .50), (.45, .50, .20), (.45, .28, .16), (.25, .15, .10), (.36, .22, .15)
LEAF, TEAL, LIME, NAVY, ROPE = (.35, .48, .20), (.12, .36, .36), (.60, .68, .25), (.13, .20, .38), (.72, .58, .36)
RED, GOLD, CLAY, CREAM, IRON = (.68, .22, .16), (.82, .60, .20), (.70, .38, .24), (.88, .82, .68), (.14, .20, .23)
GLASS, WATER, ROSE, PLUM = (.62, .78, .74), (.12, .34, .42), (.80, .42, .44), (.45, .26, .42)
MINT = (.55, .68, .56)
# What is all holes, such as a net: shown to the painter, but only its painting ends up in the game.
NETS = ((.12, .36, .37), (.72, .58, .37))
_FACES = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def _corners(wide, tall, deep, top=1.0):
    foot = [(x * wide / 2, 0, z * deep / 2) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    return foot + [(x * top, tall, z * top) for x, _, z in foot]


class Shape:
    """Collects triangles, each as (three corners in Blender's axes, colour)."""

    def __init__(self):
        self.triangles = []

    def _add(self, corners, faces, colour, at, turn, euler=None):
        """`turn` is pitch, yaw and roll in degrees: about x, y and z."""
        rotation = (euler or Euler([math.radians(angle) for angle in turn], "ZXY")).to_matrix()
        placed = [rotation @ Vector(corner) + Vector(at) for corner in corners]
        middle = sum(placed, Vector()) / len(placed)
        for face in faces:
            for i in range(1, len(face) - 1):
                a, b, c = placed[face[0]], placed[face[i]], placed[face[i + 1]]
                if (b - a).cross(c - a).dot((a + b + c) / 3 - middle) < 0:
                    b, c = c, b
                self.triangles.append(([Vector((v.x, -v.z, v.y)) for v in (a, b, c)], colour))

    def box(self, colour, size, at, turn=(0, 0, 0), top=1.0):
        """Stands on `at`. `top` makes its top smaller or larger than its foot."""
        self._add(_corners(*size, top), _FACES, colour, at, turn)

    def beam(self, colour, start, end, thick):
        """A square post from one place to another."""
        way = Vector(end) - Vector(start)
        flat = math.hypot(way.x, way.z)
        turn = (math.degrees(math.atan2(flat, way.y)), math.degrees(math.atan2(way.x, way.z)), 0)
        self.box(colour, (thick, way.length, thick), start, turn)

    def cone(self, colour, low, high, tall, at, turn=(0, 0, 0), sides=8):
        """Stands on `at`: a drum if `low` and `high`, its radii, are alike."""
        ring = [(math.cos(i * math.tau / sides), math.sin(i * math.tau / sides)) for i in range(sides)]
        corners = [(x * low, 0, z * low) for x, z in ring] + [(x * high, tall, z * high) for x, z in ring]
        faces = [tuple(range(sides)), tuple(range(sides, 2 * sides))]
        faces += [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
        self._add(corners, faces, colour, at, turn)

    def ball(self, colour, size, at, turn=(0, 0, 0), sides=8, rows=5):
        """Its middle is at `at`. `size` is a radius, or three."""
        x, y, z = size if isinstance(size, tuple) else (size,) * 3
        corners = [(0, -y, 0), (0, y, 0)]
        for row in range(1, rows):
            up = -math.cos(row * math.pi / rows)
            out = math.sin(row * math.pi / rows)
            corners += [(x * out * math.cos(i * math.tau / sides), y * up, z * out * math.sin(i * math.tau / sides))
                        for i in range(sides)]
        at_row = lambda row, i: 2 + (row - 1) * sides + i % sides
        faces = [(0, at_row(1, i), at_row(1, i + 1)) for i in range(sides)]
        faces += [(1, at_row(rows - 1, i), at_row(rows - 1, i + 1)) for i in range(sides)]
        faces += [(at_row(row, i), at_row(row, i + 1), at_row(row + 1, i + 1), at_row(row + 1, i))
                  for row in range(1, rows - 1) for i in range(sides)]
        self._add(corners, faces, colour, at, turn)

    def gable(self, colour, size, at, turn=(0, 0, 0), thick=0.09):
        """A roof of two slopes, its ridge along x, its eaves at `at`."""
        x, y, z = size[0] / 2, size[1], size[2] / 2
        slope, tilt = math.hypot(y, z), math.degrees(math.atan2(y, z))
        for side in (-1, 1):
            rotation = Euler((0, math.radians(turn[1]), 0)).to_matrix()
            middle = Vector(at) + rotation @ Vector((0, y / 2, side * z / 2))
            self.box(colour, (x * 2, thick, slope + thick), middle, (tilt * side, turn[1], 0))

    def wall_gable(self, colour, size, at, turn=(0, 0, 0)):
        """The wall under a gable: a triangle, `size` as the roof's."""
        x, y, z = size[0] / 2, size[1], size[2] / 2
        corners = [(-x, 0, -z), (-x, 0, z), (-x, y, 0), (x, 0, -z), (x, 0, z), (x, y, 0)]
        self._add(corners, [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], colour, at, turn)


def _tuft(s, colour, at, tall, count=5, spread=25, wide=0.05, seed=1):
    """Upright leaves from one spot."""
    chance = random.Random(seed)
    for i in range(count):
        lean = chance.uniform(0.3, 1) * spread
        s.cone(colour, wide, wide * 0.25, tall * chance.uniform(0.75, 1), at, (lean, i * 360 / count + 20, 0), 4)


# The Kitchen garden

def shed(s):
    s.box(WOOD, (2.1, 1.25, 1.4), (0, 0, 0))
    s.wall_gable(WOOD, (2.08, 0.65, 1.4), (0, 1.25, 0))
    s.gable(NAVY, (2.45, 0.72, 1.75), (0, 1.2, 0))
    s.box(DARK, (0.62, 1.02, 0.06), (-0.45, 0, 0.72))
    s.box(GLASS, (0.5, 0.4, 0.06), (0.5, 0.55, 0.72))
    s.box(STONE, (0.8, 0.1, 0.35), (-0.45, 0, 0.92))
    s.box(GLASS, (0.06, 0.4, 0.45), (1.07, 0.55, 0.0))


def scarecrow(s):
    s.box(WOOD, (0.09, 1.25, 0.09), (0, 0, 0))
    s.beam(WOOD, (-0.55, 0.98, 0), (0.55, 1.03, 0), 0.07)
    s.cone(NAVY, 0.3, 0.13, 0.6, (0, 0.5, 0), sides=7)
    for side in (-1, 1):
        s.cone(NAVY, 0.1, 0.13, 0.4, (side * 0.08, 1.0, 0), (0, 0, -side * 95), 6)
        _tuft(s, ROPE, (side * 0.5, 1.0, 0), 0.16, 4, 60, 0.03, side + 3)
    s.ball(ROPE, (0.17, 0.19, 0.17), (0, 1.27, 0))
    s.cone(GOLD, 0.34, 0.3, 0.04, (0, 1.38, 0), (0, 0, 6), 9)
    s.cone(GOLD, 0.18, 0.05, 0.26, (0, 1.4, 0), (0, 0, 8), 7)
    s.ball(SOIL, (0.32, 0.1, 0.32), (0, 0.02, 0))


def beehives(s):
    s.box(WOOD, (1.9, 0.08, 0.55), (0, 0.3, 0))
    for x in (-0.75, 0.75):
        s.box(WOOD, (0.1, 0.3, 0.45), (x, 0, 0))
    for x, size in ((-0.6, 1.0), (0.03, 1.15), (0.64, 0.92)):
        low = 0.38
        for low_r, high_r, tall in ((0.25, 0.27, 0.12), (0.27, 0.25, 0.12), (0.25, 0.19, 0.11), (0.19, 0.08, 0.1)):
            s.cone(GOLD, low_r * size, high_r * size, tall * size, (x, low, 0), sides=9)
            low += tall * size
        s.box(DARK, (0.1, 0.09, 0.04), (x, 0.4, 0.255 * size))


def beans(s):
    """A row of bean poles along z."""
    for i in range(4):
        z = -0.9 + i * 0.6
        s.beam(WOOD, (-0.3, 0, z), (0.06, 1.55, z), 0.045)
        s.beam(WOOD, (0.3, 0, z), (-0.06, 1.55, z), 0.045)
    s.beam(WOOD, (0, 1.42, -1.05), (0, 1.42, 1.05), 0.045)
    chance = random.Random(5)
    for i in range(15):
        z, y = -0.95 + (i % 5) * 0.475, 0.25 + (i // 5) * 0.43
        s.ball(LEAF if i % 3 else LIME, (0.2, 0.2, 0.24),
               (0.27 * (1 - y / 1.6) + chance.uniform(-.03, .03), y, z), (0, i * 40, 0), 6, 4)


def _bed(s, wide, deep):
    s.box(SOIL, (wide - 0.1, 0.2, deep - 0.1), (0, 0, 0))
    for side in (-1, 1):
        s.box(WOOD, (wide, 0.25, 0.08), (0, 0, side * (deep / 2 - 0.04)))
        s.box(WOOD, (0.08, 0.25, deep), (side * (wide / 2 - 0.04), 0, 0))


def cabbages(s):
    _bed(s, 2.2, 1.1)
    for i in range(8):
        x, z = -0.78 + (i % 4) * 0.52, -0.25 + (i // 4) * 0.5
        s.cone(TEAL, 0.1, 0.25, 0.13, (x, 0.2, z), (0, i * 30, 0), 7)
        s.ball(LIME if i % 3 else PLUM, (0.17, 0.15, 0.17), (x, 0.36, z), (0, i * 50, 0), 7, 4)


def leeks(s):
    """A bed along z."""
    _bed(s, 1.1, 2.2)
    for i in range(10):
        at = (-0.25 + (i % 2) * 0.5, 0.2, -0.86 + (i // 2) * 0.43)
        s.cone(CREAM, 0.05, 0.05, 0.12, at, sides=5)
        _tuft(s, TEAL if i % 3 else LEAF, (at[0], 0.28, at[2]), 0.42, 4, 32, 0.05, i)


def cold_frame(s):
    s.box(WOOD, (1.6, 0.34, 0.9), (0, 0, 0))
    for x in (-0.4, 0.4):
        s.box(WOOD, (0.8, 0.05, 1.0), (x, 0.4, 0), (18, 0, 0))
        for i in (-0.18, 0.18):
            s.box(GLASS, (0.3, 0.03, 0.84), (x + i, 0.445, 0), (18, 0, 0))


def field(s, wide, deep):
    """Dug ground with furrows along z and rows of seedlings; it lies flat."""
    for i in range(wide * 2):
        x = -wide / 2 + 0.25 + i * 0.5
        long = deep - (0.25 if i % 3 == 1 else 0.0)
        s.box(SOIL if i % 2 else (.44, .28, .18), (0.5, 0.02, long), (x, 0, 0))
        if i % 2:
            for j in range(int(deep / 0.55)):
                s.box(LEAF, (0.16, 0.03, 0.16), (x, 0, -deep / 2 + 0.4 + j * 0.55), (0, 45, 0))


def wheelbarrow(s):
    s.box(WOOD, (0.55, 0.3, 0.75), (0, 0.28, 0), top=1.25)
    s.ball(SOIL, (0.3, 0.12, 0.4), (0, 0.58, 0))
    for x, z in ((-0.12, 0.1), (0.13, -0.08), (0.02, 0.22), (0.05, -0.25)):
        s.ball(CREAM if z > 0 else PLUM, 0.12, (x, 0.68, z), sides=6, rows=4)
        _tuft(s, LEAF, (x, 0.76, z), 0.2, 3, 30, 0.035, int(z * 100))
    for x in (-0.24, 0.24):
        s.beam(WOOD, (x, 0.3, 0.3), (x * 1.2, 0.46, -0.95), 0.055)
        s.box(WOOD, (0.06, 0.3, 0.06), (x, 0, -0.28))
        s.beam(WOOD, (x, 0.32, 0.3), (x * 0.3, 0.2, 0.62), 0.05)
    s.cone(DARK, 0.2, 0.2, 0.07, (0.035, 0.2, 0.62), (0, 0, 90), 10)


def barrel(s):
    s.cone(WOOD, 0.24, 0.3, 0.38, (0, 0, 0), sides=10)
    s.cone(WOOD, 0.3, 0.25, 0.36, (0, 0.38, 0), sides=10)
    s.cone(IRON, 0.29, 0.305, 0.05, (0, 0.2, 0), sides=10)
    s.cone(IRON, 0.3, 0.285, 0.05, (0, 0.52, 0), sides=10)
    s.cone(WATER, 0.21, 0.21, 0.02, (0, 0.74, 0), sides=10)


def _crate(s, at, turn, colour, size=0.5):
    x, y, z = at
    s.box(DARK, (size * 0.92, size * 0.6, size * 0.72), at, (0, turn, 0))
    s.box(WOOD, (size, size * 0.24, size * 0.8), (x, y + 0.02, z), (0, turn, 0))
    s.box(WOOD, (size, size * 0.24, size * 0.8), (x, y + size * 0.38, z), (0, turn, 0))
    if colour:
        for i in range(5):
            away = math.radians(i * 72 + turn)
            out = 0.13 * size / 0.5
            s.ball(colour, size * 0.2, (x + math.cos(away) * out, y + size * 0.64, z + math.sin(away) * out * 0.7),
                   sides=6, rows=4)


def crates(s):
    _crate(s, (-0.28, 0, 0.0), 6, CREAM)
    _crate(s, (0.32, 0, 0.1), -12, RED)
    _crate(s, (-0.2, 0.42, -0.05), -8, LIME)


def basket(s):
    s.cone(ROPE, 0.2, 0.29, 0.3, (0, 0, 0), sides=9)
    s.cone(WOOD, 0.31, 0.31, 0.05, (0, 0.28, 0), sides=9)
    for i in range(5):
        s.ball((LIME, PLUM, LEAF)[i % 3], 0.13, (math.cos(i * 1.257) * 0.14, 0.36, math.sin(i * 1.257) * 0.14),
               sides=6, rows=4)


def compost(s):
    for x in (-0.55, 0.55):
        for z in (-0.5, 0.5):
            s.box(WOOD, (0.09, 0.72, 0.09), (x, 0, z))
    for y in (0.08, 0.3, 0.52):
        s.box(WOOD, (1.2, 0.13, 0.05), (0, y, 0.52))
        s.box(WOOD, (0.05, 0.13, 1.1), (0.57, y, 0))
        s.box(WOOD, (0.05, 0.13, 1.1), (-0.57, y, 0))
    s.ball(SOIL, (0.52, 0.34, 0.48), (0, 0.52, 0))
    for i in range(6):
        s.ball((LEAF, LIME, GOLD)[i % 3], (0.15, 0.06, 0.12), (math.cos(i) * 0.26, 0.76, math.sin(i) * 0.24),
               (20, i * 60, 0), 5, 3)
    s.beam(WOOD, (0.15, 0.7, 0.1), (0.42, 1.45, -0.1), 0.045)


def sunflowers(s):
    for x, tall, turn in ((-0.26, 1.15, -10), (0.02, 1.45, 5), (0.28, 0.95, 14)):
        s.beam(LEAF, (x * 0.6, 0, 0), (x, tall, 0), 0.05)
        s.cone(GOLD, 0.23, 0.25, 0.04, (x, tall, 0.02), (62, 40 + turn, 0), 10)
        s.cone(DARK, 0.11, 0.1, 0.07, (x, tall, 0.02), (62, 40 + turn, 0), 8)
        for i, side in enumerate((-1, 1, -1)):
            s.ball(LEAF if i else TEAL, (0.17, 0.05, 0.1), (x * 0.8 + side * 0.13, tall * (0.25 + i * 0.2), 0.03),
                   (0, 30 * side, 25 * side), 6, 3)


def wattle(s):
    """One metre of woven fence along x, with something climbing on it."""
    for x in (-0.45, -0.15, 0.15, 0.45):
        s.cone(WOOD, 0.04, 0.035, 0.78 + 0.06 * (x > 0), (x, 0, 0), sides=5)
    for i in range(6):
        s.box(ROPE if i % 2 else WOOD, (1.0, 0.1, 0.1), (0, 0.04 + i * 0.105, 0.02 * (-1) ** i))
    for x, y in ((-0.35, 0.6), (-0.18, 0.72), (0.28, 0.25), (0.4, 0.45)):
        s.ball(LEAF, (0.12, 0.1, 0.06), (x, y, 0.07), sides=6, rows=4)


# The Fallen arch

def _ring(s, inside, outside, deep, at, start, end, stones, lie=0.0):
    """Blocks of an arch round `at`, from one angle to another. `lie` tips it over, in degrees."""
    chance = random.Random(int(start * 7 + end))
    tip = Euler((math.radians(lie), 0, 0)).to_matrix()
    step = (end - start) / stones
    for i in range(stones):
        angle = start + (i + 0.5) * step
        turn = math.radians(angle)
        out = (inside + outside) / 2 + chance.uniform(-0.04, 0.04)
        spot = tip @ Vector((math.cos(turn) * out, math.sin(turn) * out, 0)) + Vector(at)
        wide = math.radians(abs(step)) * outside * chance.uniform(0.86, 0.97)
        # The box stands on `at`, so start half its height lower.
        foot = Euler((math.radians(lie), 0, math.radians(angle)), "ZYX").to_matrix() @ Vector((0, wide / 2, 0))
        s._add([Vector(c) for c in _corners(outside - inside, wide, deep * chance.uniform(0.92, 1.05))], _FACES,
               STONE, spot - foot, (0, 0, 0), Euler((math.radians(lie), 0, math.radians(angle)), "ZYX"))


def great_pier(s):
    """What still stands of the great arch: a pier along the north wall and the first stones of the curve."""
    s.box(STONE, (1.5, 0.35, 1.2), (0, 0, 0))
    for i, wide in enumerate((1.24, 1.16, 1.2, 1.1)):
        s.box(STONE, (wide, 0.5, 0.95), (0.02 * (-1) ** i, 0.35 + i * 0.5, 0), (0, 2 * (-1) ** i, 0))
    s.box(STONE, (1.45, 0.2, 1.1), (0, 2.35, 0))
    _ring(s, 1.7, 2.6, 0.9, (2.15, 2.5, 0), 180, 128, 3)
    s.box(STONE, (0.7, 0.5, 0.8), (-0.15, 2.55, 0), (0, 0, 4))
    for x, y, z in ((-0.5, 0.35, 0.55), (0.45, 1.2, 0.5), (-0.4, 2.55, 0.45), (0.7, 0.3, 0.3)):
        s.ball(LEAF, (0.25, 0.2, 0.14), (x, y, z), sides=6, rows=4)


def fallen_ring(s):
    """The crown of the great arch, lying where it fell, half sunk."""
    _ring(s, 1.05, 1.75, 0.75, (0, 0.22, 0.75), 22, 158, 7, -72)
    for x, z in ((-1.3, 0.35), (1.25, 0.45), (0.1, -0.5)):
        s.ball(MOSS, (0.3, 0.12, 0.25), (x, 0.1, z), sides=6, rows=4)


def column_lying(s):
    """Three drums of a toppled column, along x."""
    for x, long, turn in ((-1.0, 0.85, 4), (0.0, 0.8, -7), (0.95, 0.7, 12)):
        s.cone(STONE, 0.36, 0.34, long, (x - long / 2, 0.34, 0.03 * turn), (0, turn, -90), 10)
    s.box(STONE, (0.3, 0.8, 0.8), (1.62, 0.0, 0.1), (0, 14, 8))


def column_stump(s):
    s.box(STONE, (0.95, 0.2, 0.95), (0, 0, 0))
    s.cone(STONE, 0.42, 0.36, 0.12, (0, 0.2, 0), sides=10)
    s.cone(STONE, 0.35, 0.34, 0.62, (0, 0.32, 0), sides=10)
    s.cone(STONE, 0.33, 0.2, 0.22, (0.03, 0.94, 0), (0, 0, 9), 7)
    s.ball(LEAF, (0.2, 0.3, 0.14), (0.05, 0.5, 0.32), sides=6, rows=4)


def ruined_wall(s):
    """A piece of the old hall along x, broken off in steps, with half a window."""
    chance = random.Random(8)
    for row, (left, right) in enumerate(((-1.3, 1.3), (-1.3, 1.3), (-1.3, 0.95), (-1.3, 0.35), (-1.25, -0.3))):
        x = left + (0.0 if row % 2 else 0.12)
        while x < right:
            wide = min(chance.uniform(0.4, 0.62), right + 0.1 - x)
            if not (0 < x + wide / 2 < 0.62 and 1 <= row <= 2):
                s.box(STONE, (wide * 0.97, 0.35, 0.42 * chance.uniform(0.9, 1.1)), (x + wide / 2, row * 0.36, 0))
            x += wide
    s.box(DARK, (0.6, 0.72, 0.1), (0.3, 0.36, -0.1))
    s.ball(LEAF, (0.4, 0.35, 0.12), (-0.85, 1.35, 0.22), sides=7, rows=4)
    s.ball(LEAF, (0.25, 0.3, 0.1), (0.95, 0.7, 0.24), sides=6, rows=4)


def stone_hare(s):
    """The head of a great hare of stone, sunk to its cheeks, one ear broken off."""
    s.ball(STONE, (0.6, 0.5, 0.6), (0, 0.4, 0), (0, 45, 0), 10, 6)
    s.ball(STONE, (0.36, 0.24, 0.3), (0.3, 0.26, 0.3), (0, 45, 0), 8, 5)
    s.ball(DARK, (0.1, 0.07, 0.05), (0.51, 0.36, 0.51), (0, 45, 0), 6, 4)
    s.ball(DARK, (0.1, 0.15, 0.06), (0.1, 0.56, 0.5), (0, 20, 0), 7, 5)
    s.ball(DARK, (0.1, 0.15, 0.06), (0.5, 0.56, 0.1), (0, 70, 0), 7, 5)
    s.ball(STONE, (0.2, 0.62, 0.11), (-0.2, 1.3, 0.12), (-10, 45, 10), 8, 7)
    s.box(STONE, (0.36, 0.32, 0.2), (0.16, 0.76, -0.24), (-8, 45, -8), 0.95)
    s.ball(STONE, (0.19, 0.12, 0.4), (0.82, 0.1, -0.5), (0, 20, 0), 8, 5)
    s.ball(MOSS, (0.36, 0.1, 0.3), (-0.05, 0.86, -0.02), sides=7, rows=4)


def rubble(s):
    chance = random.Random(3)
    for i in range(13):
        away, out = i * 2.4, 0.13 * math.sqrt(i) * 1.4
        big = 0.42 - i * 0.016
        at = (math.cos(away) * out, max(0, 0.42 - out) * 0.9, math.sin(away) * out)
        s.box(STONE, (big, big * 0.75, big * 0.85), at, (chance.uniform(-18, 18), i * 47, chance.uniform(-18, 18)), 0.9)
    s.ball(LEAF, (0.22, 0.14, 0.2), (-0.35, 0.25, 0.4), sides=6, rows=4)


def mosaic(s):
    """What is left of the hall's floor: a round picture of small stones, lying flat."""
    for i, (radius, colour) in enumerate(((1.75, STONE), (1.5, TEAL), (1.3, CREAM), (0.95, CLAY), (0.72, CREAM))):
        s.cone(colour, radius, radius, 0.02 + 0.02 * i, (0, 0, 0), sides=14)
    for i in range(8):
        s.box(NAVY, (0.16, 0.13, 0.5), (math.cos(i * math.pi / 4) * 0.36, 0, math.sin(i * math.pi / 4) * 0.36),
              (0, 90 - i * 45, 0), 0.6)


def pedestal(s):
    """A plinth with only the feet of its statue left."""
    s.box(STONE, (0.95, 0.18, 0.95), (0, 0, 0))
    s.box(STONE, (0.75, 0.6, 0.75), (0, 0.18, 0), (0, 3, 0))
    s.box(STONE, (0.9, 0.13, 0.9), (0, 0.78, 0))
    for x in (-0.16, 0.17):
        s.ball(STONE, (0.11, 0.1, 0.24), (x, 0.97, 0.08), (0, x * 60, 0), 7, 4)
        s.cone(STONE, 0.09, 0.07, 0.2 + x * 0.5, (x, 0.98, -0.05), sides=6)
    s.ball(LEAF, (0.12, 0.35, 0.3), (0.42, 0.45, 0.1), sides=6, rows=4)


# The Greenhouse

def glass_wall(s):
    """Two metres of glasshouse along x: panes between ribs of pale iron, under a pointed gable."""
    for x in (-0.95, -0.32, 0.32, 0.95):
        tall = 1.45 if abs(x) > 0.5 else 1.85
        s.box(MINT, (0.09, tall, 0.1), (x, 0, 0))
    for x in (-0.635, 0, 0.635):
        for y in (0.1, 0.68):
            s.box(GLASS, (0.54, 0.52, 0.03), (x, y, 0))
    s.box(GLASS, (0.54, 0.45, 0.03), (0, 1.25, 0))
    for y in (0.02, 0.6, 1.18):
        s.box(MINT, (1.95, 0.08, 0.09), (0, y, 0))
    for side in (-1, 1):
        s.beam(MINT, (side * 0.98, 1.4, 0), (0, 2.05, 0), 0.09)
        s.box(GLASS, (0.5, 0.2, 0.03), (side * 0.6, 1.26, 0))
    s.ball(MINT, 0.09, (0, 2.12, 0), sides=6, rows=4)
    s.ball(LEAF, (0.26, 0.3, 0.12), (0.75, 0.25, 0.08), sides=6, rows=4)
    s.ball(LEAF, (0.16, 0.24, 0.1), (-0.85, 1.3, 0.08), sides=6, rows=4)


def _pot(s, at, size, colour=CLAY):
    x, y, z = at
    s.cone(colour, 0.13 * size, 0.18 * size, 0.26 * size, at, sides=8)
    s.cone(colour, 0.21 * size, 0.21 * size, 0.07 * size, (x, y + 0.24 * size, z), sides=8)


def potting_table(s):
    s.box(WOOD, (1.9, 0.09, 0.75), (0, 0.66, 0))
    s.box(WOOD, (1.7, 0.06, 0.6), (0, 0.2, 0))
    for x in (-0.85, 0.85):
        for z in (-0.3, 0.3):
            s.box(WOOD, (0.09, 0.66, 0.09), (x, 0, z))
    s.box(WOOD, (1.9, 0.3, 0.06), (0, 0.75, -0.36))
    for i, x in enumerate((-0.7, -0.35, 0.0)):
        _pot(s, (x, 0.75, -0.1 + 0.05 * i), 0.85)
        _tuft(s, (LEAF, TEAL, LIME)[i], (x, 1.0, -0.1 + 0.05 * i), 0.32, 5, 40, 0.05, i)
    s.ball(SOIL, (0.32, 0.14, 0.24), (0.5, 0.75, 0.05), sides=8, rows=4)
    for x in (-0.5, 0.15, 0.6):
        _pot(s, (x, 0.26, 0.05), 0.9)


def plant_bench(s):
    """A stepped bench of seedlings, along z."""
    for step, (x, y) in enumerate(((0.28, 0.32), (-0.05, 0.62), (-0.36, 0.92))):
        s.box(MINT, (0.36, 0.06, 2.0), (x, y, 0))
        for i in range(5):
            z = -0.8 + i * 0.4
            _pot(s, (x, y + 0.06, z), 0.62)
            if (i + step) % 3:
                _tuft(s, (LEAF, TEAL, LIME)[(i + step) % 3], (x, y + 0.24, z), 0.26, 4, 42, 0.045, i + step * 5)
            else:
                s.ball((ROSE, GOLD)[step % 2], 0.12, (x, y + 0.36, z), sides=6, rows=4)
    for z in (-0.92, 0.92):
        for x, y in ((0.4, 0.32), (0.05, 0.62), (-0.48, 0.92)):
            s.box(MINT, (0.07, y, 0.07), (x, 0, z))


def lemon_tree(s):
    s.box(WOOD, (0.62, 0.5, 0.62), (0, 0.06, 0), top=1.12)
    for x in (-0.3, 0.3):
        for z in (-0.3, 0.3):
            s.box(MINT, (0.09, 0.66, 0.09), (x, 0, z))
    s.cone(WOOD, 0.06, 0.05, 0.75, (0, 0.55, 0), sides=6)
    s.ball(LEAF, (0.52, 0.46, 0.52), (0, 1.55, 0), sides=9, rows=6)
    for x, y, z in ((0.3, 1.45, 0.38), (0.48, 1.65, 0.1), (0.0, 1.35, 0.46), (0.2, 1.8, 0.3), (0.45, 1.3, 0.2)):
        s.ball(GOLD, (0.08, 0.1, 0.08), (x, y, z), sides=6, rows=4)


def palm(s):
    _pot(s, (0, 0, 0), 1.7)
    s.cone(WOOD, 0.1, 0.07, 0.75, (0, 0.45, 0), sides=7)
    for i in range(9):
        turn = i * 40
        s.box(TEAL if i % 2 else LEAF, (0.24, 0.5, 0.035), (0, 1.15, 0), (38 + i % 3 * 8, turn, 0), 1.1)
        away = math.radians(turn)
        tilt = math.radians(38 + i % 3 * 8)
        s.box(TEAL if i % 2 else LEAF, (0.26, 0.45, 0.035),
              (math.sin(away) * math.sin(tilt) * 0.46, 1.15 + math.cos(tilt) * 0.46,
               math.cos(away) * math.sin(tilt) * 0.46), (100, turn, 0), 0.25)


def monstera(s):
    _pot(s, (0, 0, 0), 1.6, NAVY)
    for i in range(8):
        turn, tilt = i * 45 + 10, 25 + (i % 3) * 18
        reach = 0.55 + 0.1 * (i % 2)
        away, up = math.radians(turn), math.radians(tilt)
        out = math.sin(up) * reach
        tip = (math.sin(away) * out, 0.42 + math.cos(up) * reach, math.cos(away) * out)
        s.beam(LEAF, (0, 0.42, 0), tip, 0.035)
        s.ball(TEAL if i % 3 else LIME, (0.22, 0.035, 0.27), tip, (35, turn, 0), 7, 3)


def paradise(s):
    """Bird of paradise in a pot."""
    _pot(s, (0, 0, 0), 1.35)
    _tuft(s, TEAL, (0, 0.36, 0), 0.85, 7, 30, 0.1, 4)
    for x, z, tall in ((0.12, 0.14, 1.2), (-0.16, 0.1, 1.05), (0.2, -0.1, 1.3)):
        s.beam(LEAF, (x * 0.4, 0.36, z * 0.4), (x, tall, z), 0.04)
        for i in range(3):
            s.cone((CLAY, GOLD, NAVY)[i], 0.05, 0.005, 0.24, (x, tall, z), (55 - i * 25, 45, 0), 4)


def stove(s):
    for x in (-0.22, 0.22):
        for z in (-0.18, 0.18):
            s.box(IRON, (0.08, 0.16, 0.08), (x, 0, z))
    s.box(IRON, (0.62, 0.62, 0.52), (0, 0.14, 0))
    s.box(IRON, (0.74, 0.07, 0.64), (0, 0.76, 0))
    s.box(GOLD, (0.32, 0.26, 0.05), (0, 0.32, 0.26))
    s.cone(IRON, 0.1, 0.1, 1.15, (-0.1, 0.82, -0.12), sides=8)
    s.cone(IRON, 0.19, 0.05, 0.13, (-0.1, 1.95, -0.12), sides=8)
    s.cone(CLAY, 0.13, 0.17, 0.2, (0.16, 0.83, 0.08), sides=8)


def bell_jars(s):
    for x, z, size in ((-0.33, 0.05, 1.0), (0.2, -0.16, 1.15), (0.3, 0.32, 0.8)):
        s.cone(SOIL, 0.24 * size, 0.24 * size, 0.04, (x, 0, z), sides=9)
        s.cone(GLASS, 0.21 * size, 0.2 * size, 0.24 * size, (x, 0.03, z), sides=9)
        s.cone(GLASS, 0.2 * size, 0.07 * size, 0.13 * size, (x, 0.03 + 0.24 * size, z), sides=9)
        s.ball(GLASS, 0.05 * size, (x, 0.05 + 0.4 * size, z), sides=6, rows=4)


def pot_stack(s):
    for x, z, high in ((-0.24, 0, 4), (0.17, -0.1, 3), (0.1, 0.27, 1)):
        for i in range(high):
            _pot(s, (x + 0.012 * i, i * 0.13, z), 1.05)
    s.cone(CLAY, 0.17, 0.12, 0.24, (0.42, 0.13, 0.36), (80, 30, 0), 8)


def lily_basin(s):
    """A low round basin with water plants."""
    s.cone(STONE, 0.95, 1.0, 0.36, (0, 0, 0), sides=12)
    s.cone(STONE, 1.08, 1.08, 0.1, (0, 0.36, 0), sides=12)
    s.cone(WATER, 0.86, 0.86, 0.02, (0, 0.455, 0), sides=12)
    for x, z, size in ((-0.35, 0.2, 0.3), (0.3, 0.35, 0.24), (0.25, -0.35, 0.32), (-0.35, -0.4, 0.2)):
        s.cone(LEAF, size, size, 0.02, (x, 0.48, z), sides=8)
    for x, z in ((-0.3, 0.18), (0.3, -0.32)):
        s.cone(ROSE, 0.05, 0.15, 0.13, (x, 0.5, z), sides=7)
    _tuft(s, TEAL, (-0.6, 0.45, -0.35), 0.7, 5, 18, 0.05, 2)


def watering_can(s):
    s.cone(TEAL, 0.24, 0.2, 0.36, (0, 0, 0), sides=9)
    s.beam(TEAL, (0.16, 0.12, 0.0), (0.55, 0.48, 0.0), 0.07)
    s.cone(TEAL, 0.05, 0.12, 0.08, (0.55, 0.46, 0), (0, 0, -50), 8)
    s.beam(TEAL, (-0.2, 0.1, 0), (-0.36, 0.34, 0), 0.05)
    s.beam(TEAL, (-0.36, 0.33, 0), (-0.12, 0.5, 0), 0.05)
    s.beam(TEAL, (-0.12, 0.49, 0), (0.15, 0.4, 0), 0.05)


def tiles(s, wide, deep):
    """Worn paving in two colours, lying flat."""
    for i in range(wide * 2):
        for j in range(deep * 2):
            edge = i in (0, wide * 2 - 1) or j in (0, deep * 2 - 1)
            if edge and (i * 7 + j * 5) % 4 == 0:
                continue
            at = (-wide / 2 + 0.25 + i / 2, 0, -deep / 2 + 0.25 + j / 2)
            s.box(CREAM if (i + j) % 2 else GLASS, (0.48, 0.02, 0.48), at)


# The Mill pond

def mill(s):
    """The mill, its gable to the east. Its wheel is a piece of its own."""
    s.box(STONE, (2.6, 1.3, 3.2), (0, 0, 0))
    s.box(CREAM, (2.55, 1.0, 3.15), (0, 1.3, 0))
    for z in (-1.52, -0.5, 0.5, 1.52):
        s.box(WOOD, (0.07, 1.0, 0.13), (1.29, 1.3, z))
    for x in (-1.2, 0, 1.2):
        s.box(WOOD, (0.13, 1.0, 0.07), (x, 1.3, 1.59))
    for y in (1.26, 2.24):
        s.box(WOOD, (2.66, 0.13, 3.26), (0, y, 0))
    s.wall_gable(CREAM, (3.1, 1.5, 2.5), (0, 2.35, 0), (0, 90, 0))
    s.gable(CLAY, (3.75, 1.62, 3.05), (0, 2.25, 0), (0, 90, 0), 0.12)
    s.box(GLASS, (0.06, 0.5, 0.5), (1.32, 1.55, -1.0))
    s.box(GLASS, (0.06, 0.5, 0.5), (1.32, 1.55, 1.0))
    s.box(DARK, (0.7, 1.1, 0.06), (0.45, 0.0, 1.62))
    s.box(GLASS, (0.5, 0.5, 0.06), (-0.6, 1.55, 1.61))
    s.box(GLASS, (0.45, 0.55, 0.06), (0, 2.6, 1.58))
    s.box(STONE, (0.5, 1.3, 0.5), (-0.55, 3.1, -0.7))


def mill_wheel(s):
    """The wheel, seen from the east, in its stone trough. Its axle goes west."""
    for x in (-0.3, 0.3):
        for i in range(12):
            a, b = i * math.tau / 12, (i + 1) * math.tau / 12
            s.beam(WOOD, (x, 1.25 + math.cos(a) * 1.2, math.sin(a) * 1.2),
                   (x, 1.25 + math.cos(b) * 1.2, math.sin(b) * 1.2), 0.13)
        for i in range(6):
            a = i * math.tau / 6
            s.beam(WOOD, (x, 1.25, 0), (x, 1.25 + math.cos(a) * 1.15, math.sin(a) * 1.15), 0.09)
    for i in range(12):
        a = (i + 0.5) * math.tau / 12
        s.box(WOOD, (0.6, 0.34, 0.06), (0, 1.25 + math.cos(a) * 1.0, math.sin(a) * 1.0), (math.degrees(a), 0, 0))
    s.box(IRON, (2.7, 0.2, 0.2), (-0.85, 1.15, 0))
    s.box(STONE, (0.25, 0.42, 2.9), (0.62, 0, 0))
    s.box(STONE, (1.3, 0.42, 0.25), (0.05, 0, 1.45))
    s.box(STONE, (1.3, 0.42, 0.25), (0.05, 0, -1.45))
    s.box(WATER, (1.1, 0.26, 2.7), (0, 0, 0))


def boat(s):
    """A rowing boat, its bow to the south."""
    ring = [(0.0, 1.05), (0.34, 0.5), (0.4, -0.1), (0.33, -0.8), (-0.33, -0.8), (-0.4, -0.1), (-0.34, 0.5)]
    for i, (x, z) in enumerate(ring):
        x2, z2 = ring[(i + 1) % len(ring)]
        long, turn = math.hypot(x2 - x, z2 - z), math.degrees(math.atan2(-(z2 - z), x2 - x))
        s.box(NAVY if i % 7 else WOOD, (long + 0.05, 0.26, 0.07), ((x + x2) / 2, 0, (z + z2) / 2), (0, turn, 0))
        s.box(WOOD, (long + 0.07, 0.06, 0.11), ((x + x2) / 2, 0.25, (z + z2) / 2), (0, turn, 0))
    s.box(WOOD, (0.68, 0.05, 1.3), (0, 0.04, -0.15))
    s.box(WOOD, (0.72, 0.05, 0.2), (0, 0.18, 0.25))
    s.box(WOOD, (0.7, 0.05, 0.2), (0, 0.18, -0.45))
    s.beam(ROPE, (-0.5, 0.36, -0.7), (0.42, 0.33, 0.6), 0.05)
    s.box(ROPE, (0.14, 0.03, 0.36), (0.46, 0.33, 0.7), (0, 35, 0))


def paper_boat(s):
    """A boat folded from a letter."""
    for side in (-1, 1):
        s._add([Vector(c) for c in ((-0.5, 0.26, 0), (-0.28, 0, 0), (0.28, 0, 0), (0.5, 0.26, 0), (0, 0.16, side * 0.2),
                                    (0, 0.0, side * 0.09))], [(0, 1, 5, 4), (4, 5, 2, 3), (0, 4, 3)], CREAM,
               (0, 0, 0), (0, 0, 0))
    s._add([Vector(c) for c in ((-0.24, 0.1, 0), (0.24, 0.1, 0), (0, 0.5, 0), (0, 0.1, 0.1), (0, 0.1, -0.1))],
           [(0, 3, 2), (3, 1, 2), (0, 4, 2), (4, 1, 2)], CREAM, (0, 0, 0), (0, 0, 0))
    s.box(RED, (0.1, 0.1, 0.02), (0.02, 0.2, 0.09))


def reeds(s):
    _tuft(s, LEAF, (0, 0, 0), 0.95, 7, 16, 0.05, 1)
    _tuft(s, TEAL, (0.16, 0, 0.1), 0.75, 6, 20, 0.05, 2)
    _tuft(s, LIME, (-0.16, 0, 0.08), 0.6, 5, 22, 0.045, 3)
    for x, z, tall in ((0.05, 0.05, 1.1), (-0.17, 0.02, 0.92), (0.24, -0.02, 0.98)):
        s.beam(LEAF, (x * 0.5, 0, z), (x, tall, z), 0.03)
        s.cone(DARK, 0.055, 0.055, 0.24, (x, tall - 0.1, z), sides=6)


def lily_pads(s):
    """Lily pads on the water, lying flat."""
    for x, z, size in ((-0.55, 0.1, 0.4), (0.12, -0.32, 0.34), (0.5, 0.25, 0.42), (-0.1, 0.5, 0.26),
                       (-0.4, -0.5, 0.24)):
        s.cone(LEAF, size, size, 0.02, (x, 0, z), sides=10)
    for x, z in ((-0.5, 0.15), (0.45, 0.2)):
        s.cone(CREAM, 0.14, 0.14, 0.03, (x, 0, z), sides=7)


def willow(s):
    s.cone(WOOD, 0.24, 0.15, 1.5, (0, 0, 0), (4, 20, 0), 8)
    s.ball(LEAF, (1.0, 0.6, 1.0), (0, 2.25, 0), sides=10, rows=6)
    for i in range(13):
        a = i * math.tau / 13
        out, low = 0.92 + 0.08 * (i % 2), 0.75 + 0.3 * (i % 3)
        s.box(LIME if i % 3 == 0 else LEAF, (0.42, 2.25 - low, 0.12), (math.cos(a) * out, low, math.sin(a) * out),
              (0, 90 - math.degrees(a), 0), 1.25)


def flour_sacks(s):
    for x, y, z, turn, lie in ((-0.35, 0, 0, 10, 0), (0.22, 0, 0.05, -14, 0), (-0.05, 0.42, 0, 60, 80)):
        s.ball(CREAM, (0.27, 0.36, 0.23), (x, y + (0.32 if not lie else 0.28), z), (lie, turn, 0), 8, 6)
        if not lie:
            s.cone(ROPE, 0.06, 0.13, 0.13, (x, 0.64, z), sides=6)
    s.ball(CREAM, (0.36, 0.04, 0.25), (0.45, 0.02, 0.35), sides=8, rows=3)


def millstones(s):
    s.cone(STONE, 0.55, 0.55, 0.2, (0, 0, 0.15), sides=12)
    s.cone(DARK, 0.1, 0.1, 0.02, (0, 0.2, 0.15), sides=8)
    s.cone(STONE, 0.52, 0.52, 0.18, (-0.12, 0.62, -0.42), (72, 8, 0), 12)
    s.cone(DARK, 0.1, 0.1, 0.02, (-0.1, 0.68, -0.23), (72, 8, 0), 8)


def nets(s):
    """Fishing nets hung out to dry, along x."""
    for x in (-0.85, 0.0, 0.85):
        s.box(WOOD, (0.08, 1.25, 0.08), (x, 0, 0), (0, 0, 3 * x))
    s.beam(WOOD, (-1.0, 1.15, 0), (1.0, 1.12, 0), 0.06)
    s.box(NETS[0], (0.8, 0.72, 0.04), (-0.44, 0.4, 0.05), (4, 0, 2), 1.05)
    s.box(NETS[1], (0.72, 0.6, 0.04), (0.42, 0.52, 0.05), (4, 0, -3), 1.1)
    for x in (-0.75, -0.45, -0.15, 0.2, 0.5, 0.75):
        s.ball(RED, 0.055, (x, 0.42 if x < 0 else 0.55, 0.1), sides=6, rows=4)


def logs(s):
    for x, y in ((-0.34, 0.16), (0, 0.16), (0.34, 0.16), (-0.17, 0.45), (0.17, 0.45), (0, 0.74)):
        s.cone(WOOD, 0.165, 0.165, 1.2, (x, y, -0.6 + 0.05 * math.sin(x * 9 + y * 5)), (90, 0, 0), 8)
        s.cone(ROPE, 0.12, 0.12, 0.02, (x, y, 0.6 + 0.05 * math.sin(x * 9 + y * 5)), (90, 0, 0), 8)


def mooring(s):
    s.cone(WOOD, 0.1, 0.09, 0.75, (0, 0, 0), sides=7)
    for y in (0.4, 0.46, 0.52):
        s.cone(ROPE, 0.13, 0.13, 0.05, (0, y, 0), (4, 0, 3), 8)
    s.cone(WOOD, 0.08, 0.075, 0.5, (0.26, 0, 0.12), (0, 0, -5), 7)


# The Long garden

def topiary_cone(s):
    s.box(STONE, (0.6, 0.45, 0.6), (0, 0, 0), top=1.1)
    s.box(STONE, (0.74, 0.08, 0.74), (0, 0.45, 0))
    for y, low, high in ((0.52, 0.36, 0.27), (0.88, 0.3, 0.2), (1.24, 0.23, 0.11), (1.58, 0.14, 0.03)):
        s.cone(LEAF, low, high, 0.38, (0, y, 0), sides=9)


def topiary_balls(s):
    s.box(STONE, (0.6, 0.45, 0.6), (0, 0, 0), top=1.1)
    s.box(STONE, (0.74, 0.08, 0.74), (0, 0.45, 0))
    s.cone(WOOD, 0.05, 0.05, 1.2, (0, 0.5, 0), sides=6)
    for y, size in ((0.86, 0.4), (1.46, 0.29), (1.88, 0.18)):
        s.ball(LEAF, size, (0, y, 0), sides=9, rows=6)


def topiary_hare(s):
    """A box tree clipped into a sitting hare."""
    s.cone(LEAF, 0.62, 0.56, 0.3, (0, 0, 0), sides=10)
    s.ball(LEAF, (0.5, 0.52, 0.56), (0, 0.72, -0.06), sides=9, rows=6)
    s.ball(LEAF, (0.3, 0.42, 0.26), (0.2, 0.8, 0.3), sides=8, rows=5)
    s.ball(LEAF, (0.3, 0.29, 0.32), (0.13, 1.4, 0.16), (0, 40, 0), 9, 6)
    for x, z, turn in ((-0.02, 0.04, 7), (0.2, -0.06, -9)):
        s.ball(LEAF, (0.1, 0.42, 0.08), (x, 1.92, z), (-8, 40, turn), 7, 6)
    s.ball(LIME, 0.17, (-0.35, 0.5, -0.35), sides=7, rows=5)


def urn(s):
    s.box(STONE, (0.62, 0.14, 0.62), (0, 0, 0))
    s.box(STONE, (0.48, 0.6, 0.48), (0, 0.14, 0))
    s.box(STONE, (0.6, 0.1, 0.6), (0, 0.74, 0))
    s.cone(STONE, 0.12, 0.1, 0.12, (0, 0.84, 0), sides=8)
    s.cone(STONE, 0.12, 0.33, 0.3, (0, 0.96, 0), sides=9)
    s.cone(STONE, 0.38, 0.38, 0.07, (0, 1.26, 0), sides=9)
    for i in range(6):
        s.ball((ROSE, LEAF, CREAM)[i % 3], 0.16, (math.cos(i * 1.05) * 0.19, 1.42 + 0.06 * (i % 2),
                                                 math.sin(i * 1.05) * 0.19), sides=6, rows=4)


def pergola(s):
    """Three metres of a covered walk along z, open to the east, with wisteria."""
    for z in (-1.4, 0, 1.4):
        for x in (-0.45, 0.45):
            s.box(STONE, (0.3, 0.14, 0.3), (x, 0, z))
            s.cone(STONE, 0.12, 0.1, 1.5, (x, 0.14, z), sides=8)
            s.box(STONE, (0.28, 0.1, 0.28), (x, 1.64, z))
        s.box(WOOD, (1.35, 0.12, 0.1), (0, 1.85, z))
    for x in (-0.45, 0.45):
        s.box(WOOD, (0.12, 0.12, 3.3), (x, 1.74, 0))
    for z in (-0.95, -0.47, 0.47, 0.95):
        s.box(WOOD, (1.3, 0.09, 0.08), (0, 1.86, z))
    for i in range(11):
        z = -1.5 + i * 0.3
        s.ball(LEAF if i % 3 else LIME, (0.35, 0.13, 0.26), (0.3 * (-1) ** i, 2.0, z), sides=7, rows=4)
        if i % 2:
            s.cone(PLUM, 0.03, 0.11, 0.42 + 0.1 * (i % 3), (0.52, 1.36, z), sides=6)


def gazebo(s):
    """A round summer house with a dome."""
    s.cone(STONE, 1.45, 1.4, 0.16, (0, 0, 0), sides=12)
    s.cone(STONE, 1.25, 1.22, 0.12, (0, 0.16, 0), sides=12)
    for i in range(6):
        a = i * math.tau / 6 + 0.26
        x, z = math.cos(a) * 1.02, math.sin(a) * 1.02
        s.box(STONE, (0.28, 0.12, 0.28), (x, 0.28, z), (0, 45, 0))
        s.cone(STONE, 0.11, 0.09, 1.35, (x, 0.4, z), sides=8)
        s.box(STONE, (0.27, 0.1, 0.27), (x, 1.75, z), (0, 45, 0))
    s.cone(STONE, 1.25, 1.28, 0.2, (0, 1.85, 0), sides=12)
    for y, low, high, tall in ((2.05, 1.22, 1.08, 0.3), (2.35, 1.08, 0.76, 0.3), (2.65, 0.76, 0.22, 0.27)):
        s.cone(NAVY, low, high, tall, (0, y, 0), sides=12)
    s.cone(GOLD, 0.1, 0.06, 0.18, (0, 2.9, 0), sides=7)
    s.ball(GOLD, 0.12, (0, 3.14, 0), sides=7, rows=5)


def sundial(s):
    s.cone(STONE, 0.62, 0.58, 0.14, (0, 0, 0), sides=8)
    s.cone(STONE, 0.2, 0.15, 0.6, (0, 0.14, 0), sides=8)
    s.cone(STONE, 0.42, 0.42, 0.09, (0, 0.74, 0), (8, 0, 0), 12)
    s.box(GOLD, (0.05, 0.3, 0.42), (0, 0.8, 0.02), (0, 25, 0), 0.4)
    s.ball(LEAF, (0.18, 0.2, 0.14), (0.3, 0.2, 0.32), sides=6, rows=4)


def stone_bench(s):
    """A curved-legged bench along z, facing east."""
    for z in (-0.6, 0.6):
        s.box(STONE, (0.42, 0.36, 0.2), (0, 0, z), top=0.85)
    s.box(STONE, (0.55, 0.12, 1.65), (0, 0.36, 0))
    s.box(STONE, (0.12, 0.42, 1.6), (-0.24, 0.48, 0), (0, 0, 6))
    s.box(NAVY, (0.36, 0.09, 0.4), (0.03, 0.48, -0.45), (0, 8, 0))


def rose_bed(s):
    """A bed of roses along z, edged with low box."""
    s.box(SOIL, (0.9, 0.1, 2.5), (0, 0, 0))
    for x in (-0.46, 0.46):
        s.box(LEAF, (0.2, 0.26, 2.7), (x, 0, 0))
    for z in (-1.3, 1.3):
        s.box(LEAF, (1.1, 0.26, 0.2), (0, 0, z))
    chance = random.Random(6)
    for i in range(8):
        x, z = -0.15 + 0.3 * (i % 2), -1.0 + i * 0.285
        s.ball(TEAL, (0.22, 0.2, 0.22), (x, 0.3, z), sides=7, rows=4)
        for _ in range(3):
            s.ball(ROSE if i % 3 else CREAM, 0.085, (x + chance.uniform(-.14, .17), 0.42 + chance.uniform(0, .1),
                                                     z + chance.uniform(-.12, .14)), sides=6, rows=4)


def parterre(s):
    """A patterned bed seen from above, lying flat."""
    s.box(CREAM, (2.9, 0.02, 4.9), (0, 0, 0))
    for x in (-1.3, 1.3):
        s.box(LEAF, (0.22, 0.03, 4.8), (x, 0, 0))
    for z in (-2.3, 2.3):
        s.box(LEAF, (2.8, 0.03, 0.22), (0, 0, z))
    for z in (-1.15, 1.15):
        for side in (-1, 1):
            for end in (-1, 1):
                s.box(LEAF, (1.35, 0.03, 0.18), (side * 0.5, 0, z + end * 0.45), (0, side * end * 42, 0))
        s.cone(ROSE, 0.36, 0.36, 0.04, (0, 0, z), sides=8)
    s.cone(LEAF, 0.45, 0.45, 0.04, (0, 0, 0), sides=10)
    s.cone(GOLD, 0.27, 0.27, 0.05, (0, 0, 0), sides=8)


def cypress(s):
    s.cone(WOOD, 0.12, 0.1, 0.4, (0, 0, 0), sides=6)
    for y, low, high, tall in ((0.3, 0.3, 0.46, 0.6), (0.85, 0.46, 0.42, 0.75), (1.55, 0.42, 0.28, 0.8),
                               (2.3, 0.28, 0.04, 0.75)):
        s.cone(TEAL, low, high, tall, (0, y, 0), (0, y * 40, 0), 9)


def balustrade(s):
    """One metre of balustrade along x."""
    s.box(STONE, (1.0, 0.1, 0.24), (0, 0, 0))
    for x in (-0.36, -0.12, 0.12, 0.36):
        s.cone(STONE, 0.05, 0.085, 0.16, (x, 0.1, 0), sides=7)
        s.cone(STONE, 0.085, 0.05, 0.2, (x, 0.26, 0), sides=7)
    s.box(STONE, (1.02, 0.11, 0.27), (0, 0.46, 0))


SHAPES = {
    "shed": shed, "scarecrow": scarecrow, "beehives": beehives, "beans": beans, "cabbages": cabbages,
    "leeks": leeks, "cold_frame": cold_frame, "field_long": lambda s: field(s, 3, 5),
    "field_short": lambda s: field(s, 3, 3), "wheelbarrow": wheelbarrow, "barrel": barrel, "crates": crates,
    "basket": basket, "compost": compost, "sunflowers": sunflowers, "wattle": wattle,
    "tiles_long": lambda s: tiles(s, 3, 5), "tiles_short": lambda s: tiles(s, 3, 3),
    "great_pier": great_pier, "fallen_ring": fallen_ring, "column_lying": column_lying, "column_stump":
    column_stump, "ruined_wall": ruined_wall, "stone_hare": stone_hare, "rubble": rubble, "mosaic": mosaic,
    "pedestal": pedestal, "glass_wall": glass_wall, "potting_table": potting_table, "plant_bench": plant_bench,
    "lemon_tree": lemon_tree, "palm": palm, "monstera": monstera, "paradise": paradise, "stove": stove,
    "bell_jars": bell_jars, "pot_stack": pot_stack, "lily_basin": lily_basin, "watering_can": watering_can,
    "mill": mill, "mill_wheel": mill_wheel, "boat": boat, "paper_boat": paper_boat, "reeds": reeds, "lily_pads":
    lily_pads, "willow": willow, "flour_sacks": flour_sacks, "millstones": millstones, "nets": nets, "logs": logs,
    "mooring": mooring, "topiary_cone": topiary_cone, "topiary_balls": topiary_balls, "topiary_hare":
    topiary_hare, "urn": urn, "pergola": pergola, "gazebo": gazebo, "sundial": sundial, "stone_bench":
    stone_bench, "rose_bed": rose_bed, "parterre": parterre, "cypress": cypress, "balustrade": balustrade,
}


def triangles(name):
    shape = Shape()
    SHAPES[name](shape)
    return shape.triangles
