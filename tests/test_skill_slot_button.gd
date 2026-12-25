extends GutTest
## A Skill slot's button shows Just came off cooldown when the Skill it shows is ready again: any
## Skill, even one the player gained after the HUD was made, and only the one it shows now. It
## also reports a finger taken away without lifting (a touch the system cancels, or the app losing
## focus) as lost, not lifted. Then each of its states, as it draws them.

const ButtonScene := preload("res://ui/skill_slot_button.tscn")


func _button() -> SkillSlotButton:
	var button: SkillSlotButton = ButtonScene.instantiate()
	add_child_autofree(button)
	return button


## A Skill that has just been activated: on a 1 second Cooldown.
func _cooling_skill() -> Skill:
	var skill: Skill = autofree(Skill.new())
	skill.start_cooldown(1.0)
	return skill


func _just_off_cooldown(button: SkillSlotButton) -> bool:
	return &"just_came_off_cooldown" in button.state()


func test_it_shows_just_came_off_cooldown_when_its_skill_is_ready_again() -> void:
	var button := _button()
	var skill := _cooling_skill() # made after the button, as a Skill gained later is
	button.show_skill(skill)
	skill.cool_down(0.5)
	assert_false(_just_off_cooldown(button), "still cooling down")
	skill.cool_down(0.5)
	assert_true(_just_off_cooldown(button))


func test_a_skill_swapped_out_no_longer_shows_on_it() -> void:
	var button := _button()
	var old := _cooling_skill()
	button.show_skill(old)
	button.show_skill(null)
	old.cool_down(1.0)
	assert_false(_just_off_cooldown(button))


func test_a_skill_in_two_slots_shows_on_both() -> void:
	var first := _button()
	var second := _button()
	var skill := _cooling_skill()
	first.show_skill(skill)
	second.show_skill(skill)
	skill.cool_down(1.0)
	assert_true(_just_off_cooldown(first))
	assert_true(_just_off_cooldown(second))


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


## A button clear of the Console's corner button, so a pushed touch can't land on both.
func _placed_watched_button() -> SkillSlotButton:
	var button := _button()
	button.place(Vector2(300, 300), 88.0)
	watch_signals(button)
	return button


func test_a_touch_the_system_cancels_is_not_a_lift() -> void:
	var button := _placed_watched_button()
	_push_touch(button.centre(), true)
	_push_touch(button.centre(), false)
	assert_signal_emit_count(button, "touch_ended", 1, "a tap lifts")
	assert_signal_emit_count(button, "touch_lost", 0)
	_push_touch(button.centre(), true)
	_push_touch(Vector2(-1, -1), false) # how iOS reports a touch the system cancels
	assert_signal_emit_count(button, "touch_ended", 1, "the cancel is not a lift")
	assert_signal_emit_count(button, "touch_lost", 1)
	for lost_at: Vector2 in [Vector2(-5, 300), Vector2(300, -5), Vector2(-0.54, -0.54)]:
		_push_touch(button.centre(), true)
		_push_touch(lost_at, false)
	assert_signal_emit_count(button, "touch_ended", 1, "a negative x, y or a fraction is no lift either")
	assert_signal_emit_count(button, "touch_lost", 4)
	button.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT) # the focus loss after it
	assert_signal_emit_count(button, "touch_lost", 4, "one finger is lost once")


# The Skill bar view holds slot buttons that hide in play, where a finger may land on their place.
func test_a_hidden_button_takes_no_finger() -> void:
	var button := _placed_watched_button()
	button.hide()
	_push_touch(button.centre(), true)
	_push_touch(button.centre(), false)
	assert_signal_emit_count(button, "touch_started", 0)


func test_a_release_marked_canceled_is_not_a_lift() -> void:
	var button := _placed_watched_button()
	_push_touch(button.centre(), true)
	_push_touch(button.centre(), false, true)
	assert_signal_emit_count(button, "touch_lost", 1)
	assert_signal_emit_count(button, "touch_ended", 0)


func test_losing_focus_lets_go_of_the_finger() -> void:
	var button := _placed_watched_button()
	button.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_signal_emit_count(button, "touch_lost", 0, "no finger, nothing lost")
	_push_touch(button.centre(), true)
	button.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_signal_emit_count(button, "touch_lost", 1)
	_push_drag(button.centre() + Vector2(10, 0))
	_push_touch(button.centre(), false)
	assert_signal_emit_count(button, "touch_moved", 0, "the lost finger is forgotten")
	assert_signal_emit_count(button, "touch_ended", 0)


# The slot's look (see .scratch/ui-overhaul/spec.md, shared rule 11, "Skill slot states").

func _count(button: SkillSlotButton) -> String:
	button._process(0.0) # where the slot reads its Skill's Cooldown
	var label := button.get_node("Face/Count") as Label
	return label.text if label.visible else ""


func _picture(button: SkillSlotButton) -> SkillPicture:
	return button.get_node("Face/Picture")


func _sticker(button: SkillSlotButton) -> Sticker:
	button._process(0.0) # where the slot restyles itself
	return button.get_node("Face/Sticker") as Sticker


## The Fireball, from its scene, so its Skill colour is found by the scene's name.
func _fireball() -> Skill:
	return autofree((load("res://skills/fireball/fireball.tscn") as PackedScene).instantiate()) as Skill


## Waits `seconds` of real time, as the slot measures its moments. A timer can't: headless, its
## frames' steps add up faster than the clock.
func _real_seconds(seconds: float) -> void:
	var until := Time.get_ticks_msec() + roundi(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func test_the_cooldown_counts_whole_seconds_rounded_up_and_none_under_one() -> void:
	var button := _button()
	var skill: Skill = autofree(Skill.new())
	button.show_skill(skill)
	skill.start_cooldown(3.0)
	skill.cool_down(0.9)
	assert_eq(_count(button), "3", "2.1 s left")
	skill.cool_down(1.1)
	assert_eq(_count(button), "1", "1 s left")
	skill.cool_down(0.1)
	assert_eq(_count(button), "", "0.9 s left: the wedge alone")


func test_ready_is_the_full_face_in_the_skill_colour_on_its_hatched_base() -> void:
	var button := _placed_watched_button()
	button.show_skill(_fireball())
	var sticker := _sticker(button)
	assert_eq(button.state(), [&"ready"])
	assert_eq([sticker.face_type, sticker.face], [&"SkillColour", &"fireball"])
	assert_eq(sticker.base, 7)
	assert_true(sticker.hatched and sticker.edged)
	assert_eq(_picture(button).look, SkillPicture.Look.FULL, "its picture in full colour")
	assert_eq(_picture(button).texture, button._skill.icon)


func test_a_skill_without_a_colour_is_indigo() -> void:
	var button := _button()
	button.show_skill(autofree(Skill.new()) as Skill) # no scene, so no name to find a colour by
	var sticker := _sticker(button)
	assert_eq([sticker.face_type, sticker.face], [&"Sticker", &"indigo"])


func test_on_cooldown_the_face_sinks_striped_with_a_wedge_of_the_cooldown_done() -> void:
	var button := _placed_watched_button()
	var skill := _fireball()
	button.show_skill(skill)
	skill.start_cooldown(4.0)
	assert_eq(_sticker(button).wedge, 0.0, "as it starts, no wedge: the face is all dark")
	skill.cool_down(1.0)
	var sticker := _sticker(button)
	assert_eq(button.state(), [&"on_cooldown"])
	assert_eq(sticker.stripes, &"cooldown", "dark stripes")
	assert_eq(sticker.face, &"fireball", "the wedge in the Skill colour")
	assert_almost_eq(sticker.wedge, 0.25, 0.001, "the share done")
	assert_eq((button.get_node("Face") as Control).position.y, 4.0, "sunk 4")
	assert_eq(sticker.base, 3, "the base's bottom stays put")
	assert_eq(_picture(button).look, SkillPicture.Look.PRINTED, "its picture is a dark print")
	assert_almost_eq(_picture(button).wedge, 0.25, 0.001, "with the share done in its own colours")
	skill.cool_down(3.0)
	assert_eq(_sticker(button).wedge, 0.0, "ready again: no wedge")
	assert_eq(_picture(button).wedge, 0.0)


func test_just_off_cooldown_the_face_rises_lit_with_sparks_for_a_moment() -> void:
	var button := _placed_watched_button()
	var skill := _fireball()
	button.show_skill(skill)
	skill.start_cooldown(1.0)
	skill.cool_down(1.0)
	var sticker := _sticker(button)
	assert_eq(button.state(), [&"just_came_off_cooldown"])
	assert_eq(sticker.face, &"fireball_light")
	assert_eq((button.get_node("Face") as Control).position.y, -5.0, "risen 5")
	assert_true((button.get_node("Face/Sparks") as Control).visible)
	await _real_seconds(SkillSlotButton.FLASH_TIME + 0.05)
	assert_eq(button.state(), [&"ready"], "only for FLASH_TIME")


func test_held_is_a_small_dark_face_sunk_into_its_base_while_the_finger_holds() -> void:
	var button := _placed_watched_button()
	button.show_skill(_fireball())
	_push_touch(button.centre(), true)
	var sticker := _sticker(button)
	assert_eq(button.state(), [&"held"])
	assert_eq(sticker.face, &"fireball_dark")
	assert_eq(sticker.face_scale, SkillSlotButton.HELD_SCALE)
	assert_false(sticker.edged, "no Cut edge")
	assert_eq((button.get_node("Face") as Control).position.y, 7.0, "sunk by the base's depth")
	assert_eq(sticker.base, 0)
	_push_touch(button.centre(), false)
	assert_eq(button.state(), [&"held"], "a quick tap still shows Held")
	await _real_seconds(SkillSlotButton.PRESS_TIME + 0.05)
	assert_eq(button.state(), [&"ready"], "for PRESS_TIME")


func test_its_button_holds_it_too_even_while_it_cools_down() -> void:
	var button := _button()
	var skill := _fireball()
	button.show_skill(skill)
	button.button_held = true
	skill.start_cooldown(1.0)
	assert_eq(button.state(), [&"held", &"on_cooldown"])
	button.button_held = false
	assert_eq(button.state(), [&"on_cooldown"])


func test_an_empty_slot_is_faintly_hatched_sitting_low() -> void:
	var button := _placed_watched_button()
	button.show_skill(null)
	var sticker := _sticker(button)
	assert_eq(button.state(), [&"empty"])
	assert_eq([sticker.stripes, sticker.line], [&"empty", &"empty_line"], "faint stripes and line")
	assert_eq(sticker.base, 0, "no base")
	assert_false(sticker.edged, "no Cut edge")
	assert_eq((button.get_node("Face") as Control).position.y, 7.0, "7 low")
	assert_eq(_count(button), "", "no count")
	button.on_dark = true
	button._process(0.0)
	assert_eq([sticker.stripes, sticker.line], [&"empty_on_dark", &"empty_on_dark_line"], "ivory over a dark tile")


func test_the_main_slot_is_a_diamond_inside_its_round_touch_area() -> void:
	var button: SkillSlotButton = ButtonScene.instantiate()
	button.diamond = true
	add_child_autofree(button)
	button.place(Vector2(300, 300), 136.0, 108.0)
	button.show_skill(_fireball())
	var sticker := _sticker(button)
	assert_true(sticker.diamond)
	assert_eq(sticker.size, Vector2(108, 108))
	assert_eq(sticker.base, 10, "the main slot's deeper base")
	assert_true(button.covers(Vector2(300 + 67, 300)), "a finger beside the diamond still presses it")
	assert_eq((button.get_node("Face/Count") as Label).theme_type_variation, &"SkillSlotCountMain")
