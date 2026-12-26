"""Turns models into painted scenery: bends them so they look handmade, and lays a painting on each.
Which models a Level has, from the packs or our own, is in tools/scenery_pieces.py.

  blender -b --factory-startup -P tools/paint_scenery.py -- views <level> <folder> [piece ...]
      bends the models and takes a picture of each from the game's camera, <folder>/<piece>/view.png, to be
      painted over as <folder>/<piece>/painted.png: same place, same size, on plain white.
  blender -b --factory-startup -P tools/paint_scenery.py -- lay <level> <folder> <out>
      writes <out>/<piece>.glb, the bent models, and <out>/paint.png, all paintings on one sheet,
      and the sheet's two materials, <out>/solid.tres and <out>/fringe.tres, where there are none yet.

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

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scenery_shapes  # noqa: E402
from scenery_pieces import FLAT, LEVELS, MADE  # noqa: E402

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
PIECES = {}  # those of the Level asked for
PALE = 0.90  # paler than this, and joined to the border, is the white around a painting


def turned(x, y, z):
    """A direction in Godot, in Blender's axes."""
    return Vector((x, -z, y))


PITCH = math.radians(35)
TO_CAMERA = turned(math.cos(PITCH) * math.sqrt(0.5), math.sin(PITCH), math.cos(PITCH) * math.sqrt(0.5))
RIGHT = turned(math.sqrt(0.5), 0, -math.sqrt(0.5))
UP = TO_CAMERA.cross(RIGHT)
TO_SUN = turned(-0.53, 0.766, 0.37)
# Two paintings of one model, so they share its bends.
SAME_BENDS = {"hedge_bloom": "hedge_west"}
# Their fringe hangs in front, over the edge of the wall they stand on, instead of behind them.
IN_FRONT = ("hedge_north", "hedge_west", "hedge_bloom")


def triangles_of(parts):
    """The parts' triangles, in metres, each once: of a model with an inside and an outside, the outside."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    found = {}
    for pack, model, yaw, scale, place in parts:
        scale = scale if isinstance(scale, tuple) else (scale,) * 3
        place = place if isinstance(place, tuple) else (0, place, 0)
        path, size = PACKS.get(pack, ("", 1.0))
        moved = (Matrix.Translation(turned(*place)) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
                 @ Matrix.Diagonal((scale[0] * size, scale[2] * size, scale[1] * size, 1)))
        if pack == MADE:
            for corners, colour in scenery_shapes.triangles(model):
                corners = [moved @ corner for corner in corners]
                found[len(found)] = [(corners, colour)]
            continue
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(ASSETS, path % model))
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


def net_faces(mesh):
    """Which faces are a net: painted with holes, so the game shows the painting's card there and no model."""
    ink = mesh.color_attributes["Pack"].data
    nets = [Vector(colour) for colour in scenery_shapes.NETS]
    return [any((Vector(ink[face.loop_start].color[:3]) - net).length < 0.004 for net in nets)
            for face in mesh.polygons]


def frame_of(mesh):
    across = [v.co.dot(RIGHT) for v in mesh.vertices]
    along = [v.co.dot(UP) for v in mesh.vertices]
    size = max(max(across) - min(across), max(along) - min(along)) * MARGIN
    return (max(across) + min(across)) / 2, (max(along) + min(along)) / 2, size


def take_view(name, folder):
    mesh = bent_model(name)
    x, y, size = frame_of(mesh)
    nets = net_faces(mesh)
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
    if any(nets):  # their holes are cut out like what is around the model
        made = bmesh.new()
        made.from_mesh(mesh)
        bmesh.ops.delete(made, geom=[face for face, net in zip(made.faces[:], nets) if net], context="FACES")
        made.to_mesh(mesh)
        made.free()
        bpy.ops.render.render(write_still=True)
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


MATERIAL = """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://rendering/scenery/%s.gdshader" id="1_%s"]
[ext_resource type="Texture2D" path="res://%s" id="2_paint"]

[resource]
shader = ExtResource("1_%s")
shader_parameter/sheet = ExtResource("2_paint")
"""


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
    for kind in ("solid", "fringe"):
        _write_material(kind, out)
    print("SHEET %d x %d, %d pieces" % (SHEET, height, len(names)))


def _write_material(kind, out):
    """The game's material for the sheet, unless there is one: it has a uid that the Level knows it by."""
    path = os.path.join(out, kind + ".tres")
    if os.path.exists(path):
        return
    sheet = os.path.relpath(os.path.join(out, "paint.png")).replace(os.sep, "/")
    with open(path, "w") as file:
        file.write(MATERIAL % (kind, kind, sheet, kind))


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
    nets = net_faces(mesh)
    for face in mesh.polygons if PIECES[name][1] != FLAT else ():
        if nets[face.index] or max(face.normal.dot(TO_CAMERA), face.normal.dot(TO_SUN)) < -0.3:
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
    PIECES = LEVELS[words[1]]
    if words[0] == "views":
        for piece in words[3:] or PIECES:
            take_view(piece, words[2])
    else:
        lay(words[2], words[3])
