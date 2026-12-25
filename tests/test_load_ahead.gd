extends GutTest
## Loading the next scene while the one before it shows (.scratch/performance/spec.md, rules 1 to 3).

const GATE := "res://scenes/first_act/garden_gate.tscn"
const ARCH := "res://scenes/first_act/fallen_arch.tscn"
const FIRST_ACT := preload("res://scenes/first_act/first_act.tscn")


func after_each() -> void:
	LoadAhead.want([])


func test_what_was_wanted_is_taken_once_loaded() -> void:
	LoadAhead.want([ARCH])
	await wait_until(LoadAhead.is_ready, 5.0)
	var scene := LoadAhead.take(ARCH) as PackedScene
	assert_eq(scene.resource_path, ARCH)
	assert_same(LoadAhead.take(ARCH), scene, "taken again, as when a Level restarts")


func test_taking_before_it_is_loaded_waits_for_it() -> void:
	LoadAhead.want([ARCH])
	assert_not_null(LoadAhead.take(ARCH))


func test_a_file_that_was_not_wanted_is_loaded() -> void:
	assert_eq(LoadAhead.take(ARCH).resource_path, ARCH)


func test_a_file_the_game_does_not_have_is_left_out() -> void:
	LoadAhead.want(["", "res://no_such_level.tscn"])
	assert_true(LoadAhead.is_ready())


# Wanted, let go while it loads, and wanted again: loaded all the same.
func test_a_file_let_go_can_be_wanted_again() -> void:
	LoadAhead.want([ARCH])
	LoadAhead.want([])
	LoadAhead.want([ARCH])
	assert_eq(LoadAhead.take(ARCH).resource_path, ARCH)


# A Level names the next by its file, so that the whole Act isn't in memory from its first Level on.
func test_a_level_does_not_hold_the_next() -> void:
	for dependency in ResourceLoader.get_dependencies(GATE):
		assert_false(dependency.contains(ARCH))
	var act := FIRST_ACT.instantiate()
	add_child_autofree(act)
	await wait_until(LoadAhead.is_ready, 5.0)
	assert_true(ResourceLoader.has_cached(ARCH), "the game scene loaded it ahead")
