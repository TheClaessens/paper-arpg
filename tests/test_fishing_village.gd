extends GutTest
## The fishing village uses the existing game in one Seed's Exit room.

@warning_ignore_start("unsafe_call_argument")

const VILLAGE := preload("res://scenes/fishing_village.tscn")
const GARDEN_TILES := preload("res://scenes/dungeon_tiles.tres")


func test_the_room_keeps_its_floor_stairs_and_pack_in_both_orientations() -> void:
	for seed_value: int in [87, 4]:
		var full := DungeonLayout.new(DungeonTuning.new())
		assert_true(full.lay_out(seed_value))
		var last := full.main_path_length - 1
		var room := full.rooms[last]
		var corridor := full.corridors[last - 1]
		var excerpt := DungeonLayout.new(full.tuning)
		assert_true(excerpt.lay_out(seed_value))
		excerpt.keep_exit_room()
		assert_eq(excerpt.rooms, [room])
		assert_eq(excerpt.corridors, [corridor])
		assert_eq(excerpt.stairs, full.stairs)
		assert_eq(excerpt.stairs_toward, full.stairs_toward)
		assert_eq(excerpt.floor_cells.size(), room.get_area() + corridor.get_area() - 1)
		for cell in excerpt.floor_cells:
			assert_true(room.has_point(cell) or corridor.has_point(cell))
			assert_eq(excerpt.floor_cells[cell], full.floor_cells[cell])
			for step in DungeonLayout.SIDES:
				assert_true(excerpt.is_mapped(cell + step), "no open edge into the sea")
		var spots := PackedVector2Array()
		for pack in full.packs:
			if pack.room == last:
				spots.append_array(pack.spots)
		var kept := PackedVector2Array()
		for pack in excerpt.packs:
			assert_eq(pack.room, 0)
			kept.append_array(pack.spots)
		assert_eq(kept, spots)


func test_the_pier_reaches_the_stairs_and_leaves_the_garden_intact() -> void:
	var game := _start()
	await wait_physics_frames(3)
	var level := game.world.get_child(1) as Dungeon
	assert_eq(level.seed, 87)
	assert_eq(level.enemies().size(), 3)
	assert_eq(game.player.position, Vector3(21, 0, -36))
	assert_true(game.map_hud.current.has(Vector2i(21, -36)))
	var tiles: GridMap = level.get_node("NavigationRegion3D/Tiles")
	assert_ne(tiles.mesh_library, GARDEN_TILES)
	var floor_mesh := tiles.mesh_library.get_item_mesh(Dungeon.FLOOR)
	assert_ne(floor_mesh.surface_get_material(0), GARDEN_TILES.get_item_mesh(Dungeon.FLOOR).surface_get_material(0))
	# The freshly baked navigation map can take several physics frames to sync.
	var map := level.get_world_3d().navigation_map
	var path := PackedVector3Array()
	for frame in 10:
		await wait_physics_frames(1)
		if NavigationServer3D.map_get_iteration_id(map) > 0:
			path = NavigationServer3D.map_get_path(map, Vector3(21, 0.2, -36), Vector3(22.5, 0.2, -46.5), true)
			if not path.is_empty():
				break
	assert_gt(path.size(), 1)
	if not path.is_empty():
		assert_almost_eq(path[-1], Vector3(22.5, 0.2, -46.5), Vector3.ONE * 0.1)
	# Enter the actual Exit area, just in front of the solid stairs.
	game.player.position = Vector3(22.5, 0, -46.6)
	await wait_physics_frames(4)
	var garden := game.world.get_child(1) as Dungeon
	assert_eq(garden.scene_file_path, "res://scenes/dungeon.tscn")
	assert_gt(garden.layout.rooms.size(), 1)
	var garden_tiles: GridMap = garden.get_node("NavigationRegion3D/Tiles")
	assert_eq(garden_tiles.mesh_library, GARDEN_TILES)


func test_death_reopens_the_same_fishing_village() -> void:
	var game := _start()
	await wait_physics_frames(1)
	game.restart_delay = 0.05
	game.player.health.damage(100)
	await wait_for_signal(game.player.sunk, 1.0)
	await wait_seconds(0.15)
	var level := game.world.get_child(1) as Dungeon
	assert_false(game.player.health.is_dead())
	assert_eq(level.scene_file_path, "res://scenes/quay.tscn")
	assert_eq(level.seed, 87)
	assert_eq(level.layout.rooms.size(), 1)
	assert_eq(game.player.position, Vector3(21, 0, -36))


func test_both_approaches_keep_the_gate_and_postbox_behind_the_player() -> void:
	var game := _start()
	for seed_value: int in [87, 4]:
		game.change_level(game.opening_level.instantiate() as Dungeon, seed_value)
		await wait_process_frames(2)
		var level := game.world.get_child(1) as Dungeon
		var stairs: Node3D = level.get_node("Exit")
		var step := level.layout.stairs_toward
		var toward := Vector3(step.x, 0.0, step.y)
		var buildings: SceneryPrints = level.get_node("Quay/Buildings")
		var postbox: SceneryPrints = level.get_node("Quay/Postbox")
		assert_eq(buildings.multimesh.visible_instance_count, 1, "the gate stays up for both versions")
		assert_eq(postbox.multimesh.visible_instance_count, 1)
		# Godot's headless renderer keeps the count but reads back identity for every transform.
		# Run this file with a window to check the actual positions as well.
		if DisplayServer.get_name() != "headless":
			for batch: SceneryPrints in [buildings, postbox]:
				var centre := batch.multimesh.get_instance_transform(0).origin
				assert_gt((centre - stairs.position).dot(toward), 0.25)
		for path: String in ["Quay/Tackle", "Quay/Wharf"]:
			var prints := level.get_node(path) as SceneryPrints
			assert_gt(prints.multimesh.visible_instance_count, 2, "the rails still carry prints")
			if DisplayServer.get_name() != "headless":
				var harbour: MeshInstance3D = level.get_node("Quay/Harbour")
				for index in prints.multimesh.visible_instance_count:
					var pose := prints.multimesh.get_instance_transform(index)
					var foot := pose.origin - pose.basis.y * 0.5
					assert_gt(foot.y, harbour.position.y, "keep scenery off the water")


func test_folded_scenery_has_depth_and_a_matching_set_of_prints() -> void:
	var game := _start()
	await wait_process_frames(2)
	var level := game.world.get_child(1) as Dungeon
	var quay: Quay = level.get_node("Quay")
	var houses: SceneryPrints = quay.get_node("Prints/Houses")
	var blue_houses: SceneryPrints = quay.get_node("Prints/BlueHouses")
	var crates: SceneryPrints = quay.get_node("Prints/Crates")
	var blue: MultiMeshInstance3D = quay.get_node("Folded/BlueCottage")
	var limewash: MultiMeshInstance3D = quay.get_node("Folded/LimewashCottage")
	var shed: MultiMeshInstance3D = quay.get_node("Folded/NetShed")
	var crate: MultiMeshInstance3D = quay.get_node("Folded/FishCrate")
	for batch: MultiMeshInstance3D in [blue, limewash, shed, crate]:
		assert_gt(batch.multimesh.visible_instance_count, 0)
		assert_gt(batch.multimesh.mesh.get_aabb().size.z, 0.3)
	var shared := limewash.multimesh.visible_instance_count + shed.multimesh.visible_instance_count
	assert_eq(shared, houses.multimesh.visible_instance_count)
	assert_eq(blue.multimesh.visible_instance_count, blue_houses.multimesh.visible_instance_count)
	assert_eq(crate.multimesh.visible_instance_count, crates.multimesh.visible_instance_count)


func test_v_swaps_only_the_scenery_once_per_press() -> void:
	var game := _start()
	await wait_process_frames(2)
	var level := game.world.get_child(1) as Dungeon
	var prints: Node3D = level.get_node("Quay/Prints")
	var folded: Node3D = level.get_node("Quay/Folded")
	var pack := level.enemies()
	var start := game.player.position
	assert_true(folded.is_visible_in_tree())
	assert_false(prints.is_visible_in_tree())
	var key := InputEventKey.new()
	key.keycode = KEY_V
	key.pressed = true
	get_viewport().push_input(key)
	assert_true(prints.is_visible_in_tree())
	assert_false(folded.is_visible_in_tree())
	key.echo = true
	get_viewport().push_input(key)
	assert_true(prints.is_visible_in_tree())
	key.echo = false
	key.pressed = false
	get_viewport().push_input(key)
	assert_true(prints.is_visible_in_tree())
	key.pressed = true
	get_viewport().push_input(key)
	assert_true(folded.is_visible_in_tree())
	assert_false(prints.is_visible_in_tree())
	assert_eq(game.world.get_child(1), level)
	assert_eq(game.player.position, start)
	assert_eq(level.enemies(), pack)


func _start() -> Game:
	var village := VILLAGE.instantiate()
	add_child_autofree(village)
	return village.get_node("Game") as Game
