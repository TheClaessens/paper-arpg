@tool
class_name LevelNavmesh
extends RefCounted
## Bakes a hand-built Level's navmesh: the floor alone, with its stairs as flat floor, and nothing on top of
## walls and props.

## A polygon that lies wholly higher is the top of a wall or a prop: the floor bakes at 0.2.
const HIGHEST := 0.25
## The group of what Enemies walk around in a Level of the act, its tiles too.
const WALKED_AROUND := &"walked_around"


## Bakes `region` over `tiles` and saves it at `path`, a file of this Level's own.
static func bake_to(region: NavigationRegion3D, tiles: GridMap, path: String) -> Error:
	if region.navigation_mesh == null:
		region.navigation_mesh = _new_mesh(tiles)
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
	_leave_out_tops(mesh)
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else ResourceUID.INVALID_ID
	var error := ResourceSaver.save(mesh, path)
	mesh.take_over_path(path) # so the Level refers to the file, not to a copy inside itself
	if error == OK and uid != ResourceUID.INVALID_ID:
		error = ResourceSaver.set_uid(path, uid) # saving drops it, and the Level refers to the file by it
	return error


# For a Level that has none yet, with the act's measures.
static func _new_mesh(tiles: GridMap) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.cell_size = 0.1
	mesh.cell_height = 0.1
	mesh.agent_height = 1.0
	mesh.agent_radius = 0.3
	mesh.agent_max_climb = 0.2
	if tiles.is_in_group(WALKED_AROUND): # else it bakes what lies under the region
		mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
		mesh.geometry_source_group_name = WALKED_AROUND
	return mesh


# Takes away the polygons that lie wholly higher than HIGHEST.
static func _leave_out_tops(mesh: NavigationMesh) -> void:
	var vertices := mesh.get_vertices()
	var kept: Array[PackedInt32Array] = []
	for i in mesh.get_polygon_count():
		var foot := INF # its lowest corner
		for index in mesh.get_polygon(i):
			foot = minf(foot, vertices[index].y)
		if foot < HIGHEST + 0.01:
			kept.append(mesh.get_polygon(i))
	mesh.clear_polygons()
	for polygon in kept:
		mesh.add_polygon(polygon)
