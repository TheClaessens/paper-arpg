extends SceneTree
## Folds the scenery of a Level: makes the models placed in a pieces scene into two meshes per room, so the
## Level draws a room full of them in two goes. Run it after moving, adding or removing a model.
##
##   godot --path . --script res://tools/fold_scenery.gd -- res://scenes/first_act/garden_gate_pieces.tscn
##
## Each child of the pieces scene's root is a room, holding models from the packs in assets/. Room `Camp` of
## `garden_gate_pieces.tscn` becomes `garden_gate_scenery/camp_cards.res`, the models in the garden's colours,
## and `camp_edges.res`, their Cut edges. The Level shows both, and has its own collision boxes: move those by
## hand, then re-bake its navmesh (tools/bake_navmesh.gd).
## A model that hardly rises from the floor (a lawn, a paving slab) is pressed flat onto it, so that marks on
## the ground show over it, and gets no Cut edge.
## Needs a window, never --headless: a headless run reads no meshes.
## Keep project class names out of this file: a --script entry point compiles before autoloads exist.

const CARD := "res://rendering/scenery/card.tres"
const EDGE := "res://rendering/scenery/edge.tres"
const FLAT := 0.06 # a model whose top is lower than this lies flat
const PRESSED := 0.006 # how high its top then is: under every mark on the ground
const INK := Color("38200f")
const INK_WIDTH := 0.012
const CREAM := Color("fff5dc")
const CREAM_WIDTH := 0.026

var _pictures: Dictionary[Texture2D, Image] = {}
var _cards: SurfaceTool
var _edges: SurfaceTool


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].ends_with("_pieces.tscn"):
		printerr("Usage: --script res://tools/fold_scenery.gd -- <..._pieces.tscn>")
		quit(1)
		return
	if DisplayServer.get_name() == "headless":
		printerr("fold_scenery needs a window: run it without --headless.")
		quit(1)
		return
	var pieces := (load(args[0]) as PackedScene).instantiate() as Node3D
	root.add_child(pieces)
	await process_frame # until then nothing is in the tree
	var folder := args[0].replace("_pieces.tscn", "_scenery")
	DirAccess.make_dir_recursive_absolute(folder)
	var failed := false
	for room in pieces.get_children():
		_cards = SurfaceTool.new()
		_cards.begin(Mesh.PRIMITIVE_TRIANGLES)
		_edges = SurfaceTool.new()
		_edges.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece: Node3D in room.get_children():
			_fold(piece)
		var file := folder.path_join(room.name.to_snake_case())
		failed = not _save(_cards, CARD, file + "_cards.res") or failed
		failed = not _save(_edges, EDGE, file + "_edges.res") or failed
	quit(1 if failed else 0)


func _save(made: SurfaceTool, material: String, path: String) -> bool:
	made.index()
	var mesh := made.commit()
	mesh.surface_set_material(0, load(material) as Material)
	# Keep the file's uid: the Level refers to the mesh by it.
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else ResourceUID.INVALID_ID
	var error := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if error == OK and uid != ResourceUID.INVALID_ID:
		error = ResourceSaver.set_uid(path, uid)
	print("%s: %s, %d triangles" % [path, error_string(error), mesh.surface_get_array_index_len(0) / 3])
	return error == OK


func _fold(piece: Node3D) -> void:
	var corners := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for part: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(surface)
			var material := part.mesh.surface_get_material(surface) as BaseMaterial3D
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var turned := part.global_basis.inverse().transposed()
			for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
				corners.append(part.global_transform * points[i])
				normals.append((turned * facing[i]).normalized())
				colors.append(_in_garden_colors(_printed(material, uvs[i])))
	_drop_insides(corners, normals, colors)
	var top := -INF
	var bottom := INF
	for corner in corners:
		top = maxf(top, corner.y)
		bottom = minf(bottom, corner.y)
	var flat := top < FLAT
	for i in corners.size():
		if flat:
			corners[i].y = PRESSED * inverse_lerp(bottom, top, corners[i].y)
		_cards.set_color(colors[i])
		_cards.set_normal(normals[i])
		_cards.add_vertex(corners[i])
	if not flat:
		_cut_out(corners, normals)


# Some models have every triangle twice, once for each side. The inner one's shell would cover the model, so
# only the one that faces away from the model's middle stays.
func _drop_insides(corners: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray) -> void:
	var box := AABB(corners[0], Vector3.ZERO)
	for corner in corners:
		box = box.expand(corner)
	var at: Dictionary[Vector3, int] = {} # the triangle kept, by its middle
	var kept := PackedInt32Array()
	for i in range(0, corners.size(), 3):
		var middle := ((corners[i] + corners[i + 1] + corners[i + 2]) / 3.0).snappedf(0.001)
		if middle not in at:
			at[middle] = kept.size()
			kept.append(i)
		elif normals[i].dot(normals[kept[at[middle]]]) < 0.0 and normals[i].dot(middle - box.get_center()) > 0.0:
			kept[at[middle]] = i
	for to in kept.size():
		for corner in 3:
			corners[to * 3 + corner] = corners[kept[to] + corner]
			normals[to * 3 + corner] = normals[kept[to] + corner]
			colors[to * 3 + corner] = colors[kept[to] + corner]
	corners.resize(kept.size() * 3)
	normals.resize(kept.size() * 3)
	colors.resize(kept.size() * 3)


# Adds the shells of one model. Every corner moves out along the average of the faces that meet in it, so the
# shell has no gaps at the folds.
func _cut_out(corners: PackedVector3Array, normals: PackedVector3Array) -> void:
	var faces: Dictionary[Vector3, PackedVector3Array] = {}
	for i in corners.size():
		var spot := corners[i].snappedf(0.001)
		var met: PackedVector3Array = faces.get(spot, PackedVector3Array())
		var normal := normals[i].snappedf(0.1)
		if normal not in met: # a face counts once, however many triangles it has
			met.append(normal)
			faces[spot] = met
	var outward: Dictionary[Vector3, Vector3] = {}
	for spot in faces:
		var sum := Vector3.ZERO
		for normal in faces[spot]:
			sum += normal
		outward[spot] = sum.normalized()
	for shell: Array in [[INK, INK_WIDTH], [CREAM, CREAM_WIDTH]]:
		_edges.set_color(shell[0] as Color)
		for i in range(0, corners.size(), 3):
			for corner: int in [i, i + 2, i + 1]: # the other way round, so it faces inwards
				_edges.add_vertex(corners[corner] + outward[corners[corner].snappedf(0.001)] * (shell[1] as float))


# What the pack prints at `uv`. The packs' pictures are palettes: plain patches and soft gradients.
func _printed(material: BaseMaterial3D, uv: Vector2) -> Color:
	if not material:
		return Color.WHITE
	var texture := material.albedo_texture
	if not texture:
		return material.albedo_color
	if texture not in _pictures:
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		_pictures[texture] = image
	var picture := _pictures[texture]
	var x := posmod(int(uv.x * picture.get_width()), picture.get_width())
	var y := posmod(int(uv.y * picture.get_height()), picture.get_height())
	return picture.get_pixel(x, y) * material.albedo_color


# Grey and blue-grey stone becomes the garden's warm limestone, and greens its teal and olive. Bright blues,
# reds and browns stay as the pack has them.
func _in_garden_colors(printed: Color) -> Color:
	var ink := printed.srgb_to_linear()
	var light := ink.r * 0.3 + ink.g * 0.59 + ink.b * 0.11
	var most := maxf(ink.r, maxf(ink.g, ink.b))
	var saturation := (most - minf(ink.r, minf(ink.g, ink.b))) / maxf(most, 0.001)
	var blue := ink.b / maxf(maxf(ink.r, ink.g), 0.001) - 1.0
	var stone := maxf(1.0 - smoothstep(0.15, 0.35, saturation),
			smoothstep(0.0, 0.12, blue) * (1.0 - smoothstep(0.62, 0.74, saturation)))
	ink = ink.lerp(Color(1.0, 0.72, 0.47) * (0.42 + light * 1.3), stone)
	var leaf := smoothstep(0.03, 0.16, ink.g - ink.r) * smoothstep(-0.05, 0.08, ink.g - ink.b) * (1.0 - stone)
	var green := Color(0.05, 0.24, 0.18).lerp(Color(0.42, 0.55, 0.16), smoothstep(0.08, 0.6, light))
	ink = ink.lerp(green, leaf * 0.75)
	ink.a = 1.0
	return ink.clamp().linear_to_srgb()
