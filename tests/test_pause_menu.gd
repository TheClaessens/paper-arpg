extends GutTest
## The pause menu: pausing shows the menu, a full Menu screen with the Character card and the
## Resume, Skill bar and Map tiles. "Skill bar" opens the Skill bar view (test_skill_bar_view.gd).
## Back steps out one level at a time.

const MenuScene := preload("res://ui/pause_menu.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")
const PlayerScene := preload("res://characters/player/player.tscn")

var menu: PauseMenu
var hud: SkillBarHud
var player: Player


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on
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


## A visible button, found by its node name.
func _button(name: String) -> Button:
	for found in menu.find_children(name, "Button", true, false):
		if (found as Button).is_visible_in_tree():
			return found
	return null


func test_pausing_shows_the_menu_and_resume_ends_it() -> void:
	menu.open()
	assert_true(get_tree().paused)
	assert_not_null(_button("SkillBarTile"))
	_button("Resume").pressed.emit()
	assert_false(get_tree().paused)


func test_back_steps_out_one_level_at_a_time() -> void:
	menu.open()
	_button("SkillBarTile").pressed.emit()
	assert_null(_button("SkillBarTile"), "in the Skill bar view")
	menu.back()
	assert_not_null(_button("SkillBarTile"), "then the pause menu")
	menu.back()
	assert_false(get_tree().paused, "then the game")


# A controller moves through the screens by focus alone, so each step must leave focus somewhere.

func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func test_controller_focus_follows_each_step() -> void:
	menu.open()
	assert_eq(_focused(), _button("Resume"), "Resume (Q10)")
	_button("SkillBarTile").pressed.emit()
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
	assert_null(_button("SkillBarTile"), "no pause menu")
	Console._toggle_panel() # close
	assert_false(get_tree().paused, "the game runs again")
	_button("Pause").pressed.emit()
	assert_not_null(_button("SkillBarTile"), "now it pauses")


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
	_button("SkillBarTile").pressed.emit()
	assert_eq(_button("Back").get_global_rect().position, inside.position)


func test_the_pause_button_shows_only_in_play_and_never_turns_into_back() -> void:
	assert_not_null(_button("Pause"))
	assert_null(_button("Back"))
	menu.open()
	assert_null(_button("Pause"), "not on the pause menu")
	assert_null(_button("Back"), "which Resume and B leave")
	_button("SkillBarTile").pressed.emit()
	assert_null(_button("Pause"))
	_button("Back").pressed.emit()
	assert_not_null(_button("SkillBarTile"), "Back steps out of the Skill bar view")


func test_on_a_controller_the_start_hint_stands_in_the_pause_buttons_place() -> void:
	var hint: Control = menu.get_node("%StartHint")
	assert_false(hint.visible, "touch at first")
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_null(_button("Pause"))
	assert_true(hint.visible)
	assert_eq(hint.position, _pause_button().position)
	assert_eq((hint.get_node("Badge") as ButtonBadge).action, &"pause")
	menu.open()
	assert_false(hint.visible, "only in play")
	menu.close()
	menu.show_device(InputDevice.Device.TOUCH)
	assert_false(hint.visible)
	assert_not_null(_button("Pause"))


func _pause_button() -> Button:
	return menu.get_node("%Pause")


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
	_button("SkillBarTile").pressed.emit()
	assert_true(_button("Back").size >= Vector2.ONE * target, "Back")


func test_the_menu_shows_the_seed_it_is_handed_and_hides_it_for_none() -> void:
	var seed_pill: Control = menu.get_node("%Seed")
	menu.show_seed(123456)
	menu.open()
	assert_true(seed_pill.is_visible_in_tree(), "shown at the top right")
	assert_eq((menu.get_node("%SeedNumber") as Label).text, "123456")
	menu.hide_seed()
	assert_false(seed_pill.is_visible_in_tree(), "hidden in a Level with no Seed")


func _text(unique: String) -> String:
	return (menu.get_node("%" + unique) as Label).text


func test_the_character_card_shows_the_character_level_experience_and_points_as_it_opens() -> void:
	player.points = 2
	player.character_level.earn(7) # 5 to reach Character level 2, 2 toward 3
	menu.open()
	assert_eq(_text("LevelNumber"), "2", "the Level badge")
	assert_eq(_text("CharacterLevel"), "Character level 2", "in full (Q7)")
	assert_eq(_text("ExperienceCount"), "2 / 10")
	assert_eq(_text("Points"), "2")
	var full := 0
	for pip in (menu.get_node("%Pips") as Node).get_children():
		if (pip as Control).theme_type_variation == &"ExperiencePipFull":
			full += 1
	assert_eq(menu.get_node("%Pips").get_child_count(), StatusHud.PIPS, "five pips (Q6)")
	assert_eq(full, 1, "2 of 10 is one whole fifth, as the HUD's Experience bar fills them")


# The menu's tiles (Q8, Q9) and its ground (Q11).

func _tiles() -> Array[StringName]:
	var names: Array[StringName] = []
	for button: Node in menu.get_node("%Menu").find_children("*", "Button", true, false):
		if (button as Button).is_visible_in_tree():
			names.append(button.name)
	return names


func test_the_menu_has_resume_skill_bar_and_map_and_no_skill_page_tile() -> void:
	menu.open()
	assert_eq(_tiles(), [&"Resume", &"SkillBarTile", &"MapTile"] as Array[StringName], "Q8")


func test_outside_a_dungeon_the_map_tile_is_faded_and_skipped_by_focus() -> void:
	var map_tile: Button = menu.get_node("%MapTile")
	menu.hide_seed()
	menu.open()
	assert_true(map_tile.disabled)
	assert_eq(map_tile.focus_mode, Control.FOCUS_NONE, "skipped by focus")
	assert_lt(map_tile.modulate.a, 1.0, "faded")
	assert_true(map_tile.is_visible_in_tree(), "still there, so the tiles never move")
	menu.show_seed(1)
	assert_false(map_tile.disabled, "a Dungeon has a Seed and a Map")
	assert_eq(map_tile.focus_mode, Control.FOCUS_ALL)
	assert_eq(map_tile.modulate.a, 1.0)


# The Map pauses the game, and Back returns to where it was opened from (Q12).
func test_the_map_tile_opens_the_map_and_back_returns_to_the_menu_on_the_map_tile() -> void:
	watch_signals(menu)
	menu.show_seed(1)
	menu.open()
	_button("MapTile").pressed.emit()
	assert_signal_emitted_with_parameters(menu, "map_shown", [true])
	assert_true(get_tree().paused, "still paused")
	assert_null(_button("Resume"), "the menu hides behind the Map")
	assert_false(_shows("Pause"), "and so does the Pause button")
	menu.back()
	assert_signal_emitted_with_parameters(menu, "map_shown", [false])
	assert_true(get_tree().paused, "back on the menu, still paused")
	assert_true((menu.get_node("%MapTile") as Button).has_focus(), "focus back on the Map tile")


func test_the_map_opened_from_play_pauses_and_back_returns_to_play() -> void:
	watch_signals(menu)
	menu.open_map()
	assert_true(get_tree().paused)
	assert_signal_emitted_with_parameters(menu, "map_shown", [true])
	assert_false(_shows("Pause"), "no Pause button over the Map")
	menu.back()
	assert_false(get_tree().paused, "play again")
	assert_signal_emitted_with_parameters(menu, "map_shown", [false])
	assert_true(_shows("Pause"), "the Pause button is back")


func test_escape_b_start_and_toggle_map_each_close_the_map() -> void:
	for action: StringName in [&"ui_cancel", &"pause", &"toggle_map"]:
		menu.open_map()
		var press := InputEventAction.new()
		press.action = action
		press.pressed = true
		menu._unhandled_input(press)
		assert_false(get_tree().paused, "%s closed it" % action)


# Whether a visible button of that node name shows.
func _shows(name: String) -> bool:
	return _button(name) != null


func test_the_menu_hides_the_game_behind_an_opaque_ground() -> void:
	menu.open()
	assert_true((menu.get_node("%Menu/Ground") as Control).is_visible_in_tree())
	assert_eq(ThemeDB.get_project_theme().get_color(&"ground", &"Sticker").a, 1.0, "opaque (Q11)")


func test_resume_carries_kenneys_play_icon() -> void:
	var icon := menu.get_node("%Resume/Row/Icon") as TextureRect
	assert_string_contains(icon.texture.resource_path, "kenney_mobile-controls", "Q46")
	assert_eq(icon.texture.resource_path.get_file(), "icon_play.png")


func test_the_skill_bar_tile_shows_a_slot_for_each_slotted_skill() -> void:
	player.skill_bar.set_skill(2, null)
	menu.open()
	var shown: Array[Skill] = []
	for slot in SkillBar.SLOTS:
		var button := menu.get_node("%Slots").get_child(slot) as SkillSlotButton
		if button.visible:
			shown.append(player.skill_bar.skill_in(slot))
	for slot in SkillBar.SLOTS:
		var skill := player.skill_bar.skill_in(slot)
		assert_eq(skill in shown, skill != null, "slot %d" % slot)


func test_on_a_controller_the_menu_shows_select_and_resume_hints() -> void:
	var hints := menu.get_node("%Hints") as ControllerHints
	assert_eq(hints.hints, {"A": "Select", "B": "Resume"})
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_false(hints.visible, "not in play")
	menu.open()
	assert_true(hints.visible)
	menu.show_device(InputDevice.Device.TOUCH)
	assert_false(hints.visible, "not by touch")


func test_the_character_cards_level_badge_sits_wholly_inside_the_card() -> void:
	menu.open()
	await get_tree().process_frame
	await get_tree().process_frame
	var card := menu.find_child("Card", true, false) as Control
	var badge := card.find_child("Badge", true, false) as Control
	assert_true(card.get_global_rect().grow(-16.0).encloses(badge.get_global_rect()), "inside, with room to spare")
