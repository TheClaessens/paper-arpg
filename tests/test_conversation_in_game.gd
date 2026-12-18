extends GutTest
## A Conversation in the running game: the main slot pressed within reach of the bunny starts it, the
## HUD hides and comes back, the two Standees face each other, the press that ends it is spent, and a
## Level change from the Console ends it.

const VILLAGER_GARDEN := "res://scenes/villager_garden.tscn"
## Where the bunny stands in the villager garden, and a spot 1 m from it, within its reach.
const BUNNY_AT := Vector3(2.0, 0.0, -2.0)
const NEAR_BUNNY := "tp 1 -2"

var game: Game
var activated: Array[int] = [] # main slot activations: the Attack swinging


func before_each() -> void:
	var main_scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene") as String)
	game = main_scene.instantiate()
	game.seeds.seed = 1
	add_child_autofree(game)
	activated.clear()
	game.player.skill_activated.connect(func(slot: int) -> void: activated.append(slot))
	await wait_physics_frames(1)


func after_each() -> void:
	if Console.is_open(): # a test opened it, or failed with it open
		Console._toggle_panel()
	get_tree().paused = false


## Changes to the villager garden and stands the player 1 m from the bunny, for one physics frame so
## the player's Character finds it within reach. Returns the bunny.
func _beside_the_bunny() -> Villager:
	Console.execute("talk")
	Console.execute(NEAR_BUNNY)
	await wait_physics_frames(1)
	var found := game.world.get_child(1).find_children("*", "Villager", true, false)
	return found[0] as Villager


func _view() -> ConversationView:
	return game.conversation_view


func _push(event: InputEvent) -> void:
	get_viewport().push_input(event, true)


func _pad_a(pressed := true) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = pressed
	return event


func _flip_of(villager_or_player: Node3D) -> bool:
	var sprite := villager_or_player.get_node("Standee/Card/Sprite") as MeshInstance3D
	return (sprite.material_override as ShaderMaterial).get_shader_parameter("flip") == true


func test_the_main_slot_within_reach_starts_the_conversation_and_the_hud_hides() -> void:
	var bunny := await _beside_the_bunny()
	assert_true((bunny.get_node("Hint") as CanvasLayer).visible, "control: the hint shows within reach")
	assert_eq(Console.execute("activate 1"), "activate 1")
	await wait_physics_frames(1)
	assert_true(_view().visible, "the Conversation shows")
	assert_true(get_tree().paused, "the game stops")
	assert_eq(activated, [] as Array[int], "the Attack doesn't swing")
	assert_false(game.skill_bar_hud.visible, "no Skill bar")
	assert_false(game.status_hud.visible, "no Health and Experience")
	assert_false(game.map_hud.visible, "no maps")
	assert_false((bunny.get_node("Hint") as CanvasLayer).visible, "no hint")
	assert_true((game.pause_menu.get_node("%Pause") as Control).visible, "the Pause button stays")
	_view().close()
	assert_false(get_tree().paused, "the game runs again")
	assert_true(game.skill_bar_hud.visible, "the Skill bar is back")
	assert_true(game.status_hud.visible, "Health and Experience are back")
	assert_false(game.map_hud.visible, "no maps outside a Dungeon, as before")


func test_out_of_reach_the_main_slot_activates_the_attack() -> void:
	await _beside_the_bunny()
	Console.execute("tp -2 2")
	await wait_physics_frames(1)
	Console.execute("activate 1")
	await wait_physics_frames(1)
	assert_false(_view().visible, "no Conversation")
	assert_eq(activated, [0] as Array[int], "the Attack swings")


# Edge case 5: the player turns toward the Villager, the Villager toward the player, at once though
# the game is paused, and the player's Facing stays there.
func test_the_two_standees_face_each_other() -> void:
	# Left of the bunny on the ground, so they face right and left: the bunny as placed faces right, so
	# it has to turn.
	var bunny := await _beside_the_bunny()
	var placed := _flip_of(bunny)
	assert_false(placed, "control: the bunny as placed faces right, away from the player")
	game.player.face_toward(Vector3(-9.0, 0.0, -2.0)) # turned away from it first
	var away := _flip_of(game.player)
	Console.execute("activate 1")
	assert_true(_view().visible, "control: talking")
	assert_almost_eq(game.player.facing, Vector3.RIGHT, Vector3.ONE * 0.001, "Facing the bunny")
	assert_ne(_flip_of(game.player), away, "the player's Standee turned")
	assert_ne(_flip_of(bunny), placed, "the bunny's Standee turned")
	assert_ne(_flip_of(bunny), _flip_of(game.player), "the two face opposite ways: toward each other")


# Edge case 2: the press that ends the Conversation is spent on it. It doesn't swing, and doesn't start
# the Conversation again, though the player is still within reach; holding it does nothing more.
func test_the_press_that_ends_it_neither_swings_nor_talks_again() -> void:
	var bunny := await _beside_the_bunny()
	var conversation := Conversation.new()
	conversation.lines.append(Line.new()) # one empty Line: whole at once
	bunny.conversation = conversation
	_push(_pad_a()) # through the game's input, as the Controls hear it
	await wait_physics_frames(1)
	assert_true(_view().visible, "control: the controller's A started it")
	_push(_pad_a(false))
	_push(_pad_a()) # on the whole last Line: ends it
	assert_false(_view().visible, "ended")
	await wait_physics_frames(2)
	await wait_physics_frames(30) # held: a hold would repeat the Attack
	assert_false(_view().visible, "not started again")
	assert_eq(activated, [] as Array[int], "no swing")
	_push(_pad_a(false))
	_push(_pad_a()) # pressed anew
	await wait_physics_frames(1)
	assert_true(_view().visible, "talks again, from the start")
	_push(_pad_a(false))


# Edge case 7: the Pause button stays and does nothing; a click on it is a press of the Conversation.
func test_the_pause_button_does_nothing_while_it_shows() -> void:
	await _beside_the_bunny()
	Console.execute("activate 1")
	var pause := game.pause_menu.get_node("%Pause") as Control
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = pause.get_global_rect().get_center()
	click.pressed = true
	_push(click)
	click = click.duplicate() as InputEventMouseButton
	click.pressed = false
	_push(click)
	assert_false((game.pause_menu.get_node("%Menu") as Control).visible, "no pause menu")
	assert_true(_view().visible, "still talking")


# Edge case 9: with the Console open, `activate 1` within reach starts no Conversation.
func test_with_the_console_open_the_main_slot_starts_no_conversation() -> void:
	await _beside_the_bunny()
	Console._toggle_panel() # open
	Console.execute("activate 1")
	assert_false(_view().visible, "no Conversation")
	Console._toggle_panel() # close
	assert_false(get_tree().paused, "the game runs")


# Edge case 8: a Level change from the Console ends the Conversation; the HUD comes back at once, and
# the game runs once the Console closes.
func test_a_level_change_ends_the_conversation_and_the_game_runs_once_the_console_closes() -> void:
	await _beside_the_bunny()
	Console.execute("activate 1")
	Console._toggle_panel() # open, over the Conversation
	assert_eq(Console.execute("dungeon 42"), "Level res://scenes/dungeon.tscn, Seed 42")
	assert_false(_view().visible, "the Conversation ended")
	assert_true(game.skill_bar_hud.visible, "the Skill bar is back at once")
	assert_true(game.map_hud.visible, "and the maps, in a Dungeon")
	assert_true(get_tree().paused, "the Console still holds the game")
	Console._toggle_panel() # close
	await wait_process_frames(1)
	assert_false(get_tree().paused, "the game runs")


# Edge case 6: hiding the maps keeps the Map overlay as it was.
func test_the_map_overlay_comes_back_on_after_a_conversation() -> void:
	Console.execute("dungeon 42")
	game.map_hud.show_map()
	var overlay := game.map_hud.get_node("Overlay") as Control
	assert_true(overlay.visible, "control: the Map overlay is on")
	var conversation := Conversation.new()
	conversation.lines.append(Line.new())
	assert_true(_view().start(conversation, game.player.portrait, null))
	assert_false(game.map_hud.visible, "the maps hide")
	_view().close()
	assert_true(game.map_hud.visible, "the maps are back")
	assert_true(overlay.visible, "with the Map overlay on")


func test_the_hint_shows_the_main_slots_button_while_a_controller_is_in_use() -> void:
	var bunny := await _beside_the_bunny()
	var button := bunny.get_node("%Button") as Control
	assert_false(button.visible, "touch at the start")
	var stick := InputEventJoypadButton.new()
	stick.button_index = JOY_BUTTON_GUIDE # bound to nothing: only says a controller is in use
	stick.pressed = true
	_push(stick)
	assert_true(button.visible, "the game scene handed it the controller")
	Console.execute("talk") # a new garden, a new bunny
	await wait_physics_frames(1)
	var next := game.world.get_child(1).find_children("*", "Villager", true, false)[0] as Villager
	assert_true((next.get_node("%Button") as Control).visible, "handed on a Level change too")
