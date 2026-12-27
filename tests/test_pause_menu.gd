extends GutTest
## The courtyard, controls and paths back through the paused game.
const Fixture := preload("res://tests/fixture.gd")
const MenuScene := preload("res://ui/pause_menu.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")

var menu: PauseMenu
var hud: SkillBarHud
var player: Player


func before_each() -> void:
	player = Fixture.player(self)
	hud = HudScene.instantiate()
	hud.player = player
	menu = MenuScene.instantiate()
	menu.player = player
	menu.hud = hud
	# On a layer of their own, as in the game, and above GUT's window (layer 128), so clicks reach them.
	var layer: CanvasLayer = add_child_autofree(CanvasLayer.new())
	layer.layer = 129
	layer.add_child(menu)
	layer.add_child(hud)


func after_each() -> void:
	if Console.is_open(): # a failed test may have left it open
		Console._toggle_panel()
	get_tree().paused = false
	Appearance.forget_session()


## A visible button, found by its node name.
func _button(name: String) -> Button:
	for found in menu.find_children(name, "Button", true, false):
		if (found as Button).is_visible_in_tree():
			return found
	return null


func test_pausing_shows_the_menu_and_resume_ends_it() -> void:
	menu.open()
	assert_true(get_tree().paused)
	assert_not_null(_button("SkillBarTag"))
	_button("Resume").pressed.emit()
	assert_false(get_tree().paused)


func test_the_skill_bar_tag_shows_the_points_left() -> void:
	player.build.points = 2
	menu.open()
	var badge := menu.get_node("%SkillBarPoints") as Control
	assert_true(badge.visible)
	assert_eq((badge.get_node("Margin/Text") as Label).text, "2", "the number alone")
	menu.close()
	player.build.points = 0
	menu.open()
	assert_false(badge.visible, "none left")


func test_back_steps_out_one_level_at_a_time() -> void:
	menu.open()
	_button("SkillBarTag").pressed.emit()
	assert_null(_button("SkillBarTag"), "in the Skill bar view")
	menu.back()
	assert_not_null(_button("SkillBarTag"), "then the pause menu")
	menu.back()
	assert_false(get_tree().paused, "then the game")


# A controller moves through the screens by focus alone, so each step must leave focus somewhere.

func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func test_controller_focus_follows_each_step() -> void:
	menu.open()
	assert_eq(_focused(), _button("Resume"), "Resume (Q10)")
	_button("SkillBarTag").pressed.emit()
	assert_eq(_focused(), (menu.get_node("%SkillBarView/%Drawer") as SkillDrawer).row(), "the selected row")
	menu.back()
	assert_eq(_focused(), _button("SkillBarTag"), "the opener")


# The Console pauses the game while open and restores the pause it found, so the pause menu
# stays out of the way meanwhile.

func test_the_pause_button_waits_for_the_console_to_close() -> void:
	Console._toggle_panel() # open
	_button("Pause").pressed.emit()
	assert_null(_button("SkillBarTag"), "no pause menu")
	Console._toggle_panel() # close
	assert_false(get_tree().paused, "the game runs again")
	_button("Pause").pressed.emit()
	assert_not_null(_button("SkillBarTag"), "now it pauses")


func test_resume_waits_for_the_console_to_close() -> void:
	menu.open()
	Console._toggle_panel() # open, over the pause menu
	_button("Resume").pressed.emit()
	assert_not_null(_button("Resume"), "still in the pause menu")
	Console._toggle_panel() # close
	assert_true(get_tree().paused, "and still paused")


func test_a_courtyard_child_and_back_wait_for_the_console_to_close() -> void:
	menu.open()
	Console._toggle_panel()
	_button("GearTag").pressed.emit()
	assert_not_null(_button("GearTag"), "the courtyard remains visible")
	Console._toggle_panel()
	_button("MoreTag").pressed.emit()
	Console._toggle_panel()
	menu.back()
	assert_not_null(_button("MoreBack"), "More remains visible")
	Console._toggle_panel()
	menu.back()
	assert_not_null(_button("MoreTag"))
	assert_true(get_tree().paused)


func test_the_pause_button_and_back_sit_in_the_safe_area_margins_corner() -> void:
	var margin := ThemeDB.get_project_theme().get_constant(&"safe_margin", &"Sticker")
	var inside := SafeArea.of(menu.get_viewport()).grow(-margin)
	assert_eq(_button("Pause").get_global_rect().position, inside.position)
	menu.open()
	_button("SkillBarTag").pressed.emit()
	assert_eq(_button("Back").get_global_rect().position, inside.position)


func test_the_pause_button_shows_only_in_play_and_never_turns_into_back() -> void:
	assert_not_null(_button("Pause"))
	assert_null(_button("Back"))
	menu.open()
	assert_null(_button("Pause"), "not on the pause menu")
	assert_null(_button("Back"), "which Resume and B leave")
	_button("SkillBarTag").pressed.emit()
	assert_null(_button("Pause"))
	_button("Back").pressed.emit()
	assert_not_null(_button("SkillBarTag"), "Back steps out of the Skill bar view")


func test_on_a_controller_the_start_hint_stands_in_the_pause_buttons_place() -> void:
	var hint: Control = menu.get_node("%StartHint")
	assert_false(hint.visible, "touch at first")
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_null(_button("Pause"))
	assert_true(hint.visible)
	assert_eq(hint.position, (menu.get_node("%Pause") as Control).position)
	assert_eq((hint.get_node("Badge") as ButtonBadge).action, &"pause")
	menu.open()
	assert_false(hint.visible, "only in play")
	menu.close()
	menu.show_device(InputDevice.Device.TOUCH)
	assert_false(hint.visible)
	assert_not_null(_button("Pause"))


# Focus shows only after a controller or key press, never after a tap or a click
# (gui/common/show_focus_state_on_pointer_event), even when code moves it.

func _click(control: Control) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.pressed = pressed
		get_viewport().push_input(event, true)


func test_a_click_on_pause_opens_the_menu_with_its_focus_hidden() -> void:
	_click(_button("Pause"))
	var item := _button("Resume")
	assert_not_null(item, "the menu is open")
	assert_true(item.has_focus(), "Resume has focus")
	assert_false(item.has_focus(true), "but doesn't show it")


func test_the_pause_key_opens_the_menu_with_its_focus_shown() -> void:
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	get_viewport().push_input(escape, true)
	assert_true(_button("Resume").has_focus(true))


func test_the_system_buttons_are_a_touch_target_across() -> void:
	var target := float(ThemeDB.get_project_theme().get_constant(&"touch_target", &"Sticker"))
	var pause := _button("Pause").size
	assert_gte(minf(pause.x, pause.y), target, "Pause")
	menu.open()
	_button("SkillBarTag").pressed.emit()
	var back := _button("Back").size
	assert_gte(minf(back.x, back.y), target, "Back")


func test_the_more_page_shows_the_seed_it_is_handed_and_hides_it_for_none() -> void:
	var seed_pill: Control = menu.get_node("%Seed")
	menu.show_seed(123456)
	menu.open()
	assert_false(seed_pill.is_visible_in_tree(), "not on the pause menu itself")
	_button("MoreTag").pressed.emit()
	assert_true(seed_pill.is_visible_in_tree(), "on the More page")
	assert_eq((menu.get_node("%SeedNumber") as Label).text, "123456")
	menu.hide_seed()
	assert_false(seed_pill.is_visible_in_tree(), "hidden in a Level with no Seed")


func _text(unique: String) -> String:
	return (menu.get_node("%" + unique) as Label).text


func test_the_character_card_shows_the_live_level_and_whole_fifths() -> void:
	player.character_level.earn(7)
	menu.open()
	var card := menu.get_node("%Card") as CharacterCard
	assert_same(card.level, player.character_level)
	assert_eq(card.level.current, 2)
	assert_eq(StatusHud.full_pips(card.level), 1)


# The menu's Postal tags and Resume, and its ground (Q11).

func _buttons() -> Array[StringName]:
	var names: Array[StringName] = []
	for button: Node in menu.get_node("%Menu").find_children("*", "Button", true, false):
		if (button as Button).is_visible_in_tree():
			names.append(button.name)
	return names


func test_the_menu_has_the_three_subjects_more_and_no_map() -> void:
	menu.open()
	assert_eq(_buttons(), [&"GearTag", &"Resume", &"SkillBarTag", &"MoreTag"] as Array[StringName])


func test_the_menu_hides_the_game_behind_an_opaque_ground() -> void:
	menu.open()
	assert_true((menu.get_node("%Card") as Control).is_visible_in_tree())
	assert_eq(ThemeDB.get_project_theme().get_color(&"ground", &"Sticker").a, 1.0, "opaque (Q11)")


func test_on_a_controller_the_menu_shows_select_and_resume_hints() -> void:
	var hints := menu.get_node("%Hints") as ControllerHints
	assert_eq(hints.hints, {"A": "Select", "B": "Resume"})
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_false(hints.visible, "not in play")
	menu.open()
	assert_true(hints.visible)
	menu.show_device(InputDevice.Device.TOUCH)
	assert_false(hints.visible, "not by touch")


func test_the_subjects_have_separate_targets_inside_the_safe_area() -> void:
	menu.open()
	await get_tree().process_frame
	var previous := Rect2()
	for tag: String in ["GearTag", "Resume", "SkillBarTag"]:
		var control := _button(tag) as PostalTag
		var subject := control.subject
		assert_true(subject.has_area())
		assert_false(previous.intersects(subject))
		assert_true(SafeArea.within_margin(menu).encloses(Rect2(subject.position +
				(menu.get_node("%Board") as Control).global_position, subject.size)))
		previous = subject


func test_every_tag_and_resume_is_at_least_a_touch_target_tall() -> void:
	var target := ThemeDB.get_project_theme().get_constant(&"touch_target", &"Sticker")
	menu.open()
	await get_tree().process_frame
	for name: String in ["GearTag", "SkillBarTag", "MoreTag", "Resume"]:
		assert_gte(_button(name).size.y, float(target), name)
	var board := menu.get_node("%Board") as Control
	assert_true(SafeArea.within_margin(menu).encloses(board.get_global_rect()), "in the safe area")


func test_the_gear_tag_counts_what_the_player_gained_and_hasnt_looked_at() -> void:
	var count := menu.get_node("%GearCount") as Label
	menu.open()
	assert_eq(count.text, "")
	assert_false(count.visible)
	player.satchel.gain(Stamp.named(&"thorn", 1))
	var spare := Fixture.gear(player, &"zombie")
	assert_eq(count.text, "2 new")
	assert_true(count.visible)
	player.satchel.see(spare)
	assert_eq(count.text, "1 new")


func test_the_courtyard_updates_the_points_badge_while_open() -> void:
	menu.open()
	var badge := menu.get_node("%SkillBarPoints") as Control
	player.build.points = 3
	assert_true(badge.visible)
	assert_eq((badge.get_node("Margin/Text") as Label).text, "3")
	player.build.points = 0
	assert_false(badge.visible)


func test_the_courtyard_wears_the_live_appearance() -> void:
	menu.open()
	var card := menu.get_node("%Card") as CharacterCard
	assert_same(card.appearance, player.appearance)
	player.appearance.wear(GearPiece.Area.BACK, &"clockwork")
	assert_eq(card.appearance.worn(GearPiece.Area.BACK).word, &"clockwork")
	assert_true(get_tree().paused)


func test_gear_opens_the_gear_screen_and_back_returns_to_the_same_appearance() -> void:
	player.appearance.wear(GearPiece.Area.HEADWEAR, &"airmail")
	var before := Console.execute("gear")
	menu.open()
	_button("GearTag").pressed.emit()
	assert_true((menu.get_node("%GearScreen") as Control).visible, "the Gear screen")
	assert_false((menu.get_node("%Menu") as Control).visible)
	assert_true(_focused() is GearTile, "on the selected piece in the mixed grid")
	(menu.get_node("%GearScreen/Back") as Button).pressed.emit()
	assert_true((menu.get_node("%Menu") as Control).visible, "back on the pause menu")
	assert_eq(Console.execute("gear"), before, "wearing the same")
	_button("GearTag").pressed.emit()
	menu.back()
	assert_true((menu.get_node("%Menu") as Control).visible, "B steps out as Back does")


func test_more_opens_the_more_page_and_back_returns() -> void:
	menu.open()
	_button("MoreTag").pressed.emit()
	assert_true((menu.get_node("%MorePage") as Control).visible)
	menu.back()
	assert_true((menu.get_node("%Menu") as Control).visible)
	menu.back()
	assert_false(get_tree().paused, "then the game")


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		get_viewport().push_input(event, true)


func test_horizontal_focus_and_return_from_more() -> void:
	menu.open()
	await get_tree().process_frame
	assert_eq(_focused(), _button("Resume"))
	_press(&"ui_left")
	assert_eq(_focused(), _button("GearTag"))
	_press(&"ui_up")
	assert_eq(_focused(), _button("MoreTag"))
	_press(&"ui_down")
	assert_eq(_focused(), _button("GearTag"))
	_press(&"ui_right")
	_press(&"ui_right")
	assert_eq(_focused(), _button("SkillBarTag"))


func test_tapping_the_painting_activates_the_matching_tag() -> void:
	menu.open()
	await get_tree().process_frame
	for tag: String in ["GearTag", "SkillBarTag", "Resume"]:
		var target := _button(tag) as PostalTag
		var at := (menu.get_node("%Board") as Control).global_position + target.subject.get_center()
		Fixture.finger(self, at, true)
		Fixture.finger(self, at, false)
		if tag == "Resume":
			assert_false(get_tree().paused)
		else:
			var dest := "%GearScreen" if tag == "GearTag" else "%SkillBarView"
			assert_true((menu.get_node(dest) as Control).is_visible_in_tree())
			menu.back()


func test_a_first_finger_tap_opens_gear_but_a_swipe_back_to_the_label_does_not() -> void:
	menu.open()
	await get_tree().process_frame
	var at := _button("GearTag").get_global_rect().get_center()
	var gear := menu.get_node("%GearScreen") as Control
	Fixture.finger(self, at, true)
	Fixture.finger_moves(self, at + Vector2(70, 0), Vector2(70, 0))
	Fixture.finger_moves(self, at, Vector2(-70, 0))
	Fixture.finger(self, at, false)
	assert_false(gear.is_visible_in_tree())
	Fixture.finger(self, at, true)
	Fixture.finger(self, at, false)
	assert_true(gear.is_visible_in_tree())


func test_a_first_finger_swipe_cannot_depart_from_more() -> void:
	menu.open()
	_button("MoreTag").pressed.emit()
	await get_tree().process_frame
	watch_signals(menu)
	var at := _button("Leave").get_global_rect().get_center()
	Fixture.finger(self, at, true)
	Fixture.finger_moves(self, at + Vector2(70, 0), Vector2(70, 0))
	Fixture.finger_moves(self, at, Vector2(-70, 0))
	Fixture.finger(self, at, false)
	assert_signal_emit_count(menu, "leave_chosen", 0)
	assert_true(get_tree().paused)


func test_opening_and_closing_the_console_invalidates_a_courtyard_tap() -> void:
	menu.open()
	await get_tree().process_frame
	var at := _button("GearTag").get_global_rect().get_center()
	Fixture.finger(self, at, true)
	Console._toggle_panel()
	Console._toggle_panel()
	Fixture.finger(self, at, false)
	assert_not_null(_button("Resume"))
	Fixture.finger(self, at, true)
	Fixture.finger(self, at, false)
	assert_true((menu.get_node("%GearScreen") as Control).visible)


func test_a_second_finger_can_pause_while_the_first_is_down() -> void:
	var at := _button("Pause").get_global_rect().get_center()
	var first := at + Vector2(300, 240)
	Fixture.finger(self, first, true)
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 1
		event.position = at
		event.pressed = down
		get_viewport().push_input(event, true)
	Fixture.finger(self, first, false)
	assert_true(get_tree().paused)
	assert_not_null(_button("Resume"))


# Left and right turn the volume, so up and down lead past both.
func test_the_more_page_leads_down_past_both_volumes_to_the_way_out() -> void:
	menu.open()
	_button("MoreTag").pressed.emit()
	await get_tree().process_frame
	for name: String in ["SoundVolume", "MusicVolume", "Leave"]:
		_press(&"ui_down")
		assert_eq(_focused().name, StringName(name))


func test_the_leave_button_lets_the_game_run_and_says_so() -> void:
	watch_signals(menu)
	menu.show_leave("Back to depot")
	menu.open()
	_button("MoreTag").pressed.emit()
	assert_eq(_text("LeaveWord"), "Back to depot")
	_button("Leave").pressed.emit()
	assert_signal_emitted(menu, "leave_chosen")
	assert_false(get_tree().paused)
