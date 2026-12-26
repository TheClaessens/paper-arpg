extends GutTest
## Loading the next scene while the one before it shows (.scratch/performance/spec.md, rules 1 to 3).

const GATE := "res://scenes/first_act/garden_gate.tscn"
const ARCH := "res://scenes/first_act/fallen_arch.tscn"
const FIRST_ACT := preload("res://scenes/first_act/first_act.tscn")


func after_each() -> void:
	LoadAhead.want([])
	LoadAhead.waits = true


# Loads as the game on a screen does, for a test that makes nothing else meanwhile.
func _load_on_another_thread() -> void:
	LoadAhead.waits = false


func test_what_was_wanted_is_taken_once_loaded() -> void:
	_load_on_another_thread()
	LoadAhead.want([ARCH])
	await wait_until(LoadAhead.is_ready, 5.0)
	var scene := LoadAhead.take(ARCH) as PackedScene
	assert_eq(scene.resource_path, ARCH)
	assert_same(LoadAhead.take(ARCH), scene, "taken again, as when a Level restarts")


func test_taking_before_it_is_loaded_waits_for_it() -> void:
	_load_on_another_thread()
	LoadAhead.want([ARCH])
	assert_not_null(LoadAhead.take(ARCH))


func test_a_file_that_was_not_wanted_is_loaded() -> void:
	assert_eq(LoadAhead.take(ARCH).resource_path, ARCH)


func test_a_file_the_game_does_not_have_is_left_out() -> void:
	LoadAhead.want(["", "res://no_such_level.tscn"])
	assert_true(LoadAhead.is_ready())


# Wanted, let go while it loads, and wanted again: loaded all the same.
func test_a_file_let_go_can_be_wanted_again() -> void:
	_load_on_another_thread()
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


# Dying: the Level is still here, so it restarts without reading it again.
func test_the_level_the_player_is_in_is_held_for_a_restart() -> void:
	var act := FIRST_ACT.instantiate()
	add_child_autofree(act)
	var game: Game = act.get_node("Game")
	game.change_level((load(ARCH) as PackedScene).instantiate() as Node3D)
	await wait_until(LoadAhead.is_ready, 5.0)
	assert_true(ResourceLoader.has_cached(ARCH))


# A Save is only text: it can't make the title screen load a file that isn't the game's.
func test_a_save_names_only_the_games_own_files() -> void:
	var save := SaveGame.new()
	save.level = "user://not_ours.tscn"
	assert_eq(save.level_file(), "")
	save.level = GATE
	assert_eq(save.level_file(), GATE)
	save.act_finished = true
	assert_eq(save.level_file(), Game.DEPOT)
