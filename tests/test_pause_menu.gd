extends GutTest
## The pause menu: pausing shows the menu, a full Menu screen with the Character card, the Gear,
## Skill bar and More Postal tags, and Resume (.scratch/fox-gear-mvp2/spec.md). "Skill bar" opens the
## Skill bar view (test_skill_bar_view.gd), "Gear" the Gear screen, "More" the More page. Back steps
## out one level at a time.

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
	assert_eq(_focused(), _button("Attack"), "the tile of the main slot's Skill")
	menu.back()
	assert_eq(_focused(), _button("Resume"), "Resume again")


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return event


func test_the_controller_chooses_with_a_and_steps_back_with_b() -> void:
	assert_true(InputMap.event_is_action(_pad(JOY_BUTTON_A), &"ui_accept"), "A chooses")
	assert_true(InputMap.event_is_action(_pad(JOY_BUTTON_B), &"ui_cancel"), "B steps back")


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
	var target := ThemeDB.get_project_theme().get_constant(&"touch_target", &"Sticker")
	assert_true(_button("Pause").size >= Vector2.ONE * target, "Pause")
	menu.open()
	_button("SkillBarTag").pressed.emit()
	assert_true(_button("Back").size >= Vector2.ONE * target, "Back")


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


func test_the_character_card_shows_the_character_level_and_experience_as_it_opens() -> void:
	player.character_level.earn(7) # 5 to reach Character level 2, 2 toward 3
	menu.open()
	assert_eq(_text("LevelNumber"), "2", "the Level badge")
	assert_eq(_text("ExperienceCount"), "2 / 10")
	assert_false(menu.has_node("%Points"), "no points: the Skill bar tile shows them")
	var full := 0
	for pip in (menu.get_node("%Pips") as Node).get_children():
		if (pip as Control).theme_type_variation == &"ExperiencePipFull":
			full += 1
	assert_eq(menu.get_node("%Pips").get_child_count(), StatusHud.PIPS, "five pips (Q6)")
	assert_eq(full, 1, "2 of 10 is one whole fifth, as the HUD's Experience bar fills them")


# The menu's Postal tags and Resume, and its ground (Q11).

func _buttons() -> Array[StringName]:
	var names: Array[StringName] = []
	for button: Node in menu.get_node("%Menu").find_children("*", "Button", true, false):
		if (button as Button).is_visible_in_tree():
			names.append(button.name)
	return names


func test_the_menu_has_the_three_postal_tags_in_order_then_resume_and_no_map() -> void:
	menu.open()
	assert_eq(_buttons(), [&"GearTag", &"SkillBarTag", &"MoreTag", &"Resume"] as Array[StringName])
	var tops: Array[float] = []
	for name: String in ["GearTag", "SkillBarTag", "MoreTag", "Resume"]:
		tops.append(_button(name).position.y)
	var sorted := tops.duplicate()
	sorted.sort()
	assert_eq(tops, sorted, "top to bottom")


func test_the_menu_hides_the_game_behind_an_opaque_ground() -> void:
	menu.open()
	assert_true((menu.get_node("%Menu/Ground") as Control).is_visible_in_tree())
	assert_eq(ThemeDB.get_project_theme().get_color(&"ground", &"Sticker").a, 1.0, "opaque (Q11)")


func test_resume_carries_the_designs_small_triangle() -> void:
	var icon := menu.get_node("%Resume/Row/Icon") as TextureRect
	assert_eq(icon.texture.resource_path, "res://ui/icon_resume.svg", ".scratch/fox-gear-mvp2/screenshots")


func test_on_a_controller_the_menu_shows_select_and_resume_hints() -> void:
	var hints := menu.get_node("%Hints") as ControllerHints
	assert_eq(hints.hints, {"A": "Select", "B": "Resume"})
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_false(hints.visible, "not in play")
	menu.open()
	assert_true(hints.visible)
	menu.show_device(InputDevice.Device.TOUCH)
	assert_false(hints.visible, "not by touch")


func test_the_character_cards_level_badge_sits_wholly_inside_the_card_and_the_safe_area() -> void:
	menu.open()
	await get_tree().process_frame
	await get_tree().process_frame
	var card := menu.get_node("%Card") as Control
	var badge := card.get_node("Badge") as Control
	assert_true(card.get_global_rect().encloses(badge.get_global_rect()), "inside the card")
	assert_true(SafeArea.within_margin(menu).encloses(badge.get_global_rect()), "and the safe-area margin")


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
	menu.close()
	player.satchel.gain(Stamp.named(&"thorn", 1))
	Fixture.gear(player, &"zombie")
	menu.open()
	assert_eq(count.text, "2 new")


func test_a_change_of_gear_while_the_menu_shows_updates_the_card() -> void:
	var picture := menu.get_node("%Card/Picture") as StandeePicture
	var standee := picture.standee
	var view := picture.get_node("View") as SubViewport
	assert_same(standee.frames, player.appearance.frames, "the card's Standee wears the fox's own prints")
	assert_eq(view.render_target_update_mode, SubViewport.UPDATE_DISABLED, "not drawn while the menu is shut")
	menu.open()
	assert_eq(view.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "drawn for a moment as it opens")
	await _until_it_rests(picture)
	player.appearance.wear(GearPiece.Area.BACK, &"clockwork")
	# A headless run never finishes a print (the paused tree holds GUT's waits too), so it is announced.
	player.appearance.printed.emit()
	assert_eq(view.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "drawn again in the new Gear")
	await _until_it_rests(picture)
	assert_same(standee.frames, player.appearance.frames, "the prints drawn into the same textures")
	assert_true(get_tree().paused, "the menu stays")


# The phone's battery: a picture that nothing moves in isn't drawn, and its Standee stands still. The tree's
# own timer, which runs while it is paused.
func _until_it_rests(picture: StandeePicture) -> void:
	await get_tree().create_timer(StandeePicture.SETTLES + 0.1, true, false, true).timeout
	assert_eq((picture.get_node("View") as SubViewport).render_target_update_mode, SubViewport.UPDATE_DISABLED)
	assert_false(picture.standee.can_process())


func test_gear_opens_the_gear_screen_and_back_returns_to_the_same_appearance() -> void:
	player.appearance.wear(GearPiece.Area.HEADWEAR, &"airmail")
	var before := Console.execute("gear")
	menu.open()
	_button("GearTag").pressed.emit()
	assert_true((menu.get_node("%GearScreen") as Control).visible, "the Gear screen")
	assert_false((menu.get_node("%Menu") as Control).visible)
	assert_eq(_focused(), menu.get_node("%GearScreen/%Tiles").get_child(0), "on the worn piece")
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


func test_the_tags_and_resume_are_one_column_for_focus_from_resume_up() -> void:
	menu.open()
	await get_tree().process_frame
	assert_eq(_focused(), _button("Resume"), "Resume first (Q10)")
	for name: String in ["MoreTag", "SkillBarTag", "GearTag"]:
		_press(&"ui_up")
		assert_eq(_focused(), _button(name), name)
	for name: String in ["SkillBarTag", "MoreTag", "Resume"]:
		_press(&"ui_down")
		assert_eq(_focused(), _button(name), name)


func test_a_pressed_tag_sinks_onto_its_base_and_rises_again() -> void:
	menu.open()
	var tag := _button("MoreTag")
	var sticker := tag.get_node("Sticker") as Sticker
	var at := sticker.position.y
	var base := sticker.base
	tag.button_down.emit()
	assert_eq(sticker.position.y, at + PostalTag.PRESS)
	assert_eq(sticker.base, base - int(PostalTag.PRESS), "its foot stays")
	tag.button_up.emit()
	assert_eq([sticker.position.y, sticker.base], [at, base])


# Left and right turn the volume, so up and down lead past both.
func test_the_more_page_leads_down_past_both_volumes_to_the_way_out() -> void:
	menu.open()
	_button("MoreTag").pressed.emit()
	await get_tree().process_frame
	for name: String in ["SoundVolume", "MusicVolume", "Leave"]:
		_press(&"ui_down")
		assert_eq(_focused().name, StringName(name))
	watch_signals(menu)
	_button("Leave").pressed.emit()
	assert_signal_emitted(menu, "leave_chosen")
	assert_false(get_tree().paused)


func test_the_leave_button_lets_the_game_run_and_says_so() -> void:
	watch_signals(menu)
	menu.show_leave("Back to depot")
	menu.open()
	_button("MoreTag").pressed.emit()
	assert_eq(_text("LeaveWord"), "Back to depot")
	_button("Leave").pressed.emit()
	assert_signal_emitted(menu, "leave_chosen")
	assert_false(get_tree().paused)
