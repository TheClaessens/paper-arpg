extends GutTest
## The prints are placed after the Level sets its tiles. Check both orientations of the Exit
## and the distinction between tall back walls and the low ones in front of the player.

const GardenScene := preload("res://rendering/garden/garden.tscn")

var tiles: GridMap
var garden: Garden
var abbey: MultiMesh
var plants: MultiMesh


func before_each() -> void:
	tiles = GridMap.new()
	tiles.mesh_library = preload("res://scenes/dungeon_tiles.tres")
	tiles.cell_size = Vector3.ONE
	tiles.cell_center_y = false
	add_child_autofree(tiles)
	garden = GardenScene.instantiate()
	garden.tiles = tiles
	add_child_autofree(garden)
	abbey = garden._abbey.multimesh
	plants = garden._plants.multimesh


func test_windows_need_a_straight_back_wall_and_visible_floor() -> void:
	for x in range(1, 4):
		tiles.set_cell_item(Vector3i(x, 0, 0), Dungeon.FULL_WALL)
	await wait_process_frames(1)
	assert_eq(abbey.visible_instance_count, 0, "no floor")
	tiles.set_cell_item(Vector3i(2, 0, 1), Dungeon.FLOOR)
	garden._plant()
	assert_eq(abbey.visible_instance_count, 1, "full wall")
	tiles.set_cell_item(Vector3i(1, 0, 0), Dungeon.HALF_WALL)
	garden._plant()
	assert_eq(abbey.visible_instance_count, 0, "interrupted wall")
	tiles.set_cell_item(Vector3i(1, 0, 0), Dungeon.FULL_WALL)
	tiles.set_cell_item(Vector3i(2, 0, 0), Dungeon.HALF_WALL)
	garden._plant()
	assert_eq(abbey.visible_instance_count, 0, "low wall")


func test_the_stairs_get_an_arch_and_a_postbox_clear_of_the_plants() -> void:
	for toward: Vector3 in [Vector3.FORWARD, Vector3.LEFT]:
		tiles.clear()
		var orientation := tiles.get_orthogonal_index_from_basis(Basis.looking_at(toward))
		tiles.set_cell_item(Vector3i.ZERO, Dungeon.STAIRS, orientation)
		for offset in range(-1, 2):
			var cell := Vector3i(toward + Vector3.UP.cross(toward) * offset)
			tiles.set_cell_item(cell, Dungeon.FULL_WALL)
		garden._plant()
		assert_eq(abbey.visible_instance_count, 2)
		assert_eq(plants.visible_instance_count, 0)
		var postbox := abbey.get_instance_transform(1).origin
		assert_gt((postbox - tiles.map_to_local(Vector3i.ZERO)).dot(toward), 0.25, "behind a passing player")


func test_planting_the_same_walls_twice_repeats_the_prints_and_leaves_the_tiles_alone() -> void:
	for z in 12:
		tiles.set_cell_item(Vector3i(0, 0, z), Dungeon.FLOOR)
	garden._plant()
	assert_eq(plants.visible_instance_count, 0, "no plants on plain floor")
	for z in 12:
		tiles.set_cell_item(Vector3i(-1, 0, z), Dungeon.FULL_WALL)
	garden._plant()
	var prints := plants.visible_instance_count
	assert_gt(prints, 0)
	var first := plants.get_instance_transform(0)
	garden._plant()
	assert_eq(plants.visible_instance_count, prints)
	assert_eq(plants.get_instance_transform(0), first)
	for z in 12:
		assert_eq(tiles.get_cell_item(Vector3i(0, 0, z)), Dungeon.FLOOR)
		assert_eq(tiles.get_cell_item(Vector3i(-1, 0, z)), Dungeon.FULL_WALL)


func test_bare_walls_carry_no_prints() -> void:
	for x in 12:
		tiles.set_cell_item(Vector3i(x, 0, 0), Dungeon.FULL_WALL)
		tiles.set_cell_item(Vector3i(x, 0, 1), Dungeon.FLOOR)
	garden._plant()
	assert_gt(plants.visible_instance_count, 0)
	assert_gt(abbey.visible_instance_count, 0)
	garden.bare = [Rect2i(0, 0, 6, 1), Rect2i(6, 0, 6, 1)]
	garden._plant()
	assert_eq(plants.visible_instance_count, 0)
	assert_eq(abbey.visible_instance_count, 0)
