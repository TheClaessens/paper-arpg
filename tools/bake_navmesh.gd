extends SceneTree
## Bakes every NavigationRegion3D in a scene and saves each navmesh to its resource file:
## the editor's Bake NavigationMesh button, from the command line. Run after editing a Level.
##
##   godot --path . --script res://tools/bake_navmesh.gd -- res://scenes/sandbox.tscn [flat]
##
## Needs a window, never --headless: baking reads the visual floor meshes from the GPU, and
## a headless run bakes no floor at all. Give `flat` for a Level of the act: it is baked as the
## Level panel does, without the tops of walls and props, which would otherwise count as ground,
## to flee to or land on.
## Prints the walkable area at each height as a check: the floor shows up at y 0.2 (heights
## round up to the cell height). A navmesh that is no file of its own yet needs the Level panel's bake first.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [1, 2] or args.size() == 2 and args[1] != "flat":
		printerr("Usage: --script res://tools/bake_navmesh.gd -- <scene> [flat]")
		quit(1)
		return
	if DisplayServer.get_name() == "headless":
		printerr("bake_navmesh needs a window: run it without --headless.")
		quit(1)
		return
	var scene := (load(args[0]) as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	var failed := false
	for region: NavigationRegion3D in scene.find_children("*", "NavigationRegion3D", true, false):
		if region.navigation_mesh == null or not region.navigation_mesh.resource_path.get_file().ends_with(".tres"):
			printerr("%s has no navmesh file: the Level panel's bake makes one" % region.name)
			failed = true
			continue
		var error := _bake_flat(region) if args.size() == 2 else _bake(region)
		var mesh := region.navigation_mesh
		failed = failed or error != OK
		print("%s -> %s: %s" % [region.name, mesh.resource_path, error_string(error)])
		print("  walkable area by height: ", _area_by_height(mesh))
	quit(1 if failed else 0)


func _bake(region: NavigationRegion3D) -> Error:
	region.bake_navigation_mesh(false)
	var path := region.navigation_mesh.resource_path
	# Saving drops the file's uid, so put it back: scenes may refer to the navmesh by it.
	var uid := ResourceLoader.get_resource_uid(path)
	var error := ResourceSaver.save(region.navigation_mesh, path)
	if error == OK and uid != ResourceUID.INVALID_ID:
		error = ResourceSaver.set_uid(path, uid)
	return error


func _bake_flat(region: NavigationRegion3D) -> Error:
	# Loaded only now, when the autoloads exist (see fold_scenery.gd).
	var level_navmesh := load("res://addons/level_editor/level_navmesh.gd") as GDScript
	return level_navmesh.call(&"bake_to", region, region.get_node(^"Tiles"), region.navigation_mesh.resource_path)


func _area_by_height(mesh: NavigationMesh) -> Dictionary[float, float]:
	var vertices := mesh.get_vertices()
	var area: Dictionary[float, float] = {}
	for i in mesh.get_polygon_count():
		var polygon := mesh.get_polygon(i)
		var sum := 0.0
		for k in range(1, polygon.size() - 1):
			var a := vertices[polygon[k]] - vertices[polygon[0]]
			var b := vertices[polygon[k + 1]] - vertices[polygon[0]]
			sum += a.cross(b).length() / 2.0
		var height := snappedf(vertices[polygon[0]].y, 0.1)
		area[height] = (area.get(height, 0.0) as float) + sum
	for height in area:
		area[height] = snappedf(area[height], 0.01)
	return area
