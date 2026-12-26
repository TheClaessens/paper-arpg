extends GutTest
## Rounds and the Depot (.scratch/rounds/spec.md): the numbers of each Depth, the Dungeons of a Round, and
## the way through one, from the Depot and back.

const FIRST_ACT := preload("res://scenes/first_act/first_act.tscn")
const ROUND_DUNGEON := preload("res://scenes/rounds/round_dungeon.tscn")
const ENTER := 2 # physics frames for a deferred Level change
const Fixture := preload("res://tests/fixture.gd")


var _real_path := SaveGame.path


func after_each() -> void:
	get_tree().paused = false
	SaveGame.current = null
	SaveGame.path = _real_path


# With `later`, its far Enemies are made after it enters the tree, as in the game.
func _round_dungeon(depth: int, number: int, seal := Round.Seal.NONE, seed := 1, later := false) -> RoundDungeon:
	var round := Round.new(depth, seal)
	round.number = number
	var dungeon: RoundDungeon = ROUND_DUNGEON.instantiate()
	dungeon.round = round
	dungeon.seed = seed
	dungeon.makes_far_later = later
	return add_child_autofree(dungeon)


# Notes where an Enemy is put, before it walks off.
func _note_spot(node: Node) -> void:
	if node is Enemy:
		node.set_meta(&"spot", (node as Enemy).position)


# Everything a Round decides about each of its Enemies, in an order of its own. Those that came in while
# _note_spot() listened.
func _enemies_of(dungeon: RoundDungeon) -> Array[String]:
	var all: Array[String] = []
	for enemy in dungeon.enemies():
		var walks := enemy.get_node("Movement") as Movement
		all.append("%s at %s, %s Health, speed %s, brings %s, leaves %s, wax %s, keeps %s" % [enemy.scene_file_path,
				enemy.get_meta(&"spot"), enemy.health.max_health, walks.speed, enemy.brings_tougher,
				enemy.drops.resource_path if enemy.drops else "", enemy.has_node("Wax"), enemy == dungeon.keeper])
	all.sort()
	return all


# How far each of its Enemies there now stands from `spot`.
func _distances(dungeon: RoundDungeon, spot: Vector3) -> Array[float]:
	var all: Array[float] = []
	for enemy in dungeon.enemies():
		if enemy != dungeon.keeper:
			all.append(enemy.position.distance_to(spot))
	return all


# The Health of `enemy`'s kind.
func _usual_health(enemy: Enemy) -> float:
	var usual: Enemy = autofree((load(enemy.scene_file_path) as PackedScene).instantiate())
	return (usual.get_node("Health") as Health).max_health


func _registered(dungeon: RoundDungeon) -> Array[Enemy]:
	return dungeon.enemies().filter(func(enemy: Enemy) -> bool: return enemy.has_node("Wax"))


# Rule 12.
func test_each_depth_adds_health_and_less_damage() -> void:
	assert_eq(Round.new(1, Round.Seal.NONE).health_factor(), 1.0)
	assert_almost_eq(Round.new(6, Round.Seal.NONE).health_factor(), 2.0, 0.001)
	assert_almost_eq(Round.new(6, Round.Seal.NONE).damage_factor(), 1.4, 0.001)
	assert_almost_eq(Round.new(100, Round.Seal.NONE).damage_factor(), 2.0, 0.001, "never more")


func test_the_console_names_the_seal_of_a_round_only_when_it_has_one() -> void:
	var game := await _start_depot()
	var answer := game._cmd_round(["1"])
	assert_true(answer.ends_with(game._round.heading()), "no Seal at Depth 1")
	answer = game._cmd_round(["2"])
	assert_ne(game._round.seal_line(), "")
	assert_true(answer.ends_with(", " + game._round.seal_line()))


# Rules 17 and 18.
func test_a_depth_keeps_its_seal_until_a_round_is_finished() -> void:
	assert_eq(Round.seal_for(1, 7), Round.Seal.NONE, "none at Depth 1")
	var seen := {}
	for rounds in 40:
		var seal := Round.seal_for(3, rounds)
		assert_eq(seal, Round.seal_for(3, rounds))
		seen[seal] = true
	assert_eq(seen.size(), 4, "every Seal comes, and never none")
	assert_eq(Round.SEAL_NAMES.size(), Round.Seal.size())
	assert_eq(Round.SEAL_LINES.size(), Round.Seal.size())


# Every Dungeon of 40 Seeds keeps the rules of its layout, and has a keeper in its Exit room.
func test_round_dungeons_lay_out_with_a_keeper() -> void:
	for seed in 40:
		var dungeon := _round_dungeon(1 + seed % 11, 1 + seed % 3, Round.Seal.BULK if seed % 2 else Round.Seal.NONE, seed)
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
		var depth: int = [1, 4, 10, 100][seed % 4]
		var seal := Round.seal_for(depth, seed)
		var at_once := _round_dungeon(depth, 1 + seed % 3, seal, seed)
		var expected := _enemies_of(at_once)
		at_once.free()
		var dungeon := _round_dungeon(depth, 1 + seed % 3, seal, seed, true)
		player.global_position = (dungeon.get_node("Entrance") as Node3D).global_position
		waited += expected.size() - dungeon.enemies().size()
		await wait_process_frames(60)
		assert_eq(_enemies_of(dungeon), expected, "Depth %d, Seed %d" % [depth, seed])
		dungeon.free()
	get_tree().node_added.disconnect(_note_spot)
	assert_gt(waited, 100, "many were made later")


func test_the_keeper_and_every_enemy_near_the_player_are_there_at_once() -> void:
	for number: int in [1, 3]:
		var at_once := _round_dungeon(10, number, Round.Seal.BULK, 7)
		var entrance := (at_once.get_node("Entrance") as Node3D).position
		var near := _distances(at_once, entrance).filter(func(away: float) -> bool: return away <= RoundDungeon.NEAR)
		at_once.free()
		var dungeon := _round_dungeon(10, number, Round.Seal.BULK, 7, true)
		assert_not_null(dungeon.keeper)
		assert_true(dungeon.keeper.is_inside_tree())
		assert_eq(dungeon.guardian(), dungeon.keeper if number == 3 else null)
		assert_eq(_distances(dungeon, entrance), near, "the near ones, and no other")
		dungeon.free()


func test_a_player_who_gets_far_at_once_finds_the_enemies_there() -> void:
	var player := Fixture.player(self)
	var dungeon := _round_dungeon(10, 1, Round.Seal.BULK, 7, true)
	player.global_position = dungeon.keeper.position
	await wait_process_frames(2)
	var there := _distances(dungeon, player.global_position)
	var all := _distances(_round_dungeon(10, 1, Round.Seal.BULK, 7), player.global_position)
	var is_near := func(away: float) -> bool: return away <= RoundDungeon.NEAR
	assert_gt(all.filter(is_near).size(), 4, "enough of them to tell")
	assert_eq(there.filter(is_near).size(), all.filter(is_near).size())
	assert_lt(there.size(), all.size(), "others still wait")


func test_a_pause_holds_the_enemies_still_to_be_made() -> void:
	var player := Fixture.player(self)
	var dungeon := _round_dungeon(10, 1, Round.Seal.BULK, 7, true)
	player.global_position = (dungeon.get_node("Entrance") as Node3D).global_position
	var before := dungeon.enemies().size()
	get_tree().paused = true
	await wait_process_frames(5)
	assert_eq(dungeon.enemies().size(), before)
	get_tree().paused = false
	await wait_process_frames(60)
	assert_eq(dungeon.enemies().size(), _round_dungeon(10, 1, Round.Seal.BULK, 7).enemies().size())


# An Enemy as tall as 2 metres, with its shadow, never shows as it is made, on any screen: an iPad's, an
# iPhone's or a wide window, in the Dungeon that shows most.
func test_an_enemy_made_later_is_out_of_the_cameras_view() -> void:
	var game := await _start_depot()
	var sun := (game.world.get_node("Depot/Garden/Sun") as Node3D).global_basis * Vector3.FORWARD
	var from_player := game.camera.global_transform.translated(-game.player.global_position).affine_inverse()
	for aspect: float in [4.0 / 3.0, 16.0 / 9.0, 2622.0 / 1206.0, 21.0 / 9.0]:
		var half := Vector2(aspect, 1.0) * RoundDungeon.GUARDIAN_VIEW / 2.0
		var view := Rect2(-half, half * 2.0).grow(0.4) # half a card to each side
		for turn in 90:
			var foot := Vector3.RIGHT.rotated(Vector3.UP, turn * TAU / 90.0) * RoundDungeon.NEAR
			for height: float in [0.0, 0.5, 1.0, 1.5, 2.0]:
				var top := foot + Vector3.UP * height
				var shadow := top + sun * (height / -sun.y)
				for point: Vector3 in [from_player * top, from_player * shadow]:
					if view.has_point(Vector2(point.x, point.y)):
						fail_test("shows at %s, %.2f high, aspect %.2f" % [foot, height, aspect])
						return
	assert_gt(RoundDungeon.NEAR, game.map_hud.reach + 1.0, "nor on the maps")


# Rule 5.
func test_the_exit_opens_once_its_keeper_is_gone() -> void:
	var dungeon := _round_dungeon(1, 1)
	var exit: Area3D = dungeon.get_node("Exit")
	assert_false(exit.monitoring)
	assert_null(dungeon.guardian(), "no Guardian before the last Dungeon")
	assert_true(dungeon.keeper.has_node("Wax"), "it is a Registered Enemy")
	watch_signals(Sounds)
	dungeon.keeper.sunk.emit()
	assert_true(exit.monitoring)
	assert_signal_emitted_with_parameters(Sounds, "played", [preload("res://sounds/ribbon_tear.tres")])


func test_a_round_dungeon_whose_layout_gives_up_stays_empty() -> void:
	var dungeon: RoundDungeon = ROUND_DUNGEON.instantiate()
	dungeon.round = Round.new(1, Round.Seal.NONE)
	dungeon.seed = 5
	dungeon.tuning = dungeon.tuning.duplicate() # a copy: the scene's stays as it is
	dungeon.tuning.room_gap = 100 # no room fits this far from every other
	add_child_autofree(dungeon)
	assert_push_error("Seed 5")
	assert_eq(dungeon.enemies().size(), 0)


# As the Console's `collisions` does.
func test_a_round_dungeon_can_leave_the_tree_and_come_back() -> void:
	var dungeon := _round_dungeon(1, 1)
	remove_child(dungeon)
	add_child(dungeon)
	assert_true(dungeon.is_inside_tree())


# Rules 6 and 15.
func test_registered_enemies_are_tougher_and_the_guardian_more() -> void:
	var first := _round_dungeon(1, 1)
	assert_almost_eq(first.keeper.health.max_health, _usual_health(first.keeper) * 3.0, 0.01)
	assert_eq(_registered(first).size(), 2, "the keeper and one more")
	first.free()
	var last := _round_dungeon(1, 3)
	var guardian := last.guardian()
	assert_almost_eq(guardian.health.max_health, _usual_health(guardian) * 6.0, 0.01)
	assert_false(guardian.has_node("Stagger"), "never staggered")
	assert_eq(guardian.title, "The Guardian")


func test_every_fifth_depth_has_the_boss_alone_in_the_last_room() -> void:
	var dungeon := _round_dungeon(5, 3)
	assert_eq(dungeon.guardian().title, "The Undelivered")
	assert_almost_eq(dungeon.guardian().health.max_health, _usual_health(dungeon.guardian()) * 1.8, 0.01)
	var room := dungeon.layout.rooms[dungeon.layout.main_path_length - 1]
	var inside := dungeon.enemies().filter(func(enemy: Enemy) -> bool:
		return room.has_point(Vector2i(floori(enemy.position.x), floori(enemy.position.z))))
	assert_eq(inside.size(), 1)


func test_the_other_deeper_rounds_have_a_lone_guardian() -> void:
	for seed in 6:
		var dungeon := _round_dungeon(4, 3, Round.Seal.NONE, seed)
		assert_true(dungeon.guardian().title in ["The Hedge Warden", "The Heron"])
		assert_false(dungeon.guardian().has_node("Wax"))
		dungeon.free()


# Rule 14: each kind from its Depth on, and no more in a room than it allows.
func test_enemy_kinds_join_by_depth() -> void:
	for seed in 20:
		var dungeon := _round_dungeon(1 + seed % 5, 1, Round.Seal.BULK, seed)
		for kind in dungeon.kinds:
			var rooms := {}
			for enemy in dungeon.enemies():
				if enemy.scene_file_path != kind.enemy.resource_path:
					continue
				assert_lte(kind.from_depth, dungeon.round.depth, enemy.name)
				var cell := Vector2i(floori(enemy.position.x), floori(enemy.position.z))
				var room := dungeon.layout.areas_at(cell)[0]
				rooms[room] = rooms.get(room, 0) + 1
			if kind.most_in_room > 0:
				for room: Rect2i in rooms:
					assert_lte(rooms[room] as int, kind.most_in_room, "%s, Seed %d" % [kind.enemy.resource_path, seed])
		dungeon.free()


func test_registered_enemies_and_guardians_leave_better_drops() -> void:
	var first := _round_dungeon(1, 1, Round.Seal.NONE)
	assert_eq(first.keeper.drops, RoundDungeon.ELITE_DROPS)
	assert_eq(_round_dungeon(2, 3, Round.Seal.NONE).guardian().drops, RoundDungeon.BOSS_DROPS)
	assert_eq(_round_dungeon(5, 3, Round.Seal.NONE).guardian().drops, RoundDungeon.GUARDIAN_DROPS)


func test_every_two_depths_look_like_another_place() -> void:
	var seen: Array[GardenLook] = []
	for depth: int in [1, 3, 5, 7]:
		var dungeon := _round_dungeon(depth, 1, Round.Seal.NONE)
		assert_does_not_have(seen, dungeon.look())
		seen.append(dungeon.look())
		assert_eq(_round_dungeon(depth + 1, 2, Round.Seal.NONE).look(), dungeon.look(), "the next Depth's too")
	assert_eq(_round_dungeon(9, 1, Round.Seal.NONE).look(), seen[0], "from the first again")


# The tile library is every Level's: another paving must not stay behind in it.
func test_a_look_leaves_the_other_levels_paving_alone() -> void:
	var own := (load("res://scenes/dungeon_tiles.tres") as MeshLibrary).get_item_mesh(Dungeon.FLOOR)
	var before := (own.surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"paper") as Texture2D
	var dungeon := _round_dungeon(3, 1, Round.Seal.NONE)
	var tiles := dungeon.get_node("NavigationRegion3D/Tiles") as GridMap
	var paved := tiles.mesh_library.get_item_mesh(Dungeon.FLOOR).surface_get_material(0) as ShaderMaterial
	assert_eq(paved.get_shader_parameter(&"paper") as Texture2D, dungeon.look().paving)
	assert_eq((own.surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"paper") as Texture2D, before)


func test_the_seals_do_what_they_say() -> void:
	assert_almost_eq(Round.new(2, Round.Seal.EXPRESS).speed_factor(), 1.25, 0.001)
	assert_lt(Round.new(2, Round.Seal.FRAGILE).health_factor(), 1.0)
	assert_gt(Round.new(2, Round.Seal.FRAGILE).damage_factor(), 1.3)
	assert_eq(Round.new(2, Round.Seal.BULK).more_per_pack(), 2)
	assert_eq(Round.new(2, Round.Seal.REGISTERED).registered(), 3)


# Rules 2, 4, 7: from the Depot through the three Dungeons and back.
func test_a_round_from_the_depot_and_back() -> void:
	var game := await _start_depot()
	var depot: Depot = game.world.get_node("Depot")
	assert_eq((depot.get_node("Next") as RoundStairs).depth, 1)
	assert_eq((depot.get_node("Easier") as RoundStairs).depth, 0, "nothing easier yet")
	(depot.get_node("Next") as RoundStairs).entered.emit()
	for number: int in [1, 2, 3]:
		await wait_physics_frames(ENTER)
		var dungeon: RoundDungeon = game.world.get_node("RoundDungeon")
		assert_eq(dungeon.round.number, number)
		dungeon.keeper.noticed.emit() # the Boss bar shows from then on
		assert_eq(game.boss_bar.visible, number == 3)
		dungeon.exit_reached.emit()
	await wait_physics_frames(ENTER)
	assert_eq(game.progress.deepest, 1)
	assert_eq(game.progress.rounds, 1)
	depot = game.world.get_node("Depot")
	assert_eq((depot.get_node("Next") as RoundStairs).depth, 2)
	assert_eq((depot.get_node("Easier") as RoundStairs).depth, 1)
	assert_eq(game.player.character_level.kill_factor, 1)
	assert_true(game.banner.visible, "says how it went")


# The Dungeon the game made on another thread is the one its Seed gives, and what is made ahead draws no Seed.
func test_a_dungeon_planned_ahead_is_the_one_of_its_seed() -> void:
	var game := await _start_depot()
	var expected := RandomNumberGenerator.new()
	expected.seed = 5
	game.seeds.seed = 5
	for depth: int in [1, 10]:
		game.start_round(depth)
		for number: int in [1, 2, 3]:
			var dungeon: RoundDungeon = game.world.get_node("RoundDungeon")
			assert_eq(dungeon.seed, expected.randi_range(0, 999_999), "the Seeds come as ever")
			assert_eq(game._next_plan == null, number == 3, "none after a Round's last Dungeon")
			var alone := _round_dungeon(depth, number, dungeon.round.seal, dungeon.seed)
			assert_eq(_plan_of(dungeon), _plan_of(alone))
			alone.free()
			if number < 3:
				var ahead := game._next_plan
				game._to_next_round_dungeon()
				assert_eq((game.world.get_node("RoundDungeon") as RoundDungeon).plan, ahead, "it is used")
		game._lose_round()
		assert_null(game._next_plan, "none in the Depot")


func test_a_plan_of_another_seed_or_round_isnt_used() -> void:
	var game := await _start_depot()
	game.start_round(1)
	var ahead := game._next_plan
	game.start_round(10) # the Console can, in a Round
	assert_ne((game.world.get_node("RoundDungeon") as RoundDungeon).plan, ahead)
	ahead = game._next_plan
	game.seeds.seed = 99
	game._to_next_round_dungeon()
	var dungeon: RoundDungeon = game.world.get_node("RoundDungeon")
	assert_ne(dungeon.plan, ahead)
	assert_eq(_plan_of(dungeon), _plan_of(_round_dungeon(10, 2, dungeon.round.seal, dungeon.seed)))


# All a Dungeon's plan says: its cells, its Packs' spots and its navmesh, the one its region has.
func _plan_of(dungeon: RoundDungeon) -> Array:
	var layout := dungeon.layout
	var navmesh := (dungeon.get_node("NavigationRegion3D") as NavigationRegion3D).navigation_mesh
	var all := [layout.floor_cells, layout.wall_cells, layout.rooms, layout.entrance, layout.stairs, navmesh.get_vertices()]
	assert_gt(navmesh.get_polygon_count(), 0)
	for polygon in navmesh.get_polygon_count():
		all.append(navmesh.get_polygon(polygon))
	for pack in layout.packs:
		all.append(pack.spots)
	return all


# Rules 9 and 13.
func test_death_ends_the_round_and_keeps_what_was_earned() -> void:
	var game := await _start_depot()
	game.start_round(4)
	assert_eq(game.player.character_level.kill_factor, 4)
	game.player.character_level.earn_kill()
	assert_eq(game.player.character_level.experience, 4)
	(game.world.get_node("RoundDungeon") as RoundDungeon).exit_reached.emit()
	game.player.health.damage(1000.0)
	await wait_physics_frames(ENTER)
	assert_eq((game.world.get_node("RoundDungeon") as RoundDungeon).round.number, 1, "dying on the way out counts as dying")
	game._restart_level()
	assert_true(game.world.has_node("Depot"))
	assert_eq(game.progress.deepest, 0)
	assert_eq(game.player.character_level.experience, 4)
	assert_false(game.player.health.is_dead())


# Rule 10.
func test_the_pause_menu_leads_back_to_the_depot() -> void:
	var game := await _start_depot()
	game.start_round(1)
	game.pause_menu.open()
	(game.pause_menu.get_node("%Leave") as Button).pressed.emit()
	assert_false(get_tree().paused)
	assert_true(game.world.has_node("Depot"))
	assert_eq(game.progress.rounds, 0)


# Left while its Enemies are still being made: none of them turns up in the next Level, and those of the
# Dungeon left are out of the tree at once and freed soon after.
func test_leaving_a_dungeon_at_once_leaves_none_of_its_enemies() -> void:
	var game := await _start_depot()
	game.seeds.seed = 3 # a Dungeon with 44 Enemies far from its Entrance
	game.start_round(10)
	var left: RoundDungeon = game.world.get_node("RoundDungeon")
	await wait_physics_frames(5) # avoidance pushes them apart by now, and still answers once they left
	var its := left.enemies()
	var whole := _round_dungeon(10, 1, left.round.seal, left.seed)
	assert_lt(its.size(), whole.enemies().size(), "some still to be made")
	whole.free()
	game._to_next_round_dungeon()
	for enemy in its:
		assert_false(enemy.is_inside_tree())
	var group := Faction.group(Faction.Id.ENEMIES)
	var dungeon: RoundDungeon = game.world.get_node("RoundDungeon")
	assert_eq(get_tree().get_nodes_in_group(group).size(), dungeon.enemies().size())
	game._lose_round()
	await wait_process_frames(80)
	assert_eq(get_tree().get_nodes_in_group(group).size(), 0)
	assert_false(is_instance_valid(left))
	for i in its.size():
		assert_false(is_instance_valid(its[i]))


func test_the_game_frees_what_it_left_behind_when_it_goes() -> void:
	var game := await _start_depot()
	game.start_round(10)
	var enemy := (game.world.get_node("RoundDungeon") as RoundDungeon).enemies()[0]
	game._lose_round()
	game.get_parent().free()
	assert_false(is_instance_valid(enemy))


func test_dying_while_enemies_are_still_made_ends_the_round_as_ever() -> void:
	var game := await _start_depot()
	game.start_round(10)
	game.player.health.damage(100000.0)
	await wait_process_frames(60)
	var dungeon: RoundDungeon = game.world.get_node("RoundDungeon")
	assert_eq(dungeon.enemies().size(), get_tree().get_nodes_in_group(Faction.group(Faction.Id.ENEMIES)).size())
	game._restart_level()
	assert_true(game.world.has_node("Depot"))


# Rule 3.
func test_the_depot_is_safe() -> void:
	var game := await _start_depot()
	assert_eq(get_tree().get_nodes_in_group(Faction.group(Faction.Id.ENEMIES)).size(), 0)


# Rule 22: the Act finished, the Save goes on in the Depot, on a Round too.
func test_a_finished_act_goes_on_in_the_depot() -> void:
	var save := SaveGame.new()
	save.act_finished = true
	save.deepest = 3
	SaveGame.current = save
	SaveGame.path = "user://test_rounds_save.json"
	var act := FIRST_ACT.instantiate()
	add_child_autofree(act)
	await wait_physics_frames(2)
	var game: Game = act.get_node("Game")
	assert_eq((game.world.get_node("Depot/Next") as RoundStairs).depth, 4)
	assert_eq((game.world.get_node("Depot/Easier") as RoundStairs).depth, 2)
	game.start_round(4)
	assert_true(SaveGame.read().act_finished)
	DirAccess.remove_absolute(SaveGame.path)


func _start_depot() -> Game:
	var act := FIRST_ACT.instantiate()
	add_child_autofree(act)
	await wait_physics_frames(2)
	var game: Game = act.get_node("Game")
	game.change_level((load(Game.DEPOT) as PackedScene).instantiate() as Node3D)
	await wait_physics_frames(2)
	return game
