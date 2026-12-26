@tool
class_name SceneryFold
extends RefCounted
## Folds the painted models of a pieces scene into two meshes per room (see tools/fold_scenery.gd), for that
## command and for the Level panel.

const KINDS: PackedStringArray = ["solid", "fringe"] # the two materials of a painted model
const LOWEST := 0.006 # what lies flat is this far above the ground, under every mark on it


## Folds every room of `pieces`, the scene at `path`, which is in the tree. Whether all were saved.
static func fold(pieces: Node3D, path: String) -> bool:
	var folder := path.replace("_pieces.tscn", "_scenery")
	DirAccess.make_dir_recursive_absolute(folder)
	var failed := false
	for room in pieces.get_children():
		var paintings := _paintings(room)
		if paintings.is_empty():
			failed = true
			continue
		for kind in KINDS:
			var painted := "%s/%s.tres" % [paintings, kind]
			if not ResourceLoader.exists(painted):
				push_error("%s is missing: tools/paint_scenery.py lay writes it" % painted)
				failed = true
				continue
			var file := "%s_%s.res" % [folder.path_join(room.name.to_snake_case()), kind]
			failed = not _save(_folded(room, kind), load(painted) as Material, file) or failed
	return not failed


# The folder all pieces of `room` come from. It holds their one sheet of paintings, so a room has one.
static func _paintings(room: Node) -> String:
	var folder := ""
	for part: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var from := part.owner.scene_file_path.get_base_dir()
		if folder.is_empty():
			folder = from
		if from != folder:
			push_error("%s mixes pieces of %s and %s: one folder per room" % [room.name, folder, from])
			return ""
	if folder.is_empty():
		push_error("%s holds no painted piece" % room.name)
	return folder


static func _folded(room: Node, kind: String) -> SurfaceTool:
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


static func _save(made: SurfaceTool, material: Material, path: String) -> bool:
	made.index()
	# Into the mesh that is loaded, if one is, so an open Level shows it at once.
	var mesh := load(path) as ArrayMesh if ResourceLoader.exists(path) else ArrayMesh.new()
	mesh.clear_surfaces()
	made.commit(mesh)
	mesh.surface_set_material(0, material)
	# Keep the file's uid: the Level refers to the mesh by it.
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else ResourceUID.INVALID_ID
	var error := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if error == OK and uid != ResourceUID.INVALID_ID:
		error = ResourceSaver.set_uid(path, uid)
	print("%s: %s, %d triangles" % [path, error_string(error), mesh.surface_get_array_index_len(0) / 3])
	return error == OK
