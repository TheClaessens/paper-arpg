extends GutTest
## Holding a Skill's button on a controller to aim it (.scratch/controller-aim/spec.md). The buttons and
## sticks are real controller events, so the input map and the Controls are tested with it.

const Fixture := preload("res://tests/fixture.gd")
const Floor := preload("res://tests/floor.gd")
const HudScene := preload("res://ui/skill_bar_hud.tscn")
const ATTACK := JOY_BUTTON_A # Slot 1
const FIREBALL := JOY_BUTTON_X # Slot 2, a Line Skill
const BURROW := JOY_BUTTON_Y # Slot 3, a Spot Skill
const CANCEL := JOY_BUTTON_LEFT_SHOULDER
const FRAME := 1.0 / 60.0

var player: Player
var _floor: NavigationRegion3D
var marker: AimMarker
var asked: Array[Array] = [] # each [slot, aim] the Skill bar asked to activate


func before_each() -> void:
	var camera := Camera3D.new() # screen right is +X on the ground, screen down is +Z
	camera.position = Vector3(0.0, 10.0, 6.0)
	camera.rotation_degrees.x = -60.0
	add_child_autofree(camera)
	camera.make_current()
	_floor = await Floor.add(self, [Rect2(-10, -10, 20, 20)]) # Burrow looks for ground to pop up on
	player = Fixture.player(self)
	player.skill_bar.set_physics_process(false)
	marker = player.get_node("AimMarker")
	asked = []
	player.skill_bar.activation_requested.connect(func(slot: int, aim: Vector3) -> void: asked.append([slot, aim]))


func after_each() -> void:
	await Floor.remove(self, _floor) # first: a Skill still under way leaves things while this waits
	get_tree().paused = false
	for button: JoyButton in [ATTACK, FIREBALL, BURROW, CANCEL]:
		_button(button, false)
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		_stick(axis, 0.0)
	for earth in find_children("*", "DugEarth", false, false):
		earth.free()
	Fixture.free_thrown(self)


func _button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## `seconds` pass for the Player and its Skill bar, a physics step at a time.
func _play_for(seconds: float) -> void:
	for i in maxi(1, roundi(seconds / FRAME)):
		player._physics_process(FRAME)
		player.skill_bar.advance()


func _burrow_range() -> float:
	return player._range_of(player.skill_bar.skill_in(2))


func test_a_quick_press_goes_as_a_tap_does_when_let_go() -> void:
	_button(BURROW, true)
	_play_for(0.1)
	assert_eq(asked, [], "not on the press")
	assert_false(marker.visible, "no aim shows yet")
	_button(BURROW, false)
	_play_for(FRAME)
	assert_eq(asked, [[2, SkillBar.NO_AIM]])


func test_a_quick_press_keeps_the_character_walking() -> void:
	_stick(JOY_AXIS_LEFT_X, 1.0)
	_play_for(0.3)
	_button(FIREBALL, true)
	_play_for(0.1)
	assert_gt(player.velocity.x, 1.0)
	_button(FIREBALL, false)
	_play_for(FRAME)
	assert_eq(asked, [[1, SkillBar.NO_AIM]], "auto-aimed, though the stick is pushed")


func test_a_quick_burrow_while_retreating_goes_away_from_the_last_throw() -> void:
	player.skill_bar.press(1, Vector3.RIGHT)
	_play_for(FRAME)
	_stick(JOY_AXIS_LEFT_X, -1.0)
	_button(BURROW, true)
	_play_for(0.05)
	assert_eq(player.facing, Vector3.RIGHT, "still facing the throw")
	_button(BURROW, false)
	_play_for(FRAME)
	assert_true(player.is_underground)
	assert_almost_eq(player.facing, Vector3.LEFT, Vector3.ONE * 0.01)


func test_an_early_carrot_keeps_the_right_stick_aim_after_letting_go() -> void:
	var carrot := player.skill_named("CarrotThrow")
	player.skill_bar.set_skill(0, carrot)
	carrot.start_cooldown(0.12)
	_stick(JOY_AXIS_RIGHT_X, -1.0)
	_button(ATTACK, true)
	_button(ATTACK, false)
	_stick(JOY_AXIS_RIGHT_X, 0.0)
	_play_for(FRAME)
	assert_eq(asked, [])
	carrot.cool_down(0.12)
	_play_for(FRAME)
	assert_eq(asked.size(), 1)
	assert_almost_eq(player.facing, Vector3.LEFT, Vector3.ONE * 0.01)


func test_a_stick_that_springs_back_before_the_button_still_aims_an_early_throw() -> void:
	var carrot := player.skill_named("CarrotThrow")
	player.skill_bar.set_skill(0, carrot)
	carrot.start_cooldown(0.12)
	_button(ATTACK, true)
	_stick(JOY_AXIS_RIGHT_X, -1.0)
	_play_for(0.05)
	_stick(JOY_AXIS_RIGHT_X, 0.0)
	_stick(JOY_AXIS_LEFT_X, 1.0)
	_play_for(FRAME)
	_button(ATTACK, false)
	carrot.cool_down(0.12)
	_play_for(FRAME)
	assert_eq(asked, [[0, Vector3.LEFT * player._range_of(carrot)]])


func test_an_early_carrot_keeps_the_stick_aim_chosen_after_cooldown() -> void:
	var carrot := player.skill_named("CarrotThrow")
	player.skill_bar.set_skill(0, carrot)
	carrot.start_cooldown(0.12)
	_button(ATTACK, true)
	_play_for(0.12)
	carrot.cool_down(0.12)
	_stick(JOY_AXIS_RIGHT_X, -1.0)
	_play_for(FRAME)
	_stick(JOY_AXIS_RIGHT_X, 0.0)
	_stick(JOY_AXIS_LEFT_X, 1.0)
	_play_for(FRAME)
	assert_false(marker.visible, "still a quick press")
	_button(ATTACK, false)
	_play_for(FRAME)
	assert_eq(asked, [[0, Vector3.LEFT * player._range_of(carrot)]])


func test_an_early_carrot_reads_the_stick_at_lift_between_physics_steps() -> void:
	var carrot := player.skill_named("CarrotThrow")
	player.skill_bar.set_skill(0, carrot)
	carrot.start_cooldown(0.12)
	_button(ATTACK, true)
	_play_for(0.12)
	carrot.cool_down(0.12)
	_stick(JOY_AXIS_RIGHT_X, -1.0)
	_button(ATTACK, false)
	_play_for(FRAME)
	assert_eq(asked, [[0, Vector3.LEFT * player._range_of(carrot)]])


func test_a_ready_carrot_quick_press_sends_no_aim_if_the_stick_is_let_go() -> void:
	player.skill_bar.set_skill(0, player.skill_named("CarrotThrow"))
	_button(ATTACK, true)
	_stick(JOY_AXIS_RIGHT_X, -1.0)
	_play_for(FRAME)
	_stick(JOY_AXIS_RIGHT_X, 0.0)
	_button(ATTACK, false)
	_play_for(FRAME)
	assert_eq(asked, [[0, SkillBar.NO_AIM]])


func test_holding_aims_a_spot_as_far_as_the_left_stick_is_pushed() -> void:
	_button(BURROW, true)
	_stick(JOY_AXIS_LEFT_Y, 0.6) # half way past the deadzone of 0.2
	_play_for(0.3)
	assert_true(marker.visible)
	assert_eq(asked, [], "waits for the button")
	_button(BURROW, false)
	assert_false(marker.visible)
	_play_for(FRAME)
	assert_eq(asked.size(), 1)
	assert_almost_eq(asked[0][1] as Vector3, Vector3(0.0, 0.0, _burrow_range() / 2.0), Vector3.ONE * 0.01)


func test_carrot_rain_and_carrot_patch_aim_alike() -> void:
	for title: String in ["Carrot Patch", "Carrot Rain"]:
		var skill := Fixture.skill_titled(player, title)
		player.skill_bar.set_skill(2, skill)
		asked.clear()
		_button(BURROW, true) # the button of the slot it now sits in
		_stick(JOY_AXIS_LEFT_X, 0.6)
		_play_for(0.3)
		assert_true((marker.get_node("Spot") as Node3D).visible, title)
		_button(BURROW, false)
		_play_for(FRAME)
		assert_eq(asked.size(), 1, title)
		var half := Vector3(player._range_of(skill) / 2.0, 0.0, 0.0)
		assert_almost_eq(asked[0][1] as Vector3, half, Vector3.ONE * 0.01, title)
		_stick(JOY_AXIS_LEFT_X, 0.0)


func test_holding_aims_a_direction_at_the_whole_range_however_far_the_stick() -> void:
	_button(FIREBALL, true)
	_stick(JOY_AXIS_LEFT_X, -0.6)
	_play_for(0.3)
	_button(FIREBALL, false)
	_play_for(FRAME)
	var reach := player._range_of(player.skill_bar.skill_in(1))
	assert_almost_eq(asked[0][1] as Vector3, Vector3(-reach, 0.0, 0.0), Vector3.ONE * 0.01)


func test_the_right_stick_leads_while_it_is_pushed() -> void:
	_button(BURROW, true)
	_stick(JOY_AXIS_LEFT_X, -1.0)
	_stick(JOY_AXIS_RIGHT_X, 1.0)
	_play_for(0.3)
	assert_almost_eq(player.facing, Vector3.RIGHT, Vector3.ONE * 0.01)
	_button(BURROW, false)
	_play_for(FRAME)
	assert_almost_eq(asked[0][1] as Vector3, Vector3(_burrow_range(), 0.0, 0.0), Vector3.ONE * 0.01)


func test_the_character_stands_still_and_turns_while_its_aim_shows() -> void:
	_stick(JOY_AXIS_LEFT_X, 1.0)
	_play_for(0.3)
	_button(BURROW, true)
	_play_for(0.8)
	assert_almost_eq(player.velocity, Vector3.ZERO, Vector3.ONE * 0.01)
	var stood := player.global_position
	_stick(JOY_AXIS_LEFT_X, 0.0)
	_stick(JOY_AXIS_LEFT_Y, -1.0)
	_play_for(0.2)
	assert_almost_eq(player.global_position, stood, Vector3.ONE * 0.01)
	assert_almost_eq(player.facing, Vector3.FORWARD, Vector3.ONE * 0.01)


func test_a_stick_let_go_before_the_button_still_sends_it_that_way() -> void:
	_button(BURROW, true)
	_stick(JOY_AXIS_LEFT_Y, -1.0)
	_play_for(0.3)
	_stick(JOY_AXIS_LEFT_Y, 0.0)
	_play_for(0.2)
	assert_true(marker.visible, "shows where a quick press would go")
	assert_almost_eq(player.facing, Vector3.FORWARD, Vector3.ONE * 0.01, "straight ahead is that way")
	_button(BURROW, false)
	_play_for(FRAME)
	assert_eq(asked, [[2, SkillBar.NO_AIM]])


func test_a_stick_springing_back_as_the_button_is_let_go_keeps_the_aim() -> void:
	_button(BURROW, true)
	_stick(JOY_AXIS_LEFT_X, 1.0)
	_play_for(0.4)
	for push: float in [0.7, 0.4, 0.0]:
		_stick(JOY_AXIS_LEFT_X, push)
		_play_for(FRAME)
	_button(BURROW, false)
	_play_for(FRAME)
	assert_almost_eq(asked[0][1] as Vector3, Vector3(_burrow_range(), 0.0, 0.0), Vector3.ONE * 0.01)


func test_a_stick_eased_back_on_purpose_aims_nearer() -> void:
	_button(BURROW, true)
	_stick(JOY_AXIS_LEFT_X, 1.0)
	_play_for(0.4)
	_stick(JOY_AXIS_LEFT_X, 0.6)
	_play_for(0.2)
	_button(BURROW, false)
	_play_for(FRAME)
	assert_almost_eq(asked[0][1] as Vector3, Vector3(_burrow_range() / 2.0, 0.0, 0.0), Vector3.ONE * 0.01)


func test_lb_cancels_and_the_held_button_does_nothing_more() -> void:
	_button(BURROW, true)
	_stick(JOY_AXIS_LEFT_X, 1.0)
	_play_for(0.3)
	_button(CANCEL, true)
	assert_false(marker.visible)
	_play_for(0.3)
	assert_false(marker.visible, "still held, but no longer aiming")
	assert_gt(player.velocity.x, 1.0, "walks again")
	_button(BURROW, false)
	_play_for(FRAME)
	assert_eq(asked, [])


func test_two_quick_presses_that_overlap_both_count() -> void:
	_button(FIREBALL, true)
	_play_for(0.05)
	_button(BURROW, true)
	_play_for(0.05)
	_button(FIREBALL, false)
	_button(BURROW, false)
	_play_for(FRAME)
	assert_eq(asked, [[1, SkillBar.NO_AIM], [2, SkillBar.NO_AIM]])


func test_the_attack_lets_go_of_the_skill_being_aimed() -> void:
	_button(BURROW, true)
	_stick(JOY_AXIS_LEFT_X, 1.0)
	_play_for(0.3)
	_button(ATTACK, true)
	assert_false(marker.visible)
	_play_for(FRAME)
	assert_eq(asked[0][0] as int, 2, "Burrow goes off where it was aimed")
	assert_almost_eq(asked[0][1] as Vector3, Vector3(_burrow_range(), 0.0, 0.0), Vector3.ONE * 0.01)


func test_a_skill_on_cooldown_starts_no_aim_and_ends_none() -> void:
	assert_true(player.skill_bar.skill_in(1).try_activate(Vector3.RIGHT, player.modifiers))
	_button(BURROW, true)
	_play_for(0.3)
	_button(FIREBALL, true)
	_play_for(0.1)
	assert_eq((player.get_node("ControllerAim") as ControllerAim).slot, 2, "Burrow's aim stays")
	_button(FIREBALL, false)
	assert_true(marker.visible)


func test_the_attack_still_goes_off_on_the_press_and_repeats() -> void:
	_button(ATTACK, true)
	_play_for(FRAME)
	assert_eq(asked.size(), 1)
	player.skill_bar.skill_in(0).cool_down(10.0)
	_play_for(FRAME)
	assert_eq(asked.size(), 2)
	_button(ATTACK, false)
	player.skill_bar.skill_in(0).cool_down(10.0)
	_play_for(FRAME)
	assert_eq(asked.size(), 2)


func test_a_key_still_activates_on_the_press() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	get_viewport().push_input(key, true)
	_play_for(FRAME)
	assert_eq(asked, [[2, SkillBar.NO_AIM]])


func test_a_key_tapped_one_frame_too_soon_is_ignored_then_accepted_in_the_last_nine_frames() -> void:
	var carrot := player.skill_named("CarrotThrow")
	player.skill_bar.set_skill(2, carrot)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	for remaining: int in [10, 9]:
		carrot.start_cooldown(carrot.cooldown)
		for i in 90 - remaining:
			carrot.cool_down(FRAME)
		key.pressed = true
		get_viewport().push_input(key, true)
		key.pressed = false
		get_viewport().push_input(key, true)
		_play_for(FRAME)
		assert_eq(asked, [])
		carrot.cool_down(0.2)
		_play_for(FRAME)
		assert_eq(asked.size(), 1 if remaining == 9 else 0)


func test_a_pause_a_death_and_a_changed_slot_end_the_aim() -> void:
	var ends: Array[Callable] = [
		func() -> void:
			get_tree().paused = true
			get_tree().paused = false,
		func() -> void: player.skill_bar.set_skill(2, player.get_node("Skills/Sprout") as Skill),
		func() -> void: Input.joy_connection_changed.emit(0, false),
		func() -> void: Console.execute("damage 1000"),
	]
	for end in ends:
		_button(BURROW, true)
		_play_for(0.3)
		assert_true(marker.visible)
		end.call()
		assert_false(marker.visible)
		_button(BURROW, false)
		player.skill_bar.advance()
	assert_eq(asked, [])


func test_within_reach_of_a_villager_the_main_slot_talks_on_the_press() -> void:
	watch_signals(player.skill_bar)
	player.skill_bar.set_skill(0, player.get_node("Skills/Burrow") as Skill)
	player.skill_bar.main_slot_uses = true
	_button(ATTACK, true)
	assert_signal_emitted(player.skill_bar, "use_requested")
	assert_eq((player.get_node("ControllerAim") as ControllerAim).slot, SkillBar.NONE)


func test_a_press_from_out_of_reach_is_still_the_skills_once_within_reach() -> void:
	watch_signals(player.skill_bar)
	player.skill_bar.set_skill(0, player.get_node("Skills/Burrow") as Skill)
	_button(ATTACK, true)
	_play_for(0.1)
	player.skill_bar.main_slot_uses = true
	_button(ATTACK, false)
	player.skill_bar.advance()
	assert_signal_not_emitted(player.skill_bar, "use_requested")
	assert_eq(asked, [[0, SkillBar.NO_AIM]])


func test_the_hud_shows_how_to_cancel_only_while_an_aim_shows() -> void:
	var hud: SkillBarHud = HudScene.instantiate()
	hud.player = player
	add_child_autofree(hud)
	var hint: Control = hud.get_node("CancelHint")
	_button(BURROW, true)
	_play_for(0.1)
	hud._process(FRAME)
	assert_false(hint.visible, "a quick press so far")
	_play_for(0.2)
	hud._process(FRAME)
	assert_true(hint.visible)
	assert_eq((hint.get_node("Badge/%Name") as Label).text, "LB")
	_button(CANCEL, true)
	hud._process(FRAME)
	assert_false(hint.visible)
