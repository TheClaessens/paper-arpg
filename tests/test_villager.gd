extends GutTest
## Villagers: a Standee on the world layer that is no Character, so nothing hits it. Which one the
## player can talk to (Villager.nearest()), and the hint over its head.

const Fixture := preload("res://tests/fixture.gd")
const BunnyScene := preload("res://characters/villager/bunny.tscn")
const ZOMBIE_FRAMES := preload("res://characters/standee/frames/zombie.tres")
# Physics layer bits, as named in project.godot.
const WORLD := 1


func after_each() -> void:
	Engine.time_scale = 1.0 # a test whose swing landed mustn't freeze the next
	get_tree().paused = false


func _bunny_at(spot: Vector3) -> Villager:
	var bunny: Villager = add_child_autofree(BunnyScene.instantiate())
	bunny.global_position = spot
	return bunny


## A bunny at `spot` whose Conversation has `lines` Lines (-1: no Conversation), reaching `reach`.
func _villager(spot: Vector3, lines := 1, reach := 1.6) -> Villager:
	var villager := _bunny_at(spot)
	villager.talk_reach = reach
	villager.conversation = null
	if lines >= 0:
		villager.conversation = Conversation.new()
		for i in lines:
			villager.conversation.lines.append(Line.new())
	return villager


func test_the_bunny_is_a_standee_with_the_hares_print_and_no_character() -> void:
	var bunny := _bunny_at(Vector3.ZERO)
	var node: Node = bunny
	assert_false(node is Character, "not a Character")
	var standee := bunny.get_node("Standee") as Standee
	assert_not_null(standee, "a Standee")
	assert_eq(standee.frames, ZOMBIE_FRAMES, "the hare print the zombie uses")
	for part: String in ["Health", "Hurtbox", "Skills", "Aggro", "Chase"]:
		assert_false(bunny.has_node(part), "no %s" % part)
	assert_eq(bunny.find_children("*", "Area3D", true, false).size(), 0, "nothing a Skill could hit")
	assert_true(bunny.can_talk(), "it has something to say")


# Edge case 13: Characters walk around it and a ball stops on it, as on a pot.
func test_the_bunny_stands_on_the_world_layer_like_a_pot() -> void:
	var bunny := _bunny_at(Vector3.ZERO)
	assert_eq(bunny.collision_layer, WORLD)
	assert_true(bunny is StaticBody3D, "a body that doesn't move")


# Rule 1: no Hurtbox, so neither the swing nor Auto-aim finds it. A zombie in the same place is hit,
# so the test can fail.
func test_the_players_attack_aimed_at_the_bunny_hits_nothing() -> void:
	var player := Fixture.player(self)
	var attack: Attack = player.get_node("Skills/Attack")
	_bunny_at(Vector3(1.0, 0.0, 0.0))
	await wait_physics_frames(2) # the physics world learns where it stands
	var world := player.get_world_3d()
	assert_eq(Hurtbox.around(world, Vector3(1.0, 0.0, 0.0), 0.5, 0xFFFFFFFF).size(), 0, "no Hurtbox there")
	assert_true(attack.try_activate(Vector3.RIGHT, []), "the swing goes")
	assert_eq(Engine.time_scale, 1.0, "no Hit: a Hit would freeze the world")
	Fixture.zombie_at(self, Vector3(-1.0, 0.0, 0.0), true)
	await wait_physics_frames(2)
	attack.cool_down(10.0)
	assert_true(attack.try_activate(Vector3.LEFT, []), "the swing at the zombie goes")
	assert_eq(Engine.time_scale, 0.0, "the zombie is hit")


func test_the_nearest_villager_within_its_own_reach_counts() -> void:
	var near := _villager(Vector3(1.0, 0.0, 0.0))
	var nearer := _villager(Vector3(0.0, 0.0, -0.8))
	var far := _villager(Vector3(3.0, 0.0, 0.0))
	assert_eq(Villager.nearest([near, nearer, far] as Array[Villager], Vector3.ZERO), nearer, "the nearest")
	assert_eq(Villager.nearest([near, far] as Array[Villager], Vector3.ZERO), near)
	assert_null(Villager.nearest([far] as Array[Villager], Vector3.ZERO), "out of reach")
	var long_reach := _villager(Vector3(3.0, 0.0, 0.0), 1, 3.5)
	assert_eq(Villager.nearest([long_reach] as Array[Villager], Vector3.ZERO), long_reach, "its own reach")


func test_reach_is_measured_on_the_ground() -> void:
	var villager := _villager(Vector3(1.5, 0.0, 0.0))
	assert_eq(Villager.nearest([villager] as Array[Villager], Vector3(0.0, 2.0, 0.0)), villager, "height doesn't count")
	assert_null(Villager.nearest([villager] as Array[Villager], Vector3(-0.2, 0.0, 0.0)), "1.7 m on the ground")


# Edge case 10: no Conversation, or one of no Lines, can't be talked to, even nearer than another.
func test_a_villager_with_nothing_to_say_cant_be_talked_to() -> void:
	var silent := _villager(Vector3(0.5, 0.0, 0.0), -1)
	var empty := _villager(Vector3(0.0, 0.0, 0.5), 0)
	var talking := _villager(Vector3(1.0, 0.0, 0.0))
	assert_false(silent.can_talk(), "no Conversation")
	assert_false(empty.can_talk(), "no Lines")
	assert_null(Villager.nearest([silent, empty] as Array[Villager], Vector3.ZERO), "neither")
	assert_eq(Villager.nearest([silent, empty, talking] as Array[Villager], Vector3.ZERO), talking, "the one that talks")


func test_the_hint_shows_while_reached_and_hides_while_the_game_is_paused() -> void:
	var bunny := _bunny_at(Vector3.ZERO)
	var hint := bunny.get_node("Hint") as CanvasLayer
	assert_false(hint.visible, "hidden at the start")
	bunny.show_hint(true)
	assert_true(hint.visible, "shown within reach")
	get_tree().paused = true
	assert_false(hint.visible, "hidden while paused: a Conversation pauses the game")
	get_tree().paused = false
	assert_true(hint.visible, "back once the game runs")
	bunny.show_hint(false)
	assert_false(hint.visible, "hidden out of reach")
	get_tree().paused = true
	get_tree().paused = false
	assert_false(hint.visible, "and not back after a pause")


func test_the_hint_says_talk_and_on_a_controller_shows_the_main_slots_button() -> void:
	var bunny := _bunny_at(Vector3.ZERO)
	assert_eq((bunny.get_node("Hint/Plate/Margin/Row/Word") as Label).text, "Talk")
	var button := bunny.get_node("%Button") as Control
	var letter := bunny.get_node("%Letter") as Label
	assert_eq(letter.text, ButtonBadge.button_name(&"activate_skill_slot_1"), "read from the input map")
	assert_eq(letter.text, "A", "the controller's A, as bound today")
	assert_false(button.visible, "not on touch")
	bunny.show_device(InputDevice.Device.CONTROLLER)
	assert_true(button.visible, "in front of the word on a controller")
	bunny.show_device(InputDevice.Device.TOUCH)
	assert_false(button.visible, "gone again on touch")


func test_the_hint_floats_centred_over_the_villagers_head() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 10.0, 6.0)
	camera.rotation_degrees.x = -60.0
	add_child_autofree(camera)
	camera.make_current()
	var bunny := _bunny_at(Vector3(1.0, 0.0, -1.0))
	bunny.show_hint(true)
	var plate := bunny.get_node("Hint/Plate") as Control
	var head := PixelatedView.on_window(camera, bunny.global_position + Vector3.UP * bunny.hint_height)
	assert_almost_eq(plate.position + Vector2(plate.size.x / 2.0, plate.size.y), head, Vector2.ONE * 0.01,
			"its lower edge's middle on the head")
