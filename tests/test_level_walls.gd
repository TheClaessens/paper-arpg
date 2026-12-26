extends GutTest
## The walls that grow around a hand-built Level's floor (.scratch/level-panel/spec.md, rules 2 to 4).

const ACT := "res://scenes/first_act/"
const PlayLevel := preload("res://addons/level_editor/play_level.gd")
const NO_WATER: Array[Vector2i] = []

var tiles: GridMap


func before_each() -> void:
	tiles = GridMap.new()
	tiles.mesh_library = preload("res://scenes/dungeon_tiles.tres")
	add_child_autofree(tiles)


func test_a_floor_tile_gets_tall_walls_behind_it_and_low_ones_in_front() -> void:
	tiles.set_cell_item(Vector3i.ZERO, Dungeon.FLOOR)
	_build()
	assert_eq(tiles.get_used_cells().size(), 9)
	for cell: Vector3i in [Vector3i(0, 0, -1), Vector3i(-1, 0, 0), Vector3i(-1, 0, -1)]:
		assert_eq(tiles.get_cell_item(cell), Dungeon.FULL_WALL, str(cell))
	for cell: Vector3i in [Vector3i(0, 0, 1), Vector3i(1, 0, 0)]:
		assert_eq(tiles.get_cell_item(cell), Dungeon.HALF_WALL, str(cell))
	assert_eq(tiles.get_cell_item(Vector3i(1, 0, 1)), Dungeon.CORNER_HALF_WALL)


func test_walls_the_floor_has_outgrown_go() -> void:
	tiles.set_cell_item(Vector3i.ZERO, Dungeon.FLOOR)
	_build()
	tiles.set_cell_item(Vector3i.RIGHT, Dungeon.FLOOR)
	tiles.set_cell_item(Vector3i(9, 0, 9), Dungeon.FULL_WALL)
	_build()
	assert_eq(tiles.get_used_cells().size(), 12, "two floor tiles, ten walls, and the loose one gone")
	assert_true(LevelWalls.changes(tiles, NO_WATER).is_empty(), "finished once is finished")


func test_a_wall_between_two_floors_stays_as_painted() -> void:
	tiles.set_cell_item(Vector3i(0, 0, -1), Dungeon.FLOOR)
	tiles.set_cell_item(Vector3i(0, 0, 1), Dungeon.FLOOR)
	tiles.set_cell_item(Vector3i.ZERO, Dungeon.FULL_WALL)
	_build()
	assert_eq(tiles.get_cell_item(Vector3i.ZERO), Dungeon.FULL_WALL)


func test_water_gets_no_wall() -> void:
	tiles.set_cell_item(Vector3i.ZERO, Dungeon.FLOOR)
	var water: Array[Vector2i] = [Vector2i(1, 0)]
	assert_false(LevelWalls.changes(tiles, water).has(Vector3i.RIGHT))


# The hedge maze has one corner of another kind, which doesn't show.
func test_the_levels_of_the_act_have_the_walls_their_floor_asks_for() -> void:
	for file: String in ["garden_gate", "fallen_arch", "kitchen_garden", "greenhouse", "mill_pond", "long_garden", "sorting_hall", "sorting_room"]:
		var level := autofree((load(ACT + file + ".tscn") as PackedScene).instantiate()) as ActLevel
		var water: Array[Vector2i] = []
		var pond := level.get_node_or_null(^"Pond")
		if pond:
			water.assign(pond.get(&"cells") as Array)
		var built := level.get_node(^"NavigationRegion3D/Tiles") as GridMap
		assert_eq(LevelWalls.changes(built, water).size(), 0, file)


# Rule 8.
func test_a_level_is_played_with_the_skills_the_act_gave_before_it() -> void:
	assert_eq(PlayLevel.skills_before(ACT + "fallen_arch.tscn").size(), 2)
	assert_eq(PlayLevel.skills_before(ACT + "kitchen_garden.tscn").size(), 2)
	assert_eq(PlayLevel.skills_before("res://scenes/one_of_mine.tscn").size(), 4)


func _build() -> void:
	var changes := LevelWalls.changes(tiles, NO_WATER)
	for cell in changes:
		tiles.set_cell_item(cell, changes[cell].x, changes[cell].y)


func test_a_new_levels_navmesh_has_the_acts_measures() -> void:
	tiles.add_to_group(&"walked_around")
	var acts := load(ACT + "garden_gate_navmesh.tres") as NavigationMesh
	assert_eq(_measures(LevelNavmesh._new_mesh(tiles)), _measures(acts))


func _measures(mesh: NavigationMesh) -> Dictionary:
	return {cell_size = mesh.cell_size, cell_height = mesh.cell_height, height = mesh.agent_height,
			radius = mesh.agent_radius, climb = mesh.agent_max_climb,
			geometry = mesh.geometry_source_geometry_mode, group = mesh.geometry_source_group_name}
