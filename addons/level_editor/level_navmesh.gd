@tool
class_name LevelNavmesh
extends RefCounted
## Bakes a hand-built Level's navmesh: the floor alone, with its stairs as flat floor, and nothing on top of
## walls and props.

const HIGHEST := 0.25 # the floor bakes at 0.2


## Bakes `region` over `tiles` and saves it at `path`, a file of this Level's own.
static func bake_to(region: NavigationRegion3D, tiles: GridMap, path: String) -> Error:
	if region.navigation_mesh.resource_path != path:
		region.navigation_mesh = region.navigation_mesh.duplicate() as NavigationMesh
	var mesh := region.navigation_mesh
	var stairs: Dictionary[Vector3i, int] = {}
	for cell in tiles.get_used_cells_by_item(Dungeon.STAIRS):
		stairs[cell] = tiles.get_cell_item_orientation(cell)
		tiles.set_cell_item(cell, Dungeon.FLOOR)
	region.bake_navigation_mesh(false)
	for cell in stairs:
		tiles.set_cell_item(cell, Dungeon.STAIRS, stairs[cell])
	leave_out_above(HIGHEST, mesh)
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else ResourceUID.INVALID_ID
	var error := ResourceSaver.save(mesh, path)
	mesh.take_over_path(path) # so the Level refers to the file, not to a copy inside itself
	if error == OK and uid != ResourceUID.INVALID_ID:
		error = ResourceSaver.set_uid(path, uid) # saving drops it, and the Level refers to the file by it
	return error


## Takes away the polygons that lie wholly higher than `highest`.
static func leave_out_above(highest: float, mesh: NavigationMesh) -> void:
	var vertices := mesh.get_vertices()
	var kept: Array[PackedInt32Array] = []
	for i in mesh.get_polygon_count():
		var foot := INF # its lowest corner
		for index in mesh.get_polygon(i):
			foot = minf(foot, vertices[index].y)
		if foot < highest + 0.01:
			kept.append(mesh.get_polygon(i))
	mesh.clear_polygons()
	for polygon in kept:
		mesh.add_polygon(polygon)
