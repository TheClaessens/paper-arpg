"""Turns pack models into painted scenery: bends them so they look handmade, and lays a painting on each.

  blender -b --factory-startup -P tools/paint_scenery.py -- views <folder> [piece ...]
      bends the models and takes a picture of each from the game's camera, <folder>/<piece>/view.png, to be
      painted over as <folder>/<piece>/painted.png: same place, same size, on plain white.
  blender -b --factory-startup -P tools/paint_scenery.py -- lay <folder> <out>
      writes <out>/<piece>.glb, the bent models, and <out>/paint.png, all paintings on one sheet.

The camera never turns, so a piece is painted for one direction: one that faces two ways is two pieces.
Each .glb has two materials. `solid` is the model with the painting on it. `fringe` is a card through its
middle, facing the camera, for what is painted past the model's outline: leaves, chips, a bent corner.
tools/fold_scenery.gd makes the pieces placed in a Level into its meshes. See docs/agents/godot-conventions.md.
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

ASSETS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets")
PACKS = {
    "forest": ("kenney/kenney_mini-forest/Models/GLB format/%s.glb", 1.0),
    "halloween": ("kaykit/halloween-bits/%s.gltf", 0.42),
    "park": ("tiny_treats/pretty-park/%s.gltf", 0.5),
}
VIEW = 1024  # pixels, square
MARGIN = 1.2  # room around the model in its view, for the fringe
SHEET = 2048
PIXELS_PER_METRE = 150  # what the largest phone shows
PALE = 0.90  # paler than this, and joined to the border, is the white around a painting


def turned(x, y, z):
    """A direction in Godot, in Blender's axes."""
    return Vector((x, -z, y))


PITCH = math.radians(35)
TO_CAMERA = turned(math.cos(PITCH) * math.sqrt(0.5), math.sin(PITCH), math.cos(PITCH) * math.sqrt(0.5))
RIGHT = turned(math.sqrt(0.5), 0, -math.sqrt(0.5))
UP = TO_CAMERA.cross(RIGHT)
TO_SUN = turned(-0.53, 0.766, 0.37)# Two paintings of one model, so they share its bends.
SAME_BENDS = {"hedge_bloom": "hedge_west"}
# Their fringe hangs in front, over the edge of the wall they stand on, instead of behind them.
IN_FRONT = ("hedge_north", "hedge_west", "hedge_bloom")


def lawn(wide, deep):
    """A lawn of the park's sliced floor, with its middle at 0."""
    def row(i, count):
        return 0 if i == 0 else 2 if i == count - 1 else 1
    return [("park", "floor_grass_sliced_" + ("ABC", "DEF", "GHI")[row(j, deep)][row(i, wide)], 0, 1,
             (i + 0.5 - wide / 2, 0, j + 0.5 - deep / 2)) for i in range(wide) for j in range(deep)]


# piece: (parts, bend). A part is (pack, model, yaw, scale, where: a height, or x, y and z). `bend` is how far
# it is from straight: 1 for wood and stone, more for leaves. FLAT lies on the ground: a card, not a model.
FLAT = 0
PIECES = {
    # the hedged garden
    "hedge_north": ([("park", "hedge_straight", 0, (1, 1.3, 1.35), 0)], 1.6),
    "hedge_west": ([("park", "hedge_straight", 90, (1, 1.3, 1.35), 0)], 1.6),
    "hedge_bloom": ([("park", "hedge_straight", 90, (1, 1.3, 1.35), 0)], 1.6),
    "lawn_long": (lawn(3, 7), FLAT),
    "lawn_short": (lawn(3, 5), FLAT),
    "fountain": ([("park", "fountain", 0, 0.8, 0)], 0.8),
    "bench": ([("park", "bench", 90, 0.9, 0)], 1.1),
    "lamp": ([("park", "street_lantern", 0, 0.9, 0)], 1),
    "tree_round": ([("park", "tree", 20, 0.9, 0)], 1.4),
    "tree_large": ([("park", "tree_large", 0, 1.1, 0)], 1.4),
    "bush_large": ([("park", "bush_large", 0, 1.1, 0)], 1.6),
    "bush": ([("park", "bush", 0, 1.1, 0)], 1.6),
    "flowers_a": ([("park", "flower_A", 0, 1.3, 0)], 1),
    "flowers_b": ([("park", "flower_B", 0, 1.3, 0)], 1),
    # the camp
    "rocks_deck": ([("forest", "rocks-high", 0, 1, 0), ("forest", "platform", 0, 1, 0.5)], 1.3),
    "rocks_high": ([("forest", "rocks-high", 0, 1, 0)], 1.4),
    "rocks_low": ([("forest", "rocks-low", 0, 1, 0)], 1.4),
    "rocks_low_west": ([("forest", "rocks-low", 90, 1, 0)], 1.4),
    "lookout": ([
        ("forest", "building-structure", 0, 1, 0), ("forest", "building-platform", 0, 1, 1.0),
        ("forest", "building-roof", 0, 1, 1.45), ("forest", "ladder", 0, 1, (0, 0, 0.65))], 1.3),
    "tent": ([("forest", "tent", -35, 1, 0)], 1.3),
    "flag": ([("forest", "flag", 0, 1, 0)], 1.2),
    "target": ([("forest", "target", 60, 1, 0)], 1.2),
    "fence": ([("forest", "fence", 90, 1, 0)], 1.4),
    "grass": ([("forest", "patch-grass", 0, 1, 0)], FLAT),
    "plant": ([("forest", "plant", 0, 1, 0)], 1.4),
    "stones": ([("forest", "stones", 30, 0.7, 0)], 1.2),
    "pine_tall": ([("forest", "tree-high", 0, 1.15, 0)], 1.4),
    "pine": ([("forest", "tree", 0, 1.15, 0)], 1.4),
    # the old graves
    "crypt": ([("halloween", "crypt", 0, 0.85, 0)], 1.2),
    "arch": ([("halloween", "arch", 0, (1.68, 1.15, 1.3), 0)], 1.2),
    "railing": ([("halloween", "fence", 0, 1, 0)], 1.2),
    "railing_broken": ([("halloween", "fence_broken", 0, 1, 0)], 1.2),
    "grave_a": ([("halloween", "grave_A", 0, 1, 0)], 1.3),
    "grave_b": ([("halloween", "grave_B", 0, 1, 0)], 1.3),
    "grave_broken": ([("halloween", "grave_A_destroyed", 0, 1, 0)], 1.2),
    "marker_a": ([("halloween", "gravemarker_A", 30, 1, 0)], 1.4),
    "marker_b": ([("halloween", "gravemarker_B", 10, 1, 0)], 1.4),
    "gravestone": ([("halloween", "gravestone", 30, 1, 0)], 1.4),
    "tree_dead": ([("halloween", "tree_dead_medium", -20, 1, 0)], 1.2),
    "post_lantern": ([("halloween", "post_lantern", 90, 0.9, 0)], 1.3),
    "shrine": ([("halloween", "shrine_candles", -90, 1, 0)], 1.2),
    "pumpkin_lantern": ([("halloween", "pumpkin_orange_jackolantern", 30, 1, 0)], 1),
    "pumpkin": ([("halloween", "pumpkin_orange", 0, 1, 0)], 1.2),
    "pumpkin_small": ([("halloween", "pumpkin_orange_small", 0, 1, 0)], 1.2),
    "pumpkin_yellow": ([("halloween", "pumpkin_yellow", 0, 1, 0)], 1.2),
    "path_a": ([("halloween", "path_A", 0, 1.2, 0)], FLAT),
    "path_b": ([("halloween", "path_B", 0, 1.2, 0)], FLAT),
    "path_c": ([("halloween", "path_C", 0, 1.2, 0)], FLAT),
    "autumn_red": ([("halloween", "tree_pine_orange_large", 0, 0.9, 0)], 1.4),
    "autumn_red_small": ([("halloween", "tree_pine_orange_medium", 0, 1, 0)], 1.4),
    "autumn_gold": ([("halloween", "tree_pine_yellow_large", 0, 0.9, 0)], 1.4),
    "autumn_gold_small": ([("halloween", "tree_pine_yellow_medium", 0, 1, 0)], 1.4),
}


def triangles_of(parts):
    """The parts' triangles, in metres, each once: of a model with an inside and an outside, the outside."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    found = {}
    for pack, model, yaw, scale, place in parts:
        path, size = PACKS[pack]
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(ASSETS, path % model))
        scale = scale if isinstance(scale, tuple) else (scale,) * 3
        place = place if isinstance(place, tuple) else (0, place, 0)
        moved = (Matrix.Translation(turned(*place)) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
                 @ Matrix.Diagonal((scale[0] * size, scale[2] * size, scale[1] * size, 1)))
        new = [thing for thing in bpy.data.objects if thing not in before]
        for thing in new:
            if thing.parent is None:
                thing.matrix_world = moved @ thing.matrix_world
        bpy.context.view_layer.update()
        for thing in new:
            if thing.type != "MESH":
                continue
            thing.data.calc_loop_triangles()
            for face in thing.data.loop_triangles:
                corners = [thing.matrix_world @ thing.data.vertices[i].co for i in face.vertices]
                middle = tuple(round(value, 3) for value in sum(corners, Vector()) / 3)
                colour = colour_of(thing.data, face)
                found.setdefault(middle, []).append((corners, colour))
    for thing in list(bpy.data.objects):
        bpy.data.objects.remove(thing)
    spots = [corner for copies in found.values() for corner in copies[0][0]]
    heart = sum(spots, Vector()) / len(spots)

    def outward(copy):
        (a, b, c), _ = copy
        return (b - a).cross(c - a).dot((a + b + c) / 3 - heart)
    return [max(copies, key=outward) for copies in found.values()]


_pictures = {}


def colour_of(mesh, face):
    material = mesh.materials[face.material_index]
    for node in material.node_tree.nodes:
        if node.type == "TEX_IMAGE" and node.image:
            image = node.image
            if image.filepath not in _pictures:
                wide, high = image.size
                _pictures[image.filepath] = np.array(image.pixels[:]).reshape(high, wide, -1)
            pixels = _pictures[image.filepath]
            at = sum((mesh.uv_layers[0].data[loop].uv for loop in face.loops), Vector((0, 0))) / 3
            high, wide = pixels.shape[:2]
            return tuple(pixels[int(at.y * high) % high, int(at.x * wide) % wide, :3])
    return tuple(material.node_tree.nodes["Principled BSDF"].inputs[0].default_value[:3])


def bent_model(name):
    """The piece as one mesh, crooked: loose parts sit a little askew, edges waver, the whole leans."""
    parts, bend = PIECES[name]
    chance = random.Random(SAME_BENDS.get(name, name))
    made = bmesh.new()
    paint = made.loops.layers.float_color.new("Pack")
    at = {}
    for corners, colour in triangles_of(parts):
        verts = []
        for corner in corners:
            key = tuple(round(value, 3) for value in corner)
            if key not in at:
                at[key] = made.verts.new(corner)
            verts.append(at[key])
        if len(set(verts)) == 3 and not made.faces.get(verts):
            for loop in made.faces.new(verts).loops:
                loop[paint] = (*colour, 1)
    size = max(max(v.co[i] for v in made.verts) - min(v.co[i] for v in made.verts) for i in range(3))
    if bend:
        _askew(made, chance, bend, size)
        for _ in range(2):
            long = [edge for edge in made.edges if edge.calc_length() > 0.34]
            if long:
                bmesh.ops.subdivide_edges(made, edges=long, cuts=1)
        bmesh.ops.triangulate(made, faces=made.faces[:])
        _waver(made, chance, bend, size)
    else:
        for vert in made.verts:
            vert.co.z *= 0.01
    mesh = bpy.data.meshes.new(name)
    made.normal_update()
    made.to_mesh(mesh)
    made.free()
    mesh.shade_flat()
    return mesh


def _askew(made, chance, bend, size):
    left = set(made.verts)
    for first in made.verts:
        if first not in left:
            continue
        left.remove(first)
        part = [first]
        for vert in part:
            for edge in vert.link_edges:
                other = edge.other_vert(vert)
                if other in left:
                    left.remove(other)
                    part.append(other)
        middle = sum((v.co for v in part), Vector()) / len(part)
        reach = max((v.co - middle).length for v in part)
        if reach > size * 0.42:
            continue
        axis = Vector((chance.uniform(-1, 1), chance.uniform(-1, 1), chance.uniform(-1, 1))).normalized()
        # A long part turns less, or its ends would leave what they hold.
        angle = math.radians(chance.uniform(1.5, 4.5) * bend * min(1.0, 0.3 / reach)) * chance.choice((-1, 1))
        turn = Matrix.Rotation(angle, 3, axis)
        for vert in part:
            vert.co = middle + turn @ (vert.co - middle)


def wobble(spot):
    """A smooth push for a place, the same on every run (Blender's own noise_vector() is not)."""
    return Vector([noise.noise(spot + Vector((7.1, 3.7, 5.3)) * i) for i in range(3)])


def _waver(made, chance, bend, size):
    away = Vector((chance.uniform(0, 90), chance.uniform(0, 90), chance.uniform(0, 90)))
    lean = Vector((chance.uniform(-1, 1), chance.uniform(-1, 1), 0)).normalized() * 0.045 * bend
    twist = math.radians(chance.choice((-1, 1)) * 2.0 * bend)
    for vert in made.verts:
        spot = vert.co.copy()
        height = max(spot.z, 0.0)
        held = min(1.0, height / 0.25)  # the foot stays on the ground
        slow = wobble(spot / 0.8 + away) * 0.05
        quick = wobble(spot / 0.22 + away) * 0.014
        push = (slow + quick) * bend * min(1.0, size / 1.2)
        spot = Matrix.Rotation(twist * height / max(size, 0.5), 3, "Z") @ spot
        vert.co = spot + Vector((push.x, push.y, push.z * held)) + lean * height


def frame_of(mesh):
    across = [v.co.dot(RIGHT) for v in mesh.vertices]
    along = [v.co.dot(UP) for v in mesh.vertices]
    size = max(max(across) - min(across), max(along) - min(along)) * MARGIN
    return (max(across) + min(across)) / 2, (max(along) + min(along)) / 2, size


def take_view(name, folder):
    mesh = bent_model(name)
    x, y, size = frame_of(mesh)
    scene = bpy.context.scene
    model = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(model)
    for face in mesh.polygons:
        normal = face.normal if face.normal.dot(TO_CAMERA) > 0 else -face.normal
        light = 0.5 + 0.5 * max(0.0, normal.dot(TO_SUN))
        for loop in face.loop_indices:
            corner = mesh.color_attributes["Pack"].data[loop]
            corner.color = [channel * light for channel in corner.color[:3]] + [1]
    material = bpy.data.materials.new("pack")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    nodes.clear()
    ink = nodes.new("ShaderNodeVertexColor")
    ink.layer_name = "Pack"
    bright = nodes.new("ShaderNodeGamma")
    bright.inputs[1].default_value = 2.2
    glow = nodes.new("ShaderNodeEmission")
    end = nodes.new("ShaderNodeOutputMaterial")
    link = material.node_tree.links.new
    link(ink.outputs[0], bright.inputs[0])
    link(bright.outputs[0], glow.inputs[0])
    link(glow.outputs[0], end.inputs[0])
    mesh.materials.append(material)
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = size
    camera.matrix_world = (Matrix.Translation(RIGHT * x + UP * y + TO_CAMERA * 20)
                           @ Matrix((RIGHT, UP, TO_CAMERA)).transposed().to_4x4())
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 16
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = VIEW
    scene.view_settings.view_transform = "Standard"
    os.makedirs(os.path.join(folder, name), exist_ok=True)
    scene.render.filepath = os.path.join(folder, name, "shape.png")
    bpy.ops.render.render(write_still=True)
    pixels = read(scene.render.filepath)
    pixels[..., :3] = pixels[..., :3] * pixels[..., 3:] + 1 - pixels[..., 3:]
    pixels[..., 3] = 1
    write(pixels, os.path.join(folder, name, "view.png"))
    print("VIEW", name, len(mesh.polygons), "triangles, %.2f m" % size)


def read(path):
    image = bpy.data.images.load(path)
    if tuple(image.size) != (VIEW, VIEW):
        image.scale(VIEW, VIEW)
    pixels = np.array(image.pixels[:], dtype=np.float32).reshape(VIEW, VIEW, 4)
    bpy.data.images.remove(image)
    return pixels


def write(pixels, path):
    high, wide = pixels.shape[:2]
    image = bpy.data.images.new("out", wide, high, alpha=True)
    image.alpha_mode = "CHANNEL_PACKED"
    image.pixels = pixels.astype(np.float32).ravel()
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)


def moved(mask, down, across):
    out = np.zeros_like(mask)
    high, wide = mask.shape[:2]
    out[max(down, 0):high + min(down, 0), max(across, 0):wide + min(across, 0)] = \
        mask[max(-down, 0):high + min(-down, 0), max(-across, 0):wide + min(-across, 0)]
    return out


SIDES = ((1, 0), (-1, 0), (0, 1), (0, -1))


def cut_out(name, folder):
    """The painting without its white, and with its paint run out on all sides, so no white shows at an edge.
    And where the painting or the model is, which is what the sheet must hold."""
    painted = read(os.path.join(folder, name, "painted.png"))
    model = read(os.path.join(folder, name, "shape.png"))[..., 3] > 0.5
    white = painted[..., :3].min(-1) > PALE
    around = np.zeros_like(white)
    around[[0, -1]] = white[[0, -1]]
    around[:, [0, -1]] = white[:, [0, -1]]
    while True:
        grown = around.copy()
        for side in SIDES:
            grown |= moved(around, *side) & white
        if (grown == around).all():
            break
        around = grown
    around |= white & ~model  # openings between posts
    for _ in range(2):
        for side in SIDES:
            around |= moved(around, *side)
    print("CUT %s: %.1f%% painted past the model, %.1f%% of the model unpainted" % (
        name, 100 * (~around & ~model).sum() / model.sum(), 100 * (around & model).sum() / model.sum()))
    colour = np.where(around[..., None], 0, painted[..., :3])
    known = ~around
    for _ in range(70):
        total = np.zeros_like(colour)
        count = np.zeros(known.shape, np.float32)
        for side in SIDES:
            total += moved(colour * known[..., None], *side)
            count += moved(known, *side)
        new = (count > 0) & ~known
        colour[new] = total[new] / count[new][:, None]
        known |= new
    return np.dstack([colour, (~around).astype(np.float32)]), model | ~around


def smaller(pixels, size):
    image = bpy.data.images.new("fit", VIEW, VIEW, alpha=True, float_buffer=True)
    image.alpha_mode = "CHANNEL_PACKED"
    image.pixels = pixels.astype(np.float32).ravel()
    image.scale(size, size)
    out = np.array(image.pixels[:], dtype=np.float32).reshape(size, size, 4)
    bpy.data.images.remove(image)
    return out


def lay(folder, out):
    names = list(PIECES)
    missing = [name for name in names if not os.path.exists(os.path.join(folder, name, "painted.png"))]
    if missing:  # a new sheet moves every painting, so a few pieces cannot be laid alone
        sys.exit("Not painted: %s" % ", ".join(missing))
    os.makedirs(out, exist_ok=True)
    sizes = {name: frame_of(bent_model(name))[2] for name in names}
    cuts, crops = {}, {}
    for name in names:
        cuts[name], used = cut_out(name, folder)
        crops[name] = _crop(used, sizes[name])
    places, height = shelves(crops)
    sheet = np.zeros((height, SHEET, 4), np.float32)
    for name in names:
        crop, (left, bottom) = crops[name], places[name]
        pixels = smaller(cuts[name], crop[4])[crop[1]:crop[3], crop[0]:crop[2]]
        sheet[bottom:bottom + pixels.shape[0], left:left + pixels.shape[1]] = pixels
    write(sheet, os.path.join(out, "paint.png"))
    for name in names:
        crop, (left, bottom) = crops[name], places[name]
        _write_model(name, out, lambda u, v: (
            (left + u * crop[4] - crop[0]) / SHEET, (bottom + v * crop[4] - crop[1]) / height), crop)
    print("SHEET %d x %d, %d pieces" % (SHEET, height, len(names)))


def _crop(used, metres):
    """Left, bottom, right and top of what is used, in the view made `size` pixels wide, and that size."""
    size = min(VIEW, round(metres * PIXELS_PER_METRE))
    rows = np.flatnonzero(used.any(1)) * size / VIEW
    columns = np.flatnonzero(used.any(0)) * size / VIEW
    return (max(0, int(columns[0]) - 4), max(0, int(rows[0]) - 4),
            min(size, int(columns[-1]) + 5), min(size, int(rows[-1]) + 5), size)


def shelves(crops):
    places, left, bottom, tall = {}, 0, 0, 0
    for name in sorted(crops, key=lambda n: crops[n][1] - crops[n][3]):
        wide, high = crops[name][2] - crops[name][0], crops[name][3] - crops[name][1]
        if left + wide > SHEET:
            left, bottom, tall = 0, bottom + tall, 0
        places[name] = (left, bottom)
        left, tall = left + wide, max(tall, high)
    return places, (bottom + tall + 3) // 4 * 4


def _write_model(name, out, place, crop):
    mesh = bent_model(name)
    x, y, size = frame_of(mesh)
    corners, faces, spots, kinds = [], [], [], []
    for face in mesh.polygons if PIECES[name][1] != FLAT else ():
        if max(face.normal.dot(TO_CAMERA), face.normal.dot(TO_SUN)) < -0.3:
            continue  # neither the camera nor the sun sees it
        faces.append(tuple(range(len(corners), len(corners) + 3)))
        kinds.append(0)
        for i in face.vertices:
            spot = mesh.vertices[i].co
            corners.append(spot)
            spots.append(place((spot.dot(RIGHT) - x) / size + 0.5, (spot.dot(UP) - y) / size + 0.5))
    depths = [v.co.dot(TO_CAMERA) for v in mesh.vertices]
    depth = max(depths) if name in IN_FRONT else sum(depths) / len(depths)
    edges = [value / crop[4] for value in crop[:4]]
    around = [(edges[0], edges[1]), (edges[2], edges[1]), (edges[2], edges[3]), (edges[0], edges[3])]
    for three in ((0, 1, 2), (0, 2, 3)):
        faces.append(tuple(range(len(corners), len(corners) + 3)))
        kinds.append(1)
        for i in three:
            u, v = around[i]
            spot = RIGHT * (x + (u - 0.5) * size) + UP * (y + (v - 0.5) * size)
            if PIECES[name][1] == FLAT:
                spot -= TO_CAMERA * (spot.z / TO_CAMERA.z)  # where the camera sees it on the ground
            else:
                spot += TO_CAMERA * depth
            corners.append(spot)
            spots.append(place(u, v))
    model = bpy.data.meshes.new(name)
    model.from_pydata(corners, [], faces)
    layer = model.uv_layers.new(name="UVMap")
    for loop in model.loops:
        layer.data[loop.index].uv = spots[loop.vertex_index]
    for kind in ("solid", "fringe"):
        model.materials.append(bpy.data.materials.new(kind))
    for face, kind in zip(model.polygons, kinds):
        face.material_index = kind
    thing = bpy.data.objects.new(name, model)
    bpy.context.scene.collection.objects.link(thing)
    for other in bpy.data.objects:
        other.select_set(other == thing)
    bpy.context.view_layer.objects.active = thing
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), use_selection=True)
    print("LAID", name, len(faces), "triangles")


if __name__ == "__main__":
    words = sys.argv[sys.argv.index("--") + 1:]
    if words[0] == "views":
        for piece in words[2:] or PIECES:
            take_view(piece, words[1])
    else:
        lay(words[1], words[2])
