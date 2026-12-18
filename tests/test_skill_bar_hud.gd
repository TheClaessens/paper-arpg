extends GutTest
## Touch on the Skill bar HUD: a tap activates a Skill auto-aimed, a drag from where the thumb landed
## aims it by hand, and dragging back onto the slot cancels it. Wherever on the button the thumb
## lands, a small wobble is still a tap.

const Fixture := preload("res://tests/fixture.gd")
const HudScene := preload("res://ui/skill_bar_hud.tscn")

var hud: SkillBarHud
var player: Player
var button: SkillSlotButton
var aims: Array[Vector3] = []


func before_each() -> void:
	var camera := Camera3D.new() # aim_from_drag reads screen axes from it
	camera.position = Vector3(0.0, 10.0, 6.0)
	camera.rotation_degrees.x = -60.0
	add_child_autofree(camera)
	camera.make_current()
	player = Fixture.player(self)
	player.skill_bar.set_skill(1, player.get_node("Skills/Fireball") as Skill)
	hud = HudScene.instantiate()
	hud.player = player
	add_child_autofree(hud)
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


func test_a_drag_aims_by_hand() -> void:
	_touch(Vector2(20.0, 0.0), [Vector2(-40.0, 0.0)] as Array[Vector2])
	assert_eq(aims.size(), 1)
	assert_true(aims[0].is_finite(), "aimed by hand")


func test_dragging_back_onto_the_slot_cancels() -> void:
	_touch(Vector2.ZERO, [Vector2(-120.0, 0.0), Vector2(2.0, 0.0)] as Array[Vector2])
	assert_eq(aims, [] as Array[Vector3])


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
	var main: SkillSlotButton = hud.get_node("Slot0") # the Attack: repeats while held
	main.touch_started.emit(main.centre())
	button.touch_started.emit(button.centre()) # a second finger lands on the Fireball
	main.touch_moved.emit(main.centre() + Vector2(2.0, 0.0)) # the first only wobbles
	_elapse(0.016)
	_elapse(0.4) # the Attack's Cooldown ends: the hold repeats it
	assert_eq(aims, [SkillBar.NO_AIM, SkillBar.NO_AIM] as Array[Vector3], "still auto-aimed, not steered")


func _push_touch(at: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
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
	var main: SkillSlotButton = hud.get_node("Slot0") # the Attack: repeats while held
	_push_touch(main.centre(), true)
	_elapse(0.016)
	assert_eq(aims.size(), 1, "control: the press activated it")
	hud.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT) # to the HUD alone, not the Skill bar
	_elapse(0.5)
	assert_eq(aims.size(), 1)


func test_a_thumb_held_through_a_pause_repeats_once_play_resumes() -> void:
	var main: SkillSlotButton = hud.get_node("Slot0") # the Attack: repeats while held
	main.touch_started.emit(main.centre())
	_elapse(0.016)
	assert_eq(aims.size(), 1, "control: the press activated it")
	main.touch_moved.emit(main.centre() + Vector2(-40.0, 0.0)) # past the deadzone: it steers
	get_tree().paused = true # the Skill bar lets go of every slot it holds
	await wait_process_frames(1) # The HUD reads pause in _process, once per rendered frame.
	get_tree().paused = false
	await wait_process_frames(1) # the HUD sees play resume
	_elapse(0.5) # the Attack's Cooldown ends: the hold repeats it
	assert_eq(aims.size(), 2, "the thumb still holds it")
	assert_true(aims[1].is_finite(), "steered as before the pause")
	main.touch_ended.emit(main.centre() + Vector2(-40.0, 0.0))


func test_a_lift_during_a_pause_activates_nothing() -> void:
	button.touch_started.emit(button.centre())
	button.touch_moved.emit(button.centre() + Vector2(-120.0, 0.0))
	assert_true(_aim_marker_shows(), "control: the drag is being aimed")
	get_tree().paused = true
	button.touch_ended.emit(button.centre() + Vector2(-120.0, 0.0))
	get_tree().paused = false
	_elapse(0.016)
	assert_eq(aims, [] as Array[Vector3])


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
	var main: SkillSlotButton = hud.get_node("Slot0") # the Attack: repeats while held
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
	var main: SkillSlotButton = hud.get_node("Slot0")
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
	var main: SkillSlotButton = hud.get_node("Slot0") # the Attack: 0.4 s Cooldown, repeats while held
	main.touch_started.emit(main.centre())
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


func test_the_diamond_reaches_past_its_touch_area() -> void:
	var diamond := hud.get_node("Slot0") as SkillSlotButton
	# A 108 square with 24 corners, turned 45°: its corners' arcs reach 30·√2 + 24 = 66.4 out; then
	# the 2 Ink line, the 5 Cut edge and half the 4 wobble, and the 10 base below.
	var reach := diamond.drawn_reach(108.0)
	assert_almost_eq(reach.x, 75.43, 0.01, "right of its centre")
	assert_almost_eq(reach.y, 85.43, 0.01, "below it, base included")
	assert_gt(reach.y, hud.main_size / 2.0, "past the round touch area")


func test_every_sticker_on_the_skill_bar_sits_inside_the_safe_area_margin_and_touches_it() -> void:
	var margin := ThemeDB.get_project_theme().get_constant(&"safe_margin", &"Sticker")
	assert_gt(margin, 0, "the Theme has the margin")
	var screen := SubViewport.new()
	add_child_autofree(screen)
	hud.reparent(screen)
	# The base viewport, and an iPhone 17 Pro's 2622 × 1206 at the same 648 tall.
	for size: Vector2i in [Vector2i(1152, 648), Vector2i(1409, 648)]:
		screen.size = size
		hud._layout()
		var inside := SafeArea.of(screen).grow(-margin)
		var end := Vector2(-INF, -INF)
		for slot in SkillBar.SLOTS:
			var slot_button := hud.get_node("Slot%d" % slot) as SkillSlotButton
			var face := (slot_button.get_node("Face") as Control).size.x # as the HUD placed it
			end = end.max(slot_button.centre() + slot_button.drawn_reach(face))
		# The furthest edge right and down sits on the margin's corner: nothing past it, none short.
		assert_almost_eq(end, inside.end, Vector2.ONE * 0.01, "the bar touches the margin, at %s" % size)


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


# Points badges (edge case 7 of .scratch/skill-tree-nodes/spec.md).

func test_a_slot_whose_skill_has_points_left_shows_them_off_its_face_and_clear_of_its_button_badge() -> void:
	var fireball := player.skill_bar.skill_in(1)
	fireball.points = 2
	player.skill_bar.skill_in(0).points = 1 # the Attack, in the main slot's diamond
	hud.show_device(InputDevice.Device.CONTROLLER)
	hud._process(0.0)
	for slot: int in [0, 1]:
		var slot_button := hud.get_node("Slot%d" % slot) as SkillSlotButton
		var pill := hud.get_node("Points%d" % slot) as Control
		assert_true(pill.visible)
		var face := (slot_button.get_node("Face") as Control).size.x
		var rim := slot_button.centre() - Vector2.ONE * face / 2.0 * sqrt(0.5)
		var rect := pill.get_global_rect()
		# Up and left of the face's upper left edge, so off the face and its Cooldown wedge.
		assert_almost_eq(rect.end, rim, Vector2.ONE * 0.01, "slot %d" % slot)
		assert_true(SafeArea.within_margin(hud).encloses(rect), "inside the safe area's margin")
		for other in SkillBar.SLOTS: # clear of every Button badge and every other slot's touch area
			assert_false(rect.intersects(_badge(other).get_global_rect()), "slot %d's badge by Badge%d" % [slot, other])
			var other_button := hud.get_node("Slot%d" % other) as SkillSlotButton
			var nearest := other_button.centre().clamp(rect.position, rect.end)
			if other != slot:
				assert_false(other_button.covers(nearest), "slot %d's badge on slot %d" % [slot, other])
	assert_eq((hud.get_node("Points1/Margin/Text") as Label).text, "2")
	assert_false((hud.get_node("Points2") as Control).visible, "an empty slot")
	fireball.points = 0
	hud._process(0.0)
	assert_false((hud.get_node("Points1") as Control).visible, "none left")


# Edge case 3: within reach of a Villager, a thumb landing on the main slot starts the Conversation
# as it lands, whatever the slot's Aim mode, and that thumb is spent: its drag, its lift and the
# end of the pause do nothing, even once the player is out of reach with it still down.

## The player within reach of the bunny; returns the asks for a Conversation, counted.
func _within_reach() -> Array[int]:
	Fixture.bunny_at(self, Vector3(1.0, 0.0, 0.0))
	player.update_reach()
	var asked: Array[int] = []
	player.skill_bar.talk_requested.connect(func() -> void: asked.append(0))
	return asked


func test_a_thumb_landing_on_the_main_slot_within_reach_talks_and_is_spent() -> void:
	var asked := _within_reach()
	var main: SkillSlotButton = hud.get_node("Slot0") # the Attack: Steer, it goes off as the thumb lands
	main.touch_started.emit(main.centre())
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
	var main: SkillSlotButton = hud.get_node("Slot0")
	main.touch_started.emit(main.centre())
	assert_eq(asked.size(), 1, "at the landing, not the lift")
	main.touch_moved.emit(main.centre() + Vector2(-120.0, 0.0))
	assert_false(_aim_marker_shows(), "the drag aims nothing")
	main.touch_ended.emit(main.centre() + Vector2(-120.0, 0.0))
	_elapse(0.016)
	assert_eq(aims, [] as Array[Vector3], "the lift throws nothing")
	assert_eq(asked.size(), 1)


func test_within_reach_a_thumb_on_slot_2_still_activates_it() -> void:
	var asked := _within_reach()
	_touch(Vector2.ZERO, [] as Array[Vector2]) # Slot 2's Fireball, tapped
	assert_eq(aims, [SkillBar.NO_AIM] as Array[Vector3], "thrown, auto-aimed")
	assert_eq(asked.size(), 0)
