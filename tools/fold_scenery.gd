extends SceneTree
## Folds the scenery of a Level: makes the painted models placed in a pieces scene into two meshes per
## room, so the Level draws a room full of them in two goes. Run it after moving, adding or removing one.
##
##   godot --path . --script res://tools/fold_scenery.gd -- res://scenes/first_act/garden_gate_pieces.tscn
##
## Each child of the pieces scene's root is a room, holding models made by tools/paint_scenery.py. Room
## `Camp` of `garden_gate_pieces.tscn` becomes `garden_gate_scenery/camp_solid.res`, the models, and
## `camp_fringe.res`, the cards behind them. The Level shows both, and has its own collision boxes: move
## those by hand, then re-bake its navmesh (tools/bake_navmesh.gd).
## A model is painted for one direction. Turn a copy, tip it or stretch it a little and it looks different
## from the others; turn it more than some 20 degrees and an unpainted side shows.
## Needs a window, never --headless: a headless run reads no meshes.
## Keep project class names out of this file: a --script entry point compiles before autoloads exist.

const KINDS: PackedStringArray = ["solid", "fringe"] # the two materials of a painted model
const LOWEST := 0.006 # what lies flat is this far above the ground, under every mark on it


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
		for kind in KINDS:
			var file := "%s_%s.res" % [folder.path_join(room.name.to_snake_case()), kind]
			failed = not _save(_folded(room, kind), kind, file) or failed
	quit(1 if failed else 0)


func _folded(room: Node, kind: String) -> SurfaceTool:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			if part.mesh.surface_get_material(surface).resource_name != kind:
				continue
			var arrays := part.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if part.global_basis.determinant() < 0.0:
				corners.reverse() # a mirror image: its faces would turn away from the light
			for i in corners:
				var corner := part.global_transform * points[i]
				made.set_uv(uvs[i])
				made.add_vertex(corner + Vector3.UP * LOWEST if absf(points[i].y) < 0.001 else corner)
	return made


func _save(made: SurfaceTool, kind: String, path: String) -> bool:
	made.index()
	var mesh := made.commit()
	mesh.surface_set_material(0, load("res://rendering/scenery/%s.tres" % kind) as Material)
	# Keep the file's uid: the Level refers to the mesh by it.
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else ResourceUID.INVALID_ID
	var error := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if error == OK and uid != ResourceUID.INVALID_ID:
		error = ResourceSaver.set_uid(path, uid)
	print("%s: %s, %d triangles" % [path, error_string(error), mesh.surface_get_array_index_len(0) / 3])
	return error == OK
