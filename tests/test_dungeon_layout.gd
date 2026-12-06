extends GutTest
## The Dungeon's layout (see .scratch/dungeon/spec.md, rules 1–13): the same Seed lays out the same
## Dungeon, and problems() names every rule a layout breaks. Laid out by the Dungeon scene's tuning.

# Assertions compare Variant values.
@warning_ignore_start("unsafe_call_argument")


var _tuning: DungeonTuning # the Dungeon scene's


func before_all() -> void:
	var dungeon: Dungeon = (load("res://scenes/dungeon.tscn") as PackedScene).instantiate()
	_tuning = dungeon.tuning
	dungeon.free()


func _lay_out(seed: int) -> DungeonLayout:
	var layout := DungeonLayout.new(_tuning)
	layout.lay_out(seed)
	return layout


# 200 Seeds, not 1000: 1000 took about 3 s here (spec, settled edge case C).
func test_200_seeds_lay_out_with_no_problems() -> void:
	for seed in 200:
		var problems := _lay_out(seed).problems()
		if not problems.is_empty():
			fail_test("Seed %d: %s" % [seed, problems])
			return
	pass_test("200 Seeds")


func test_the_same_seed_lays_out_the_same_dungeon() -> void:
	var a := _lay_out(7)
	var b := _lay_out(7)
	assert_eq(a.floor_cells, b.floor_cells)
	assert_eq(a.wall_cells, b.wall_cells)
	assert_eq(a.rooms, b.rooms)
	assert_eq(a.main_path_length, b.main_path_length)
	assert_eq(a.corridors, b.corridors)
	assert_eq(a.entrance, b.entrance)
	assert_eq(a.stairs, b.stairs)
	assert_eq(a.stairs_toward, b.stairs_toward)
	assert_eq(a.packs.size(), b.packs.size())
	for i in a.packs.size():
		assert_eq(a.packs[i].room, b.packs[i].room)
		assert_eq(a.packs[i].centre, b.packs[i].centre)
		assert_eq(a.packs[i].spots, b.packs[i].spots)


# Rule 9: on the north or west wall the stairs show their steps to the camera, never their back.
func test_the_stairs_climb_toward_the_north_or_west_wall() -> void:
	for seed in 200:
		var toward := _lay_out(seed).stairs_toward
		if toward != Vector2i.UP and toward != Vector2i.LEFT:
			fail_test("Seed %d: the stairs climb toward %s" % [seed, toward])
			return
	pass_test("200 Seeds")


func test_different_seeds_lay_out_different_dungeons() -> void:
	assert_ne(_lay_out(1).floor_cells, _lay_out(2).floor_cells)


# problems() catches each rule broken by hand, in a layout that had none.


func _assert_problem(layout: DungeonLayout, text: String) -> void:
	var problems := layout.problems()
	for problem in problems:
		if problem.contains(text):
			pass_test(problem)
			return
	fail_test("no problem says \"%s\": %s" % [text, problems])


func test_a_room_too_small() -> void:
	var layout := _lay_out(1)
	layout.rooms[1] = Rect2i(layout.rooms[1].position, Vector2i(4, 5))
	_assert_problem(layout, "room 1 is (4, 5) cells")


func test_rooms_too_close() -> void:
	var layout := _lay_out(1)
	var last := layout.rooms.size() - 1
	layout.rooms[last] = Rect2i(layout.rooms[0].end.x + 1, layout.rooms[0].position.y, 5, 5)
	_assert_problem(layout, "rooms 0 and %d are too close" % last)


func test_a_corridor_1_wide() -> void:
	var layout := _lay_out(1)
	var corridor := layout.corridors[0]
	if corridor.size.x == 2:
		corridor.size.x = 1
	else:
		corridor.size.y = 1
	layout.corridors[0] = corridor
	_assert_problem(layout, "corridor 0 is")


func test_an_enemy_within_6_m_of_the_entrance() -> void:
	var layout := _lay_out(1)
	layout.packs[0].spots[0] = layout.entrance + Vector2(5.9, 0.0)
	_assert_problem(layout, "too close to the Entrance")


func test_an_exit_room_with_no_pack() -> void:
	var layout := _lay_out(1)
	var kept: Array[DungeonLayout.Pack] = []
	for pack in layout.packs:
		if pack.room != layout.main_path_length - 1:
			kept.append(pack)
	layout.packs = kept
	_assert_problem(layout, "the Exit room has no Pack")


func test_floor_that_is_not_connected() -> void:
	var layout := _lay_out(1)
	var corridor := layout.corridors[0]
	for x in range(corridor.position.x, corridor.end.x):
		for z in range(corridor.position.y, corridor.end.y):
			layout.floor_cells.erase(Vector2i(x, z))
	_assert_problem(layout, "the floor is not connected")


func test_a_half_wall_on_the_wrong_side() -> void:
	var layout := _lay_out(1)
	var cell: Vector2i = layout.wall_cells.find_key(false)
	layout.wall_cells[cell] = true
	_assert_problem(layout, "the wall at %s should be a full wall" % cell)


func test_a_layout_that_cant_be_placed_fails_naming_the_seed() -> void:
	var layout := DungeonLayout.new(_tuning.duplicate()) # a copy: the scene's stays as it is
	layout.tuning.room_gap = 100 # no room fits this far from every other
	assert_false(layout.lay_out(5), "gave up")
	assert_push_error("Seed 5")
