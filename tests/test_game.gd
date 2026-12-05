extends GutTest
## The main scene, run as the game runs it. Its HUD elements reach the player's Character through
## exports that the game scene sets by node path (the Skill bar HUD's and the pause menu's player,
## and the pause menu's Skill bar HUD), and so does the game scene's own script. A path that leads
## nowhere loads as null without an error: instancing the scene leaves the export null, which the
## assertions catch, and running it catches the errors its nodes log as they get ready. GUT fails a
## test on any engine error or warning too, so these also fail if the main scene logs one as it gets
## ready or in its first physics step. Then changing Levels, step by step.

const SANDBOX := "res://scenes/sandbox.tscn"


func test_the_hud_reaches_the_one_player_of_the_game_scene() -> void:
	var game := _start_game()
	await wait_physics_frames(1)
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


func test_the_game_starts_in_the_sandbox_with_the_seed_line_hidden() -> void:
	var game := _start_game()
	await wait_physics_frames(1)
	assert_eq(game.world.get_child_count(), 2, "the player's Character and one Level")
	assert_eq(game.world.get_child(1).scene_file_path, SANDBOX)
	assert_false(_seed_line(game).visible, "the sandbox has no Seed")


# Rule 20's steps, in order: the old Level out of the tree at once, the player's ball in flight
# freed, the new Level last in World, the player on its Entrance, still and at full Health, and
# the pause menu handed no Seed.
func test_level_changes_to_a_new_sandbox_by_the_steps_of_changing_levels() -> void:
	var game := _start_game()
	await wait_physics_frames(1)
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
	var game := _start_game()
	await wait_physics_frames(1)
	var level := game.world.get_child(1)
	assert_eq(Console.execute("level"), "Usage: level <res:// path>")
	assert_eq(Console.execute("level res://scenes/nowhere.tscn"), "No Level at res://scenes/nowhere.tscn")
	assert_eq(Console.execute("level res://ui/pause_menu.tscn"), "No Level at res://ui/pause_menu.tscn")
	assert_true(level.is_inside_tree(), "still in the same Level")


func _start_game() -> Game:
	var main_scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene") as String)
	var game: Game = main_scene.instantiate()
	add_child_autofree(game)
	return game


func _seed_line(game: Game) -> Label:
	return game.pause_menu.get_node("%Seed")
