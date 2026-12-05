extends GutTest
## The Dungeon's layout (see .scratch/dungeon/spec.md, rules 1–13): the same Seed lays out the same
## Dungeon, and problems() names every rule a layout breaks.

# Assertions compare Variant values.
@warning_ignore_start("unsafe_call_argument")


func _lay_out(seed: int) -> DungeonLayout:
	var layout := DungeonLayout.new()
	layout.lay_out(seed)
	return layout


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
		assert_eq(a.packs[i].enemies, b.packs[i].enemies)


func test_different_seeds_lay_out_different_dungeons() -> void:
	assert_ne(_lay_out(1).floor_cells, _lay_out(2).floor_cells)
