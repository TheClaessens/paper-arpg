extends GutTest
## Each destination has a seeded Dungeon, a keeper and a separate arena.

const FIRST_ACT := preload("res://scenes/first_act/first_act.tscn")
const MAP_DUNGEON := preload("res://scenes/campaign/map_dungeon.tscn")
const ENTER := 2 # physics frames for a deferred Level change
const Fixture := preload("res://tests/fixture.gd")


var _real_path := SaveGame.path


func after_each() -> void:
	get_tree().paused = false
	SaveGame.current = null
	SaveGame.path = _real_path


# With `later`, its far Enemies are made after it enters the tree, as in the game.
func _map_dungeon(place: int, seed := 1, later := false) -> MapDungeon:
	var dungeon: MapDungeon = MAP_DUNGEON.instantiate()
	dungeon.run = MapRun.new(place, MapRun.Seal.PLAIN)
	dungeon.seed = seed
	dungeon.makes_far_later = later
	return add_child_autofree(dungeon)


# Notes where an Enemy is put, before it walks off.
func _note_spot(node: Node) -> void:
	if node is Enemy:
		node.set_meta(&"spot", (node as Enemy).position)


# Everything the map decides about each of its Enemies, in an order of its own. Those that came in while
# _note_spot() listened.
func _enemies_of(dungeon: MapDungeon) -> Array[String]:
	var all: Array[String] = []
	for enemy in dungeon.enemies():
		var walks := enemy.get_node("Movement") as Movement
		all.append("%s at %s, %s Health, speed %s, brings %s, leaves %s, wax %s, keeps %s" % [enemy.scene_file_path,
				enemy.get_meta(&"spot"), enemy.health.max_health, walks.speed, enemy.brings_tougher,
				enemy.drops.resource_path if enemy.drops else "", enemy.has_node("Wax"), enemy == dungeon.keeper])
	all.sort()
	return all


# How far each of its Enemies there now stands from `spot`.
func _distances(dungeon: MapDungeon, spot: Vector3) -> Array[float]:
	var all: Array[float] = []
	for enemy in dungeon.enemies():
		if enemy != dungeon.keeper:
			all.append(enemy.position.distance_to(spot))
	return all


# The Health of `enemy`'s kind.
func _usual_health(enemy: Enemy) -> float:
	var usual: Enemy = autofree((load(enemy.scene_file_path) as PackedScene).instantiate())
	return (usual.get_node("Health") as Health).max_health


func _registered(dungeon: MapDungeon) -> Array[Enemy]:
	return dungeon.enemies().filter(func(enemy: Enemy) -> bool: return enemy.has_node("Wax"))


# Every Dungeon of 40 Seeds keeps the rules of its layout, and has a keeper in its Exit room.
func test_map_dungeons_lay_out_with_a_keeper() -> void:
	for seed in 40:
		var dungeon := _map_dungeon(seed % 3, seed)
		var problems := dungeon.layout.problems()
		assert_true(problems.is_empty(), "Seed %d: %s" % [seed, problems])
		assert_not_null(dungeon.keeper, "Seed %d" % seed)
		var room := dungeon.layout.rooms[dungeon.layout.main_path_length - 1]
		assert_true(room.has_point(Vector2i(floori(dungeon.keeper.position.x), floori(dungeon.keeper.position.z))), "Seed %d" % seed)
		dungeon.free()


func test_enemies_made_later_are_the_ones_made_at_once() -> void:
	var player := Fixture.player(self)
	get_tree().node_added.connect(_note_spot)
	var waited := 0
	for seed in 12:
		var at_once := _map_dungeon(seed % 3, seed)
		var expected := _enemies_of(at_once)
		at_once.free()
		var dungeon := _map_dungeon(seed % 3, seed, true)
		player.global_position = (dungeon.get_node("Entrance") as Node3D).global_position
		waited += expected.size() - dungeon.enemies().size()
		await wait_process_frames(60)
		assert_eq(_enemies_of(dungeon), expected, "Seed %d" % seed)
		dungeon.free()
	get_tree().node_added.disconnect(_note_spot)
	assert_gt(waited, 100, "many were made later")


func test_the_keeper_and_every_enemy_near_the_player_are_there_at_once() -> void:
	for place in 3:
		var at_once := _map_dungeon(place, 7)
		var entrance := (at_once.get_node("Entrance") as Node3D).position
		var near := _distances(at_once, entrance).filter(func(away: float) -> bool: return away <= MapDungeon.NEAR)
		at_once.free()
		var dungeon := _map_dungeon(place, 7, true)
		assert_not_null(dungeon.keeper)
		assert_true(dungeon.keeper.is_inside_tree())
		assert_eq(_distances(dungeon, entrance), near, "the near ones, and no other")
		dungeon.free()


func test_a_player_who_gets_far_at_once_finds_the_enemies_there() -> void:
	var player := Fixture.player(self)
	var dungeon := _map_dungeon(2, 7, true)
	player.global_position = dungeon.keeper.position
	await wait_process_frames(2)
	var there := _distances(dungeon, player.global_position)
	var all := _distances(_map_dungeon(2, 7), player.global_position)
	var is_near := func(away: float) -> bool: return away <= MapDungeon.NEAR
	assert_gt(all.filter(is_near).size(), 4, "enough of them to tell")
	assert_eq(there.filter(is_near).size(), all.filter(is_near).size())
	assert_lt(there.size(), all.size(), "others still wait")


func test_a_pause_holds_the_enemies_still_to_be_made() -> void:
	var player := Fixture.player(self)
	var dungeon := _map_dungeon(2, 7, true)
	player.global_position = (dungeon.get_node("Entrance") as Node3D).global_position
	var before := dungeon.enemies().size()
	get_tree().paused = true
	await wait_process_frames(5)
	assert_eq(dungeon.enemies().size(), before)
	get_tree().paused = false
	await wait_process_frames(60)
	assert_eq(dungeon.enemies().size(), _map_dungeon(2, 7).enemies().size())


# An Enemy as tall as 2 metres, with its shadow, never shows as it is made, on any screen: an iPad's, an
# iPhone's or a wide window, in the Dungeon that shows most.
func test_an_enemy_made_later_is_out_of_the_cameras_view() -> void:
	var game := await _start_depot()
	var sun := (game.world.get_node("Depot/Garden/Sun") as Node3D).global_basis * Vector3.FORWARD
	var from_player := game.camera.global_transform.translated(-game.player.global_position).affine_inverse()
	for aspect: float in [4.0 / 3.0, 16.0 / 9.0, 2622.0 / 1206.0, 21.0 / 9.0]:
		var half := Vector2(aspect, 1.0) * Game.VIEW_HEIGHT / 2.0
		var view := Rect2(-half, half * 2.0).grow(0.4) # half a card to each side
		for turn in 90:
			var foot := Vector3.RIGHT.rotated(Vector3.UP, turn * TAU / 90.0) * MapDungeon.NEAR
			for height: float in [0.0, 0.5, 1.0, 1.5, 2.0]:
				var top := foot + Vector3.UP * height
				var shadow := top + sun * (height / -sun.y)
				for point: Vector3 in [from_player * top, from_player * shadow]:
					if view.has_point(Vector2(point.x, point.y)):
						fail_test("shows at %s, %.2f high, aspect %.2f" % [foot, height, aspect])
						return
	assert_gt(MapDungeon.NEAR, game.map_hud.reach + 1.0, "nor on the maps")


func test_the_exit_opens_once_its_keeper_is_gone() -> void:
	var dungeon := _map_dungeon(1, 1)
	var exit: Area3D = dungeon.get_node("Exit")
	assert_false(exit.monitoring)
	assert_true(dungeon.keeper.has_node("Wax"), "it is a Registered Enemy")
	watch_signals(Sounds)
	dungeon.keeper.sunk.emit()
	assert_true(exit.monitoring)
	assert_signal_emitted_with_parameters(Sounds, "played", [preload("res://sounds/ribbon_tear.tres")])


func test_a_map_dungeon_whose_layout_gives_up_stays_empty() -> void:
	var dungeon: MapDungeon = MAP_DUNGEON.instantiate()
	dungeon.run = MapRun.new(1, 0)
	dungeon.seed = 5
	dungeon.tuning = dungeon.tuning.duplicate() # a copy: the scene's stays as it is
	dungeon.tuning.room_gap = 100 # no room fits this far from every other
	add_child_autofree(dungeon)
	assert_push_error("Seed 5")
	assert_eq(dungeon.enemies().size(), 0)


# As the Console's `collisions` does.
func test_a_map_dungeon_can_leave_the_tree_and_come_back() -> void:
	var dungeon := _map_dungeon(1, 1)
	remove_child(dungeon)
	add_child(dungeon)
	assert_true(dungeon.is_inside_tree())


func test_the_exit_keeper_is_registered_at_both_tiers() -> void:
	for place in 3:
		var dungeon := _map_dungeon(place)
		var factor := 3.6 if dungeon.run.is_floodgate() else 3.0
		assert_almost_eq(dungeon.keeper.health.max_health, _usual_health(dungeon.keeper) * 3.0 * factor, 0.01)
		assert_eq(dungeon.keeper.drops, MapDungeon.ELITE_DROPS)
		assert_gte(_registered(dungeon).size(), 2)


func test_enemy_kinds_join_by_tier() -> void:
	for seed in 20:
		var dungeon := _map_dungeon(seed % 3, seed)
		for kind in dungeon.kinds:
			var rooms := {}
			for enemy in dungeon.enemies():
				if enemy.scene_file_path != kind.enemy.resource_path:
					continue
				assert_lte(kind.tier, dungeon.run.tier(), enemy.name)
				var cell := Vector2i(floori(enemy.position.x), floori(enemy.position.z))
				var room := dungeon.layout.areas_at(cell)[0]
				rooms[room] = rooms.get(room, 0) + 1
			if kind.most_in_room > 0:
				for room: Rect2i in rooms:
					assert_lte(rooms[room] as int, kind.most_in_room, "%s, Seed %d" % [kind.enemy.resource_path, seed])
		dungeon.free()


func test_each_destination_has_its_own_look() -> void:
	var seen: Array[GardenLook] = []
	for place in 3:
		var dungeon := _map_dungeon(place)
		var look := dungeon.look()
		assert_does_not_have(seen, look)
		seen.append(look)
		assert_eq(dungeon.has_node("Quay"), place == MapRun.Place.FERRY)
		assert_eq(dungeon.has_node("Garden"), place != MapRun.Place.FERRY)
		assert_eq(dungeon.has_node("Garden/Signals"), place == MapRun.Place.TOWER)


func test_the_tower_map_and_its_arena_do_not_share_their_wall_placements() -> void:
	var dungeon := _map_dungeon(MapRun.Place.TOWER)
	var arena := (load(dungeon.run.arena()) as PackedScene).instantiate()
	add_child_autofree(arena)
	await wait_process_frames(2)
	for size: String in ["Tall", "Low"]:
		var path := "Garden/Signals/" + size
		var route := (dungeon.get_node(path) as MultiMeshInstance3D).multimesh
		var room := (arena.get_node(path) as MultiMeshInstance3D).multimesh
		assert_ne(route, room)
		assert_gt(room.visible_instance_count, 0)
		assert_gt(route.visible_instance_count, room.visible_instance_count)


# The tile library is every Level's: another paving must not stay behind in it.
func test_a_look_leaves_the_other_levels_paving_alone() -> void:
	var own := (load("res://scenes/dungeon_tiles.tres") as MeshLibrary).get_item_mesh(Dungeon.FLOOR)
	var before := (own.surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"paper") as Texture2D
	var dungeon := _map_dungeon(1)
	var tiles := dungeon.get_node("NavigationRegion3D/Tiles") as GridMap
	var paved := tiles.mesh_library.get_item_mesh(Dungeon.FLOOR).surface_get_material(0) as ShaderMaterial
	assert_eq(paved.get_shader_parameter(&"paper") as Texture2D, dungeon.look().paving)
	assert_eq((own.surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"paper") as Texture2D, before)


func test_death_ends_the_map_and_keeps_what_was_earned() -> void:
	var game := await _start_depot()
	game._open_map(0, 0)
	assert_eq(game.player.character_level.kill_factor, 4)
	game.player.character_level.earn_kill()
	assert_eq(game.player.character_level.experience, 4)
	(game.world.get_node("MapDungeon") as MapDungeon).exit_reached.emit()
	game.player.health.damage(1000.0)
	await wait_physics_frames(ENTER)
	assert_eq((game.world.get_node("MapDungeon") as MapDungeon).run.destination, 0, "dying on the way out counts as dying")
	game._restart_level()
	assert_true(game.world.has_node("Depot"))
	assert_eq(game.progress.clears, [] as Array[int])
	assert_eq(game.player.character_level.experience, 4)
	assert_false(game.player.health.is_dead())


func test_the_pause_menu_leads_back_to_the_depot() -> void:
	var game := await _start_depot()
	game._open_map(1, 0)
	game.pause_menu.open()
	(game.pause_menu.get_node("%Leave") as Button).pressed.emit()
	assert_false(get_tree().paused)
	assert_true(game.world.has_node("Depot"))
	assert_eq(game.progress.clears, [] as Array[int])


# Left while its Enemies are still being made: none of them turns up in the next Level, and those of the
# Dungeon left are out of the tree at once and freed soon after.
func test_leaving_a_dungeon_at_once_leaves_none_of_its_enemies() -> void:
	var game := await _start_depot()
	game.seeds.seed = 3
	game._open_map(0, 0)
	var left: MapDungeon = game.world.get_node("MapDungeon")
	await wait_physics_frames(5) # avoidance pushes them apart by now, and still answers once they left
	var its := left.enemies()
	var whole := _map_dungeon(0, left.seed)
	assert_lt(its.size(), whole.enemies().size(), "some still to be made")
	whole.free()
	game._leave()
	game._open_map(1, 0)
	for enemy in its:
		assert_false(enemy.is_inside_tree())
	var group := Faction.group(Faction.Id.ENEMIES)
	var dungeon: MapDungeon = game.world.get_node("MapDungeon")
	assert_eq(get_tree().get_nodes_in_group(group).size(), dungeon.enemies().size())
	game._leave()
	await wait_process_frames(80)
	assert_eq(get_tree().get_nodes_in_group(group).size(), 0)
	assert_false(is_instance_valid(left))
	for i in its.size():
		assert_false(is_instance_valid(its[i]))


func test_the_game_frees_what_it_left_behind_when_it_goes() -> void:
	var game := await _start_depot()
	game._open_map(0, 0)
	var enemy := (game.world.get_node("MapDungeon") as MapDungeon).enemies()[0]
	game._leave()
	game.get_parent().free()
	assert_false(is_instance_valid(enemy))


func test_dying_while_enemies_are_still_made_ends_the_map_as_ever() -> void:
	var game := await _start_depot()
	game._open_map(0, 0)
	game.player.health.damage(100000.0)
	await wait_process_frames(60)
	var dungeon: MapDungeon = game.world.get_node("MapDungeon")
	assert_eq(dungeon.enemies().size(), get_tree().get_nodes_in_group(Faction.group(Faction.Id.ENEMIES)).size())
	game._restart_level()
	assert_true(game.world.has_node("Depot"))


func test_the_depot_is_safe() -> void:
	var game := await _start_depot()
	assert_eq(get_tree().get_nodes_in_group(Faction.group(Faction.Id.ENEMIES)).size(), 0)


func _start_depot() -> Game:
	var act := FIRST_ACT.instantiate()
	add_child_autofree(act)
	await wait_physics_frames(2)
	var game: Game = act.get_node("Game")
	game.progress.act = 4
	game.change_level((load(Game.DEPOT) as PackedScene).instantiate() as Node3D)
	await wait_physics_frames(2)
	return game
