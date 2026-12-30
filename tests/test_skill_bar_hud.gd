extends GutTest
## Touch on the Skill bar HUD: a tap activates a Skill auto-aimed, a drag from where the thumb landed
## aims it by hand, and dragging back onto the slot cancels it. Wherever on the button the thumb
## lands, a small wobble is still a tap.

const Fixture := preload("res://tests/fixture.gd")
const HudScene := preload("res://ui/skill_bar_hud.tscn")

var hud: SkillBarHud
var player: Player
var main: SkillSlotButton # Slot0's: the Attack, which repeats while held
var button: SkillSlotButton # Slot1's: Fireball
var aims: Array[Vector3] = []


func before_each() -> void:
	var camera := Camera3D.new() # aim_from_drag reads screen axes from it
	camera.position = Vector3(0.0, 10.0, 6.0)
	camera.rotation_degrees.x = -60.0
	add_child_autofree(camera)
	camera.make_current()
	player = Fixture.player(self)
	hud = HudScene.instantiate()
	hud.player = player
	add_child_autofree(hud)
	main = hud.get_node("Slot0")
	button = hud.get_node("Slot1")
	aims = []
	player.skill_bar.activation_requested.connect(func(_slot: int, aim: Vector3) -> void: aims.append(aim))


func after_each() -> void:
	Fixture.free_thrown(self)
	get_tree().paused = false


## `seconds` pass: the player's Skills cool down (as each does in its own physics step), then
## its Skill bar works through its presses and holds.
func _elapse(seconds: float) -> void:
	for skill in player.skills:
		skill.cool_down(seconds)
	player.skill_bar.advance()


## A touch that lands at `from` (relative to the button's centre), moves through `path`, lifts at
## the last point; then one physics step.
func _touch(from: Vector2, path: Array[Vector2]) -> void:
	var centre := button.centre()
	button.touch_started.emit(centre + from)
	for at in path:
		button.touch_moved.emit(centre + at)
	button.touch_ended.emit(centre + (path[-1] if path else from))
	_elapse(0.016)


func test_an_off_centre_tap_with_a_wobble_is_still_a_tap() -> void:
	_touch(Vector2(20.0, 0.0), [Vector2(23.0, 2.0)] as Array[Vector2])
	assert_eq(aims, [SkillBar.NO_AIM] as Array[Vector3], "auto-aimed")


func test_a_displaced_lift_aims_even_if_no_drag_was_delivered() -> void:
	var at := button.centre()
	_push_touch(at, true)
	_push_touch(at + Vector2.LEFT * 120.0, false)
	_elapse(0.016)
	assert_eq(aims.size(), 1)
	assert_true(aims[0].is_finite(), "the lift gives the aim if the last drag was coalesced")


func test_dragging_back_onto_the_slot_cancels() -> void:
	_touch(Vector2.ZERO, [Vector2(-120.0, 0.0), Vector2(2.0, 0.0)] as Array[Vector2])
	assert_eq(aims, [] as Array[Vector3])


func test_returning_to_the_slot_crosses_out_line_and_spot_until_aimed_again() -> void:
	var cancel := player.get_node("AimMarker/Cancel") as MeshInstance3D
	assert_true(cancel.get_instance_shader_parameter(&"crossed") as bool)
	for slot: SkillSlotButton in [button, hud.get_node("Slot2")]:
		var at := slot.centre()
		_push_touch(at, true)
		_push_drag(at + Vector2.LEFT * 120.0)
		assert_false(cancel.is_visible_in_tree())
		_push_drag(at)
		assert_true(cancel.is_visible_in_tree(), "even with no direction left")
		_push_drag(at + Vector2.UP * 120.0)
		assert_false(cancel.is_visible_in_tree())
		assert_true(_aim_marker_shows())
		_push_drag(at + Vector2.RIGHT * 5.0)
		assert_true(cancel.is_visible_in_tree())
		_push_touch(at, false)
		assert_false(cancel.is_visible_in_tree())
	_elapse(0.016)
	assert_eq(aims, [])


func test_a_carrot_drag_can_start_early_and_waits_for_the_cooldown() -> void:
	var carrot := player.skill_named("CarrotThrow")
	player.skill_bar.set_skill(1, carrot)
	carrot.start_cooldown(0.15)
	_touch(Vector2.ZERO, [Vector2(120.0, 0.0)])
	_touch(Vector2.ZERO, [])
	assert_eq(aims, [], "no early activation")
	_elapse(0.15)
	_elapse(2.0)
	assert_eq(aims, [Vector3.RIGHT * player._range_of(carrot)] as Array[Vector3], "one throw along the drag")


func test_an_early_drag_does_not_throw_after_a_pause() -> void:
	var carrot := player.skill_named("CarrotThrow")
	player.skill_bar.set_skill(1, carrot)
	carrot.start_cooldown(0.15)
	button.touch_started.emit(button.centre())
	button.touch_moved.emit(button.centre() + Vector2.RIGHT * 120.0)
	assert_true(_aim_marker_shows())
	get_tree().paused = true
	get_tree().paused = false
	button.touch_ended.emit(button.centre() + Vector2.RIGHT * 120.0)
	_elapse(0.2)
	assert_eq(aims, [])


func test_the_touch_command_taps_or_drags_a_slot() -> void:
	assert_eq(Console.execute("touch 2"), "touch 2")
	_elapse(0.016)
	_elapse(5.0) # past Fireball's cooldown
	assert_eq(Console.execute("touch 2 -40 0"), "touch 2 by -40 0")
	_elapse(0.016)
	assert_eq(aims.size(), 2)
	assert_false(aims[0].is_finite(), "a tap: auto-aimed")
	assert_true(aims[1].is_finite(), "a drag: aimed by hand")


func test_a_second_finger_on_another_slot_leaves_a_hold_alone() -> void:
	main.touch_started.emit(main.centre())
	button.touch_started.emit(button.centre()) # a second finger lands on the Fireball
	main.touch_moved.emit(main.centre() + Vector2(2.0, 0.0)) # the first only wobbles
	_elapse(0.016)
	_elapse(0.4) # the Attack's Cooldown ends: the hold repeats it
	assert_eq(aims, [SkillBar.NO_AIM, SkillBar.NO_AIM] as Array[Vector3], "still auto-aimed, not steered")


func test_a_held_attack_does_not_hide_another_fingers_aim() -> void:
	main.touch_started.emit(main.centre())
	button.touch_started.emit(button.centre())
	button.touch_moved.emit(button.centre() + Vector2(0, -120))
	assert_true(_aim_marker_shows(), "Fireball drag appears")
	main.touch_moved.emit(main.centre() + Vector2(2, 0))
	assert_true(_aim_marker_shows(), "the Attack's return to Auto-aim leaves Fireball's marker")
	main.touch_ended.emit(main.centre())
	assert_true(_aim_marker_shows(), "lifting the Attack thumb leaves it too")
	button.touch_ended.emit(button.centre() + Vector2(0, -120))
	assert_false(_aim_marker_shows())


func _push_touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = at
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _push_drag(to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = to
	get_viewport().push_input(event, true)


func _aim_marker_shows() -> bool:
	return (player.get_node("AimMarker") as Node3D).visible


func test_a_touch_the_system_cancels_mid_aim_activates_nothing() -> void:
	_push_touch(button.centre(), true)
	_push_drag(button.centre() + Vector2(-120.0, 0.0))
	assert_true(_aim_marker_shows(), "control: the drag is being aimed")
	_push_touch(Vector2(-1, -1), false) # how iOS reports a touch the system cancels
	_elapse(0.016)
	assert_eq(aims, [] as Array[Vector3])
	assert_false(_aim_marker_shows())


func test_losing_focus_lets_go_of_a_held_thumb() -> void:
	_push_touch(main.centre(), true)
	_elapse(0.016)
	assert_eq(aims.size(), 1, "control: the press activated it")
	hud.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT) # to the HUD alone, not the Skill bar
	_elapse(0.5)
	assert_eq(aims.size(), 1)


func test_a_thumb_held_through_a_pause_repeats_once_play_resumes() -> void:
	main.touch_started.emit(main.centre())
	_elapse(0.016)
	assert_eq(aims.size(), 1, "control: the press activated it")
	main.touch_moved.emit(main.centre() + Vector2(-40.0, 0.0)) # past the deadzone: it steers
	get_tree().paused = true # the Skill bar lets go of every slot it holds
	assert_false(_aim_marker_shows(), "pause hides the marker even if the thumb is still down")
	get_tree().paused = false
	await wait_process_frames(1) # the HUD sees play resume
	_elapse(0.5) # the Attack's Cooldown ends: the hold repeats it
	assert_eq(aims.size(), 2, "the thumb still holds it")
	assert_true(aims[1].is_finite(), "steered as before the pause")


func test_a_lift_during_a_pause_activates_nothing() -> void:
	button.touch_started.emit(button.centre())
	button.touch_moved.emit(button.centre() + Vector2(-120.0, 0.0))
	assert_true(_aim_marker_shows(), "control: the drag is being aimed")
	get_tree().paused = true
	button.touch_ended.emit(button.centre() + Vector2(-120.0, 0.0))
	get_tree().paused = false
	_elapse(0.016)
	assert_eq(aims, [] as Array[Vector3])


func test_a_console_pause_ends_an_aim_even_if_no_paused_frame_runs() -> void:
	var at := button.centre()
	_push_touch(at, true)
	_push_drag(at + Vector2.LEFT * 120.0)
	assert_true(_aim_marker_shows())
	Console._toggle_panel()
	Console._toggle_panel()
	_push_touch(at + Vector2.LEFT * 120.0, false)
	_elapse(0.016)
	assert_false(_aim_marker_shows())
	assert_true(aims.is_empty())


func test_a_skill_changed_under_an_aim_activates_nothing() -> void:
	button.touch_started.emit(button.centre())
	button.touch_moved.emit(button.centre() + Vector2(-120.0, 0.0))
	player.skill_bar.set_skill(1, player.skill_bar.skill_in(0)) # the Attack, as the Skill drawer would
	assert_false(_aim_marker_shows(), "hidden as the Skill changes, before the thumb lifts")
	button.touch_ended.emit(button.centre() + Vector2(-120.0, 0.0))
	_elapse(0.016)
	assert_eq(aims, [] as Array[Vector3])
	assert_false(_aim_marker_shows())


func test_a_slot_emptied_under_an_aim_activates_nothing() -> void:
	button.touch_started.emit(button.centre())
	button.touch_moved.emit(button.centre() + Vector2(-120.0, 0.0))
	player.skill_bar.set_skill(1, null)
	button.touch_moved.emit(button.centre() + Vector2(-130.0, 0.0))
	button.touch_ended.emit(button.centre() + Vector2(-130.0, 0.0))
	_elapse(0.016)
	assert_eq(aims, [] as Array[Vector3])


func test_a_skill_changed_under_a_held_thumb_ends_the_hold() -> void:
	main.touch_started.emit(main.centre())
	_elapse(0.016)
	assert_eq(aims.size(), 1, "control: the press activated it")
	player.skill_bar.set_skill(0, player.skill_bar.skill_in(0)) # chosen again in the Skill drawer: still a change
	_elapse(0.5) # the Attack's Cooldown ends: a hold would repeat it
	assert_eq(aims.size(), 1, "the hold ended")


# One thumb per slot: each slot's hold and aim belong to the thumb that landed on it.

func test_each_lift_ends_its_own_hold() -> void:
	player.skill_bar.set_skill(2, player.skill_bar.skill_in(0)) # the Attack also in slot 2
	var slots: Array[int] = []
	player.skill_bar.activation_requested.connect(func(slot: int, _aim: Vector3) -> void: slots.append(slot))
	var also: SkillSlotButton = hud.get_node("Slot2")
	main.touch_started.emit(main.centre())
	also.touch_started.emit(also.centre()) # a second thumb holds the Attack's other slot
	_elapse(0.016)
	main.touch_ended.emit(main.centre())
	also.touch_ended.emit(also.centre())
	var before := slots.size()
	_elapse(0.5)
	_elapse(0.5)
	assert_eq(slots.slice(before), [] as Array[int], "no activation after both lifts, from any slot")


func test_a_second_aiming_thumb_is_ignored() -> void:
	player.skill_bar.set_skill(2, player.get_node("Skills/Fireball") as Skill) # Fireball also in slot 2
	var slots: Array[int] = []
	player.skill_bar.activation_requested.connect(func(slot: int, _aim: Vector3) -> void: slots.append(slot))
	var also: SkillSlotButton = hud.get_node("Slot2")
	var aimed_to := button.centre() + Vector2(60.0, 0.0)
	button.touch_started.emit(button.centre())
	button.touch_moved.emit(aimed_to)
	also.touch_started.emit(also.centre()) # a second thumb taps the other slot
	also.touch_ended.emit(also.centre())
	_elapse(0.016)
	assert_true(_aim_marker_shows(), "the first thumb keeps the aim")
	assert_eq(slots, [] as Array[int], "nothing activated yet")
	button.touch_ended.emit(aimed_to)
	_elapse(0.016)
	assert_eq(slots, [1] as Array[int], "the first thumb's lift activates its own slot")
	assert_almost_eq(aims[0], Vector3(10.0, 0.0, 0.0), Vector3.ONE * 0.001, "10 units to screen right: Fireball's Range along the drag")


func test_a_drag_back_to_where_it_began_is_a_tap() -> void:
	_touch(Vector2.ZERO, [Vector2(30.0, 0.0), Vector2.ZERO] as Array[Vector2])
	assert_eq(aims, [SkillBar.NO_AIM] as Array[Vector3], "auto-aimed, as a tap is")


func test_a_drag_off_the_slot_and_back_to_where_it_began_cancels() -> void:
	_touch(Vector2.ZERO, [Vector2(120.0, 0.0), Vector2.ZERO] as Array[Vector2])
	assert_eq(aims, [] as Array[Vector3], "back on the slot after leaving it: cancelled")


# A thumb that lands while a Skill cools down is passed on, as a held key is.

func test_a_thumb_held_through_the_cooldown_repeats_when_it_ends() -> void:
	main.touch_started.emit(main.centre()) # the Attack: a 0.4 s Cooldown
	main.touch_ended.emit(main.centre())
	_elapse(0.016)
	assert_eq(aims.size(), 1, "control: the first tap activated it")
	main.touch_started.emit(main.centre()) # a tap during the Cooldown
	main.touch_ended.emit(main.centre())
	_elapse(0.5) # the Cooldown has ended
	assert_eq(aims.size(), 1, "a tap during the Cooldown activates nothing, even once it has ended")
	main.touch_started.emit(main.centre())
	main.touch_ended.emit(main.centre())
	_elapse(0.016)
	assert_eq(aims.size(), 2, "a fresh Cooldown starts")
	main.touch_started.emit(main.centre()) # a thumb that lands during it and stays
	_elapse(0.2)
	assert_eq(aims.size(), 2, "nothing while the Cooldown runs")
	_elapse(0.3)
	assert_eq(aims.size(), 3, "activated the moment the Cooldown ends")


func test_a_skill_that_waits_for_the_lift_shows_no_aim_while_cooling_down() -> void:
	button.touch_started.emit(button.centre())
	button.touch_ended.emit(button.centre())
	_elapse(0.016)
	assert_eq(aims.size(), 1, "control: the tap activated Fireball")
	button.touch_started.emit(button.centre()) # lands again during the Cooldown
	button.touch_moved.emit(button.centre() + Vector2(-120.0, 0.0))
	assert_false(_aim_marker_shows(), "no aim for a Skill that can't be activated now")
	_elapse(5.0) # the Cooldown has ended
	button.touch_ended.emit(button.centre() + Vector2(-120.0, 0.0))
	_elapse(0.016)
	assert_eq(aims.size(), 1, "the lift activates nothing")


func test_a_skill_that_waits_for_the_lift_and_cant_be_paid_for_starts_no_aim() -> void:
	player.modifiers.append(preload("res://skills/modifiers/placeholder_health_cost.tres")) # Fireball costs 10
	player.health.damage(player.health.max_health - 10.0) # exactly the cost left
	button.touch_started.emit(button.centre())
	button.touch_moved.emit(button.centre() + Vector2(-120.0, 0.0))
	assert_false(_aim_marker_shows(), "no aim for a Skill that can't be paid for")
	button.touch_ended.emit(button.centre() + Vector2(-120.0, 0.0))
	_elapse(0.016)
	assert_eq(aims, [] as Array[Vector3], "the lift activates nothing")


func test_a_ready_slot_marks_an_unaffordable_health_cost() -> void:
	player.modifiers.append(preload("res://skills/modifiers/placeholder_health_cost.tres"))
	player.health.damage(player.health.max_health - 10.0)
	button._process(0.1)
	var cost_mark := button.get_node("Face/CostMark") as Control
	assert_true(cost_mark.visible)
	player.health.heal(1.0)
	button._process(0.1)
	assert_false(cost_mark.visible)


func test_the_hud_uses_the_shared_fan_and_reserves_disjoint_pick_up_and_undo_targets() -> void:
	var screen := SubViewport.new()
	add_child_autofree(screen)
	hud.reparent(screen)
	for viewport_size: Vector2i in [Vector2i(1136, 640), Vector2i(1409, 648), Vector2i(1136, 852)]:
		screen.size = viewport_size
		hud._layout()
		hud.show_device(InputDevice.Device.CONTROLLER)
		var inside := SafeArea.within_margin(hud)
		var fan := SkillFan.centers(inside)
		var pick_up_at := SkillFan.pick_up_center(inside)
		var undo_at := SkillFan.undo_center(inside)
		var undo := Rect2(undo_at - SkillFan.UNDO_SIZE / 2.0, SkillFan.UNDO_SIZE)
		assert_eq(hud.pick_up.size, Vector2.ONE * SkillFan.PICK_UP_DIAMETER)
		assert_eq(hud.pick_up.get_rect().get_center(), pick_up_at)
		assert_true(inside.encloses(hud.pick_up.get_rect()))
		assert_true(inside.encloses((hud.get_node("PickUpBadge") as Control).get_rect()))
		assert_true(inside.encloses(undo))
		for slot in SkillBar.SLOTS:
			var slot_button := hud.get_node("Slot%d" % slot) as SkillSlotButton
			var radius := SkillFan.diameter(slot) / 2.0
			assert_eq(slot_button.centre(), fan[slot])
			assert_eq(slot_button.size, Vector2.ONE * radius * 2.0)
			assert_true(inside.encloses(slot_button.get_rect()))
			assert_true(inside.encloses(_badge(slot).get_rect()))
			assert_gt(fan[slot].distance_to(pick_up_at), radius + SkillFan.PICK_UP_DIAMETER / 2.0)
			assert_false(undo.intersects(slot_button.get_rect()))
			for other in range(slot):
				assert_gt(fan[slot].distance_to(fan[other]), radius + SkillFan.diameter(other) / 2.0)


func test_the_reference_fan_leaves_an_eight_unit_gap_above_undo() -> void:
	var inside := Rect2(24, 24, 1088, 592)
	assert_eq(SkillFan.centers(inside), [Vector2(973, 476), Vector2(811, 494), Vector2(836, 390),
			Vector2(918, 325), Vector2(1020, 323)] as Array[Vector2])
	assert_eq(SkillFan.pick_up_center(inside), Vector2(1060, 409))
	var undo_top := SkillFan.undo_center(inside).y - SkillFan.UNDO_SIZE.y / 2.0
	assert_eq(undo_top - (SkillFan.centers(inside)[0].y + SkillFan.diameter(0) / 2.0), 8.0)


func test_the_fan_and_pick_up_clear_an_asymmetric_phone_notch() -> void:
	var inside := SafeArea.inner(Vector2(1409, 648), Vector2(2622, 1206),
			Rect2(134, 30, 2456, 1128)).grow(-24.0)
	var fan := SkillFan.centers(inside)
	for slot in SkillBar.SLOTS:
		var half := Vector2.ONE * SkillFan.diameter(slot) / 2.0
		assert_true(inside.encloses(Rect2(fan[slot] - half, half * 2.0)))
	var pick_up_half := Vector2.ONE * SkillFan.PICK_UP_DIAMETER / 2.0
	assert_true(inside.encloses(Rect2(SkillFan.pick_up_center(inside) - pick_up_half, pick_up_half * 2.0)))


func test_only_attack_gets_the_wax_envelope_in_the_main_slot() -> void:
	main._process(0.0)
	assert_true((main.get_node("Face/Wax") as Control).visible)
	player.skill_bar.set_skill(0, player.skill_bar.skill_in(1))
	main._process(0.0)
	assert_false((main.get_node("Face/Wax") as Control).visible)
	assert_true((main.get_node("Face/Picture") as Control).visible)


# Button badges (see .scratch/ui-overhaul/spec.md, shared rule 10, and Q20).

func _badge(slot: int) -> ButtonBadge:
	return hud.get_node("Badge%d" % slot) as ButtonBadge


func test_each_slot_s_badge_names_its_controller_button_from_the_input_map() -> void:
	var names: Array[String] = []
	for slot in SkillBar.SLOTS:
		names.append((_badge(slot).get_node("%Name") as Label).text)
	assert_eq(names, ["A", "X", "Y", "B", "RB"] as Array[String], "today's bindings, in fan order")


func test_the_badges_show_only_while_a_controller_is_in_use() -> void:
	assert_false(_badge(0).visible, "touch at the start")
	hud.show_device(InputDevice.Device.CONTROLLER)
	for slot in SkillBar.SLOTS:
		assert_true(_badge(slot).visible)
	hud.show_device(InputDevice.Device.TOUCH)
	assert_false(_badge(3).visible)


func test_a_slot_s_button_held_down_shows_it_held() -> void:
	Input.action_press(&"activate_skill_slot_2")
	hud._process(0.0)
	assert_true(button.button_held)
	Input.action_release(&"activate_skill_slot_2")
	hud._process(0.0)
	assert_false(button.button_held)


# Edge case 3: within reach of a Villager, a thumb landing on the main slot starts the Conversation
# as it lands, whatever the slot's Aim mode, and that thumb is spent: its drag, its lift and the
# end of the pause do nothing, even once the player is out of reach with it still down.

## The player within reach of the bunny; returns the asks for a Conversation, counted.
func _within_reach() -> Array[int]:
	Fixture.bunny_at(self, Vector3(1.0, 0.0, 0.0))
	player.update_reach()
	var asked: Array[int] = []
	player.skill_bar.use_requested.connect(func() -> void: asked.append(0))
	return asked


func test_a_thumb_landing_on_the_main_slot_within_reach_talks_and_is_spent() -> void:
	var asked := _within_reach()
	main.touch_started.emit(main.centre()) # the Attack: Steer, it goes off as the thumb lands
	assert_eq(asked.size(), 1, "the landing asks for the Conversation")
	main.touch_moved.emit(main.centre() + Vector2(-60.0, 0.0)) # would steer a held Attack
	assert_false(_aim_marker_shows(), "the drag shows no aim")
	get_tree().paused = true # the Conversation pauses the game
	await wait_process_frames(1)
	player.global_position = Vector3(-3.0, 0.0, 0.0)
	player.update_reach() # out of reach, the thumb still down
	get_tree().paused = false
	await wait_process_frames(1) # the HUD sees play resume: a held thumb would hold its slot again
	_elapse(0.016)
	_elapse(1.0)
	main.touch_ended.emit(main.centre() + Vector2(-60.0, 0.0))
	_elapse(0.016)
	assert_eq(aims, [] as Array[Vector3], "no swing: not as it landed, nor held, nor on the lift")
	assert_eq(asked.size(), 1, "and no second Conversation")


func test_a_thumb_on_a_main_slot_that_waits_for_the_lift_talks_as_it_lands() -> void:
	player.skill_bar.set_skill(0, player.get_node("Skills/Fireball") as Skill) # Line: waits for the lift
	var asked := _within_reach()
	main.touch_started.emit(main.centre())
	assert_eq(asked.size(), 1, "at the landing, not the lift")
	main.touch_moved.emit(main.centre() + Vector2(-120.0, 0.0))
	assert_false(_aim_marker_shows(), "the drag aims nothing")
	main.touch_ended.emit(main.centre() + Vector2(-120.0, 0.0))
	_elapse(0.016)
	assert_eq(aims, [] as Array[Vector3], "the lift throws nothing")
	assert_eq(asked.size(), 1)


func test_a_thumb_that_landed_out_of_reach_still_throws_on_the_lift_within_reach() -> void:
	player.skill_bar.set_skill(0, player.get_node("Skills/Fireball") as Skill) # Line: waits for the lift
	main.touch_started.emit(main.centre())
	var asked := _within_reach()
	main.touch_ended.emit(main.centre())
	_elapse(0.016)
	assert_eq(aims, [SkillBar.NO_AIM] as Array[Vector3], "thrown, auto-aimed")
	assert_eq(asked.size(), 0, "and nothing is asked")
