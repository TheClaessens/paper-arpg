extends GutTest
## The game scene, run as the game runs it. Its HUD elements reach the player's Character through
## exports that the game scene sets by node path (the Skill bar HUD's and the pause menu's player,
## and the pause menu's Skill bar HUD), and so does the game scene's own script. A path that leads
## nowhere loads as null without an error: instancing the scene leaves the export null, which the
## assertions catch, and running it catches the errors its nodes log as they get ready. GUT fails a
## test on any engine error or warning too, so these also fail if the game scene logs one as it gets
## ready or in its first physics step. Then changing Levels, step by step.

const Fixture := preload("res://tests/fixture.gd")
const SANDBOX := "res://scenes/sandbox.tscn"
const DUNGEON := "res://scenes/dungeon.tscn"
const VILLAGER_GARDEN := "res://scenes/villager_garden.tscn"
## What every test seeds the game's source of random Seeds with, so the Dungeons they reach are
## the same on every run.
const SEEDS := 1
const PIERCE := preload("res://skills/modifiers/pierce.tres")


func test_the_hud_reaches_the_one_player_of_the_game_scene() -> void:
	var game := await _start_game()
	var players := game.find_children("*", "Player", true, false)
	assert_eq(players.size(), 1, "one player's Character in the running game")
	var player: Player = players[0]
	assert_eq(player.owner, game, "the game scene's own, not a Level's")
	var skill_bar_hud: SkillBarHud = game.get_node("HUD/SkillBarHud")
	var menu: PauseMenu = game.get_node("HUD/PauseMenu")
	assert_eq(skill_bar_hud.player, player, "the Skill bar HUD's player")
	assert_eq(menu.player, player, "the pause menu's player")
	assert_eq(menu.hud, skill_bar_hud, "the pause menu's Skill bar HUD")
	assert_eq(game.player, player, "the game scene's player")
	assert_eq(game.pause_menu, menu, "the game scene's pause menu")
	assert_eq(game.world, player.get_parent(), "the game scene's World")


# Random Seeds come from the game's own source, so a test that seeds it pins them.
func test_the_games_random_seeds_come_from_its_own_source() -> void:
	var expected := RandomNumberGenerator.new()
	expected.seed = SEEDS
	var game := await _start_game()
	assert_eq((game.world.get_child(1) as Dungeon).seed, expected.randi_range(0, 999_999), "the first")
	Console.execute("dungeon")
	assert_eq((game.world.get_child(1) as Dungeon).seed, expected.randi_range(0, 999_999), "the next")


# Rule 23: a random Seed runs from 0 to 999 999.
func test_the_game_starts_in_a_dungeon_and_the_pause_menu_shows_its_seed() -> void:
	var game := await _start_game()
	assert_eq(game.world.get_child_count(), 2, "the player's Character and one Level")
	var dungeon := game.world.get_child(1) as Dungeon
	assert_not_null(dungeon, "a Dungeon")
	assert_between(dungeon.seed, 0, 999_999)
	assert_true(_seed_line(game).visible, "a Dungeon has a Seed")
	assert_eq(_seed_text(game), "Seed %d" % dungeon.seed)
	assert_eq(game.player.global_position, (dungeon.get_node("Entrance") as Node3D).global_position, "on its Entrance")


# .scratch/performance/spec.md, rule 6: the menu hides the world, so the phone needn't draw it.
func test_the_world_is_not_drawn_under_the_pause_menu() -> void:
	var game := await _start_game()
	assert_true(game.view.visible)
	assert_false(OS.low_processor_usage_mode)
	game.pause_menu.open()
	assert_false(game.view.visible)
	assert_true(OS.low_processor_usage_mode, "drawn only when something on it changes")
	game.pause_menu.close()
	assert_true(game.view.visible, "back in play")
	assert_false(OS.low_processor_usage_mode)


func test_skills_change_inside_a_dungeon() -> void:
	var game := await _start_game()
	var player := game.player
	var fireball: Skill = player.get_node("Skills/Fireball")
	fireball.tree = Fixture.FireballTestTree
	player.build.points = 1
	player.build.collection.append(PIERCE)
	assert_eq(player.build.invest(fireball, fireball.tree_nodes()[0]).refusal, "", "investing")
	assert_eq(player.build.take_back(fireball, fireball.tree_nodes()[0]).refusal, "", "taking back")
	assert_eq(player.build.socket_support(fireball, Fixture.socket(fireball), PIERCE).refusal, "", "filling a Socket")


# Rule 20's steps, each checked once the change is done, not their order: the old Level out of
# the tree at once, the player's ball in flight freed, the new Level last in World, the player on
# its Entrance, still and at full Health, and the pause menu handed no Seed.
func test_level_changes_to_a_new_sandbox_with_every_step_of_changing_levels_done() -> void:
	var game := await _start_game()
	var world := game.world
	var player := game.player
	var old_level := world.get_child(1)
	game.pause_menu.show_seed(7) # as if the old Level had one
	player.global_position = Vector3(5.0, 0.0, 3.0)
	player.velocity = Vector3(2.0, 0.0, 1.0)
	player.health.damage(30.0)
	(player.get_node("Skills/Fireball") as Skill).try_activate(Vector3.RIGHT, player.modifiers)
	assert_eq(world.find_children("*", "Projectile", false, false).size(), 1, "a ball in flight")

	assert_eq(Console.execute("level " + SANDBOX), "Level " + SANDBOX)

	assert_false(old_level.is_inside_tree(), "the old Level is out of the tree at once")
	assert_eq(world.find_children("*", "Projectile", false, false).size(), 0, "no ball of the player's left")
	assert_eq(world.get_child_count(), 2, "the player's Character and one Level")
	assert_eq(world.get_child(0), player, "the player's Character first, so it steps first")
	var level := world.get_child(1)
	assert_ne(level, old_level, "a new Level")
	assert_eq(level.scene_file_path, SANDBOX)
	assert_eq(player.global_position, (level.get_node("Entrance") as Node3D).global_position, "on the Entrance")
	assert_eq(player.velocity, Vector3.ZERO, "with no velocity")
	assert_eq(player.health.current, player.health.max_health, "at full Health")
	assert_false(_seed_line(game).visible, "the sandbox has no Seed")
	await wait_physics_frames(1)
	assert_false(is_instance_valid(old_level), "the old Level is freed")


func test_level_refuses_a_path_with_no_level() -> void:
	var game := await _start_game()
	var level := game.world.get_child(1)
	assert_eq(Console.execute("level"), "Usage: level <path>")
	assert_eq(Console.execute("level res://scenes/nowhere.tscn"), "No Level at res://scenes/nowhere.tscn")
	assert_eq(Console.execute("level res://ui/pause_menu.tscn"), "No Level at res://ui/pause_menu.tscn")
	assert_string_contains(Console.execute("level res://scenes/campaign/map_dungeon.tscn"), "map device")
	assert_true(level.is_inside_tree(), "still in the same Level")


func test_a_level_change_keeps_the_cooldown_and_drops_the_early_throw() -> void:
	var game := await _start_game()
	var bar := game.player.skill_bar
	var carrot := bar.skill_in(1)
	carrot.start_cooldown(0.1)
	bar.press(1)
	Console.execute("level " + SANDBOX)
	assert_eq(carrot.cooldown_left, 0.1)
	carrot.cool_down(0.1)
	bar.advance()
	assert_true(carrot.is_ready(), "the old press didn't spend it on arrival")


func test_a_lift_after_changing_level_does_not_throw() -> void:
	var game := await _start_game()
	var bar := game.player.skill_bar
	var carrot := bar.skill_in(1)
	var button := game.skill_bar_hud.get_node("Slot1") as SkillSlotButton
	var controls := game.player.get_node("Controls") as Controls
	for controller: bool in [true, false]:
		carrot.start_cooldown(0.1)
		if controller:
			controls.slot_pressed.emit(1, true)
		else:
			button.touch_started.emit(button.centre())
		Console.execute("level " + SANDBOX)
		carrot.cool_down(0.1)
		controls.slot_released.emit(1)
		button.touch_ended.emit(button.centre())
		bar.advance()
		assert_true(carrot.is_ready())


func test_a_repeat_held_through_a_console_level_change_does_not_resume() -> void:
	var game := await _start_game()
	var bar := game.player.skill_bar
	var attack := bar.skill_in(0)
	var button := game.skill_bar_hud.get_node("Slot0") as SkillSlotButton
	var event := InputEventScreenTouch.new()
	event.position = button.centre()
	event.pressed = true
	get_viewport().push_input(event, true)
	Console._toggle_panel()
	await wait_process_frames(2) # the HUD has observed the pause before changing Levels
	Console.execute("level " + SANDBOX)
	Console._toggle_panel()
	attack.cool_down(attack.cooldown_left)
	await wait_process_frames(2)
	bar.advance()
	assert_true(attack.is_ready(), "the old touch doesn't attack in the new Level")
	event.pressed = false
	get_viewport().push_input(event, true)


func test_a_pause_press_begun_in_the_previous_level_does_not_open_the_courtyard() -> void:
	var game := await _start_game()
	var button := game.pause_menu.get_node("%Pause") as Button
	var at := button.get_global_rect().get_center()
	Fixture.finger(self, at, true)
	Console.execute("level " + SANDBOX)
	Fixture.finger(self, at, false)
	assert_false(get_tree().paused)
	assert_true(button.is_visible_in_tree())


func test_dying_ends_a_movement_touch_and_cancels_the_pending_map_tap() -> void:
	var game := await _start_game()
	var stick := game.get_node("HUD/TouchStick") as TouchStick
	var down := InputEventScreenTouch.new()
	down.position = Vector2(100, 400)
	down.pressed = true
	stick._unhandled_input(down)
	var drag := InputEventScreenDrag.new()
	drag.position = down.position + Vector2.RIGHT * 80.0
	stick._input(drag)
	assert_true(Input.is_action_pressed(&"move_right"))
	var button := game.map_hud.get_node("MapButton") as Button
	var map_touch := InputEventScreenTouch.new()
	map_touch.index = 1
	map_touch.position = button.get_global_rect().get_center()
	map_touch.pressed = true
	get_viewport().push_input(map_touch, true)
	game.player.health.damage(game.player.health.max_health)
	assert_false(Input.is_action_pressed(&"move_right"))
	map_touch.pressed = false
	get_viewport().push_input(map_touch, true)
	assert_false(button.button_pressed)


func test_dungeon_changes_to_a_dungeon_with_that_seed() -> void:
	var game := await _start_game()
	game.player.health.damage(30.0)
	assert_eq(Console.execute("dungeon 42"), "Level %s, Seed 42" % DUNGEON)
	assert_eq(game.world.get_child_count(), 2, "the player's Character and one Level")
	var dungeon := game.world.get_child(1) as Dungeon
	assert_eq(dungeon.seed, 42)
	assert_eq(_seed_text(game), "Seed 42")
	assert_true(_seed_line(game).visible)
	assert_eq(game.player.global_position, (dungeon.get_node("Entrance") as Node3D).global_position, "on its Entrance")
	assert_eq(game.player.health.current, game.player.health.max_health, "at full Health")


# Settled edge case D: with no Seed, a new random one, even while in a Dungeon.
func test_dungeon_with_no_seed_changes_to_a_dungeon_with_a_random_one() -> void:
	var game := await _start_game()
	var old_level := game.world.get_child(1)
	var answer := Console.execute("dungeon")
	var dungeon := game.world.get_child(1) as Dungeon
	assert_ne(dungeon, old_level, "a new Dungeon")
	assert_between(dungeon.seed, 0, 999_999)
	assert_eq(answer, "Level %s, Seed %d" % [DUNGEON, dungeon.seed])
	assert_eq(_seed_text(game), "Seed %d" % dungeon.seed)


func test_dungeon_refuses_a_seed_that_isnt_a_whole_number() -> void:
	var game := await _start_game()
	var level := game.world.get_child(1)
	assert_eq(Console.execute("dungeon forty"), "Usage: dungeon [<seed>]")
	assert_eq(Console.execute("dungeon 1 2"), "Usage: dungeon [<seed>]")
	assert_eq(Console.execute("dungeon -3"), "Usage: dungeon [<seed>]", "a Seed is 0 or more")
	assert_true(level.is_inside_tree(), "still in the same Level")


# The Conversation spec's test Level: `talk` changes to it and answers as `level` does.
func test_talk_changes_to_the_villager_garden() -> void:
	var game := await _start_game()
	assert_eq(Console.execute("talk"), "Level " + VILLAGER_GARDEN)
	var level := game.world.get_child(1)
	assert_eq(level.scene_file_path, VILLAGER_GARDEN)
	assert_eq(level.find_children("*", "Villager", true, false).size(), 1, "the bunny")
	assert_eq(level.find_children("*", "Enemy", true, false).size(), 0, "no Enemies")
	assert_false(_seed_line(game).visible, "no Seed")
	assert_eq(Console.execute("talk now"), "Usage: talk")


# Rule 22: a Dungeon reached by `level` gets a random Seed.
func test_level_gives_a_dungeon_a_random_seed() -> void:
	var game := await _start_game()
	Console.execute("level " + SANDBOX)
	var answer := Console.execute("level " + DUNGEON)
	var dungeon := game.world.get_child(1) as Dungeon
	assert_not_null(dungeon, "a Dungeon")
	assert_between(dungeon.seed, 0, 999_999)
	assert_eq(answer, "Level %s, Seed %d" % [DUNGEON, dungeon.seed])
	assert_true(_seed_line(game).visible)
	assert_eq(_seed_text(game), "Seed %d" % dungeon.seed)


# Rule 21: at the end of the physics step that noticed it, not while the physics engine reports it.
func test_reaching_the_exit_starts_a_new_dungeon_with_a_new_seed() -> void:
	var game := await _start_game()
	Console.execute("dungeon 42")
	var old_dungeon := game.world.get_child(1) as Dungeon
	old_dungeon.exit_reached.emit()
	assert_eq(game.world.get_child(1), old_dungeon, "not yet")
	await wait_physics_frames(1)
	assert_eq(game.world.get_child_count(), 2, "the player's Character and one Level")
	var dungeon := game.world.get_child(1) as Dungeon
	assert_not_null(dungeon, "a Dungeon")
	assert_ne(dungeon, old_dungeon, "a new Dungeon")
	assert_ne(dungeon.seed, 42, "a new Seed")
	assert_eq(_seed_text(game), "Seed %d" % dungeon.seed)
	assert_eq(game.player.global_position, (dungeon.get_node("Entrance") as Node3D).global_position, "on its Entrance")


# Rules 27 and 28: at 0 Health the player dies once, and restart_delay after the sink ends the
# Level restarts, a Dungeon from its own Seed, with the player restored on its Entrance. The test
# waits for the sink, then for two timers of half the game's, started after it.
func test_death_restarts_the_dungeon_with_the_same_seed() -> void:
	var game := await _start_game()
	Console.execute("dungeon 42")
	var old_dungeon := game.world.get_child(1)
	var player := game.player
	var layer := player.collision_layer
	watch_signals(player.health)
	player.global_position += Vector3(1.0, 0.0, 0.0) # off the Entrance
	Console.execute("damage 100")
	await wait_for_signal(player.sunk, 1.0)
	assert_eq(game.world.get_child(1), old_dungeon, "not before the sink ends")
	assert_true(player.health.is_dead(), "still dead")
	await get_tree().create_timer(game.restart_delay / 2.0, false).timeout
	assert_eq(game.world.get_child(1), old_dungeon, "not before restart_delay")
	await get_tree().create_timer(game.restart_delay / 2.0, false).timeout
	assert_signal_emit_count(player.health, "died", 1, "dies once")
	assert_eq(game.world.get_child_count(), 2, "the player's Character and one Level")
	var dungeon := game.world.get_child(1) as Dungeon
	assert_not_null(dungeon, "a Dungeon")
	assert_ne(dungeon, old_dungeon, "rebuilt")
	assert_eq(dungeon.seed, 42, "from its own Seed")
	assert_eq(_seed_text(game), "Seed 42")
	assert_eq(player.global_position, (dungeon.get_node("Entrance") as Node3D).global_position, "on its Entrance")
	assert_eq(player.health.current, player.health.max_health, "at full Health")
	assert_eq(player.collision_layer, layer, "alive again")


# Rule 28: any other Level restarts from its scene file. A death keeps the Character level, the points
# left and each Skill's Ranks (.scratch/shared-points/spec.md).
func test_death_restarts_the_sandbox_from_its_scene_file() -> void:
	var game := await _start_game()
	Console.execute("level " + SANDBOX)
	var old_level := game.world.get_child(1)
	var fireball: Skill = game.player.get_node("Skills/Fireball")
	fireball.tree = Fixture.FireballTestTree
	game.player.character_level.earn(6) # Character level 2, one point, 1 toward 3
	Console.execute("grant 1")
	Console.execute("invest fireball 1")
	game.restart_delay = 0.1
	Console.execute("damage 100")
	await wait_for_signal(game.player.sunk, 1.0)
	await get_tree().create_timer(game.restart_delay, false).timeout # started after the game's own
	var level := game.world.get_child(1)
	assert_ne(level, old_level, "a new sandbox")
	assert_eq(level.scene_file_path, SANDBOX)
	assert_false(game.player.health.is_dead())
	var earned := game.player.character_level
	assert_eq([earned.current, earned.experience, game.player.build.points, fireball.points_held()], [2, 1, 1, 1], "kept")


# Rule 20.5: changing Levels restores the player's Health, even from 0, and a restart the death
# had set going doesn't follow.
func test_changing_levels_restores_a_dead_player() -> void:
	var game := await _start_game()
	game.restart_delay = 0.1
	Console.execute("damage 100")
	Console.execute("level " + SANDBOX)
	var level := game.world.get_child(1)
	assert_eq(game.player.health.current, game.player.health.max_health, "at full Health")
	assert_false(game.player.health.is_dead())
	await wait_seconds(Standee.SINK_TIME + 0.2)
	assert_eq(game.world.get_child(1), level, "no restart")


# Rule 28: a restart belongs to the death that set it going. Restored meanwhile, that restart is
# called off, so a second death waits for its own sink and restart_delay. The delay here is shorter
# than the sink, so a first restart left going would fire during the second sink.
func test_a_second_death_waits_for_its_own_sink_and_delay() -> void:
	var game := await _start_game()
	Console.execute("level " + SANDBOX)
	var player := game.player
	game.restart_delay = Standee.SINK_TIME / 2.0
	Console.execute("damage 100")
	await wait_for_signal(player.sunk, 1.0)
	Console.execute("level " + SANDBOX) # restores the player
	var level := game.world.get_child(1)
	Console.execute("damage 100")
	await wait_for_signal(player.sunk, 1.0)
	assert_eq(game.world.get_child(1), level, "the first death's restart was called off")
	var delay := get_tree().create_timer(game.restart_delay, false) # started after the game's own
	await delay.timeout
	assert_ne(game.world.get_child(1), level, "the second death's restart, after its delay")
	assert_false(player.health.is_dead())


# The map HUD gets the player and the camera from the game scene, and the Level from change_level().
func test_the_map_hud_follows_the_level() -> void:
	var game := await _start_game()
	var map: MapHud = game.get_node("HUD/MapHud")
	assert_eq(game.map_hud, map, "the game scene's map HUD")
	assert_eq(map.player, game.player, "the map HUD's player")
	assert_eq(map.camera, game.player.get_node("Camera"), "the map HUD's camera")
	assert_true(map.visible, "the Dungeon it starts in")
	assert_gt(map.explored.size(), 0, "Explored from the Entrance")
	Console.execute("level " + SANDBOX)
	assert_false(map.visible, "the sandbox")
	assert_eq(map.explored.size(), 0, "nothing Explored")
	Console.execute("dungeon 3")
	assert_true(map.visible, "a Dungeon again")
	assert_gt(map.explored.size(), 0)


# Q12: the Map button and `toggle_map` (Tab, the controller's Back) turn the Map overlay on and off
# while play goes on. The pause menu has no Map tile (.scratch/fox-gear-mvp2/spec.md).
func test_the_map_overlay_turns_on_and_off_in_play() -> void:
	var game := await _start_game()
	var overlay: Control = game.get_node("HUD/MapHud/Overlay")
	var toggles: Array[Callable] = [
		(game.get_node("HUD/MapHud/MapButton") as Button).pressed.emit,
		func() -> void: game.map_hud._unhandled_input(_action(&"toggle_map")),
	]
	for toggle in toggles:
		toggle.call()
		assert_true(overlay.is_visible_in_tree(), "on")
		assert_false(get_tree().paused, "the game keeps running")
		toggle.call()
		assert_false(overlay.visible, "off")


func _action(action: StringName) -> InputEventAction:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	return press


func test_the_skill_slots_badges_follow_the_device_in_use() -> void:
	var game := await _start_game()
	var badge := game.get_node("HUD/SkillBarHud/Badge0") as Control
	assert_false(badge.visible, "touch at the start")
	game.input_device.changed.emit(InputDevice.Device.CONTROLLER)
	assert_true(badge.visible, "handed the controller")
	game.input_device.changed.emit(InputDevice.Device.TOUCH)
	assert_false(badge.visible, "and touch again")


## The game scene, seeded with SEEDS, added and through its first physics step.
func _start_game() -> Game:
	var game_scene: PackedScene = load("res://scenes/game.tscn")
	var game: Game = game_scene.instantiate()
	game.seeds.seed = SEEDS
	add_child_autofree(game)
	await wait_physics_frames(1)
	return game


## The pause menu's Seed pill.
func _seed_line(game: Game) -> Control:
	return game.pause_menu.get_node("%Seed")


## The Seed as the pill reads: "Seed" and the number.
func _seed_text(game: Game) -> String:
	return "Seed " + (game.pause_menu.get_node("%SeedNumber") as Label).text
