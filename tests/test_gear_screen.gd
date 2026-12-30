extends GutTest
## The mixed Inventory, its independent comparison, and the equipment and Stamp actions.

const Fixture := preload("res://tests/fixture.gd")
const MenuScene := preload("res://ui/pause_menu.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")
const EMBLEM := preload("res://tests/gear_fixture/emblem_cap.tres")
const HAT := GearPiece.Area.HEADWEAR
const PAW := GearPiece.Area.CASTING_PAW
const BACK := GearPiece.Area.BACK

var menu: PauseMenu
var screen: GearScreen
var player: Player
var _window_aspect: Window.ContentScaleAspect


func before_each() -> void:
	_window_aspect = get_window().content_scale_aspect
	player = Fixture.player(self)
	for word: StringName in [&"airmail", &"zombie", &"clockwork"]:
		Fixture.gear(player, word)
	player.satchel.worn(HAT).stamps.resize(1)
	player.satchel.unseen.clear()
	var hud: SkillBarHud = HudScene.instantiate()
	hud.player = player
	menu = MenuScene.instantiate()
	menu.player = player
	menu.hud = hud
	# On a layer of their own, above GUT's window (layer 128), so clicks reach them.
	var layer: CanvasLayer = add_child_autofree(CanvasLayer.new())
	layer.layer = 129
	layer.add_child(menu)
	layer.add_child(hud)
	screen = menu.get_node("%GearScreen")


func after_each() -> void:
	if Console.is_open(): # a test opened it, or failed with it open
		Console._toggle_panel()
	get_tree().paused = false
	Input.emulate_touch_from_mouse = false
	get_window().content_scale_aspect = _window_aspect
	Appearance.forget_session()


func _open() -> void:
	menu.open()
	(menu.get_node("%GearTag") as Button).pressed.emit()


func _tiles() -> Array[GearTile]:
	var tiles: Array[GearTile] = []
	for tile: GearTile in screen.get_node("%Tiles").get_children():
		if not tile.is_queued_for_deletion():
			tiles.append(tile)
	return tiles


func _title(tile: GearTile) -> String:
	if tile.gear:
		return tile.gear.title()
	var row := roundi(tile.position.y / GearScreen.TILE_STEP)
	var column := roundi(tile.position.x / GearScreen.TILE_STEP)
	return ["Bare head", "Natural paw", "Natural tail"][screen._piece_areas[row * 3 + column]]


func _titles() -> Array[String]:
	var titles: Array[String] = []
	for tile: GearTile in _tiles():
		titles.append(_title(tile))
	return titles


func _part(place: GearPiece.Area) -> GearTile:
	return screen.get_node("Parts").get_child(place).get_child(0) as GearTile


func _checked() -> Array[bool]:
	var checks: Array[bool] = []
	for tile in _tiles():
		checks.append((tile.get_node("Check") as Control).visible)
	return checks


func _shown(unique: String) -> bool:
	return (screen.get_node("%" + unique) as Control).is_visible_in_tree()


func _text(unique: String) -> String:
	return (screen.get_node("%" + unique) as Label).text


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		get_viewport().push_input(event, true)


func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		get_viewport().push_input(event, true)


func test_it_opens_on_the_worn_piece_in_one_mixed_inventory() -> void:
	_open()
	assert_true(screen.visible)
	assert_eq(_text("Heading"), "Inventory")
	assert_eq(_titles(), ["Postal cap", "Airmail hat", "Bare head", "Natural paw", "Zombie hare paw", "Natural tail", "Clockwork tail"] as Array[String])
	assert_eq(_checked(), [true, false, false, true, false, true, false] as Array[bool])
	assert_eq(_text("Owned"), "4", "count only the actual pieces, including the cap")
	assert_eq(_text("Name"), "Postal cap", "the first tile selected")
	assert_eq(_text("Words"), "Common, equipped")
	assert_false(_shown("Stats"), "the plain cap has no Stats")
	assert_true(_shown("Remove"), "worn Gear can come off")
	assert_false(_shown("Equip"))


func test_a_plain_piece_shows_its_workbench_rank() -> void:
	var satchel := player.satchel
	satchel.gold = 25
	satchel.scrap = 1
	var bench := Workbench.new(satchel, 2)
	assert_eq(bench.upgrade(satchel.worn(HAT), 0, 0), "")
	_open()
	assert_eq(_text("Stats"), "+11 health\nWorkbench rank 1")
	assert_true(_shown("Stats"))


func test_selecting_only_browses() -> void:
	_open()
	var before := Console.execute("gear")
	_tiles()[1].grab_focus(true)
	assert_eq(_text("Name"), "Airmail hat")
	assert_eq(_text("Words"), "Common")
	assert_false(_shown("Power"))
	assert_eq(_text("Instead"), "Postal cap · Common\nNo extra power.")
	assert_true(_shown("Equip"))
	assert_false(_shown("Remove"))
	assert_eq(Console.execute("gear"), before, "the fox is unchanged")
	assert_true(_tiles()[1]._selected, "the double border marks the selection")
	assert_true(_checked()[0], "the check stays on the worn piece")


# Equip, then Remove, in each area: the first tile and its check follow what the fox wears, the
# previous Gear joins the Spares, and the natural part or bare head has no action.
func test_equip_and_remove_in_each_area() -> void:
	var cases := {
		HAT: ["Postal cap", "Airmail hat", "Bare head"],
		PAW: ["Natural paw", "Zombie hare paw", "Natural paw"],
		BACK: ["Natural tail", "Clockwork tail", "Natural tail"],
	}
	for area: GearPiece.Area in cases:
		var names: Array[String] = []
		names.assign(cases[area] as Array)
		screen.area = area
		_open()
		assert_eq(_text("Name"), names[0], "%s: worn selected" % area)
		var grid_order := _titles()
		var spare := _tiles()[grid_order.find(names[1])]
		spare.grab_focus(true)
		(screen.get_node("%Equip") as Button).pressed.emit()
		assert_eq(player.appearance.worn(area).title, names[1], "%s: equipped" % area)
		assert_eq(_titles(), grid_order, "the pieces keep their places")
		assert_true(_checked()[grid_order.find(names[1])], "the new piece is checked")
		assert_eq(_text("Name"), names[1], "selected")
		assert_true(_shown("Stamp"), "the Confirmation stamp")
		assert_false(_shown("Equip") or _shown("Remove"))
		(screen.get_node("%Remove") as Button).pressed.emit() # hidden, as a second tap would find it
		assert_eq(player.appearance.worn(area).title, names[1], "the stamp holds the result")
		_pad(JOY_BUTTON_RIGHT_SHOULDER)
		_pad(JOY_BUTTON_LEFT_SHOULDER)
		assert_false(_shown("Stamp"), "until the selection changes")
		(screen.get_node("%Remove") as Button).pressed.emit()
		var worn := player.appearance.worn(area)
		assert_eq(worn.title if worn else "Bare head", names[2], "%s: removed" % area)
		assert_eq(_text("Name"), names[2], "the natural choice is selected")
		assert_false(_shown("Equip") or _shown("Remove") or _shown("Stamp"), "nothing to do to it")
		menu.back()
		menu.back()


func test_a_swap_keeps_the_order_and_updates_worn_indicators() -> void:
	_open()
	var order := _titles()
	_tiles()[1].grab_focus(true)
	(screen.get_node("%Equip") as Button).pressed.emit()
	assert_eq(_titles(), order)
	assert_eq(_text("Instead"), "Previously wore Postal cap")
	assert_eq(_part(HAT).gear, player.satchel.worn(HAT))
	_tiles()[0].grab_focus(true)
	(screen.get_node("%Equip") as Button).pressed.emit()
	assert_eq(_titles(), order)
	assert_eq(_part(HAT).gear, player.satchel.worn(HAT))


func test_it_shows_only_what_the_player_has_and_the_three_natural_choices() -> void:
	player.satchel.start_anew()
	_open()
	assert_eq(_titles(), ["Postal cap", "Bare head", "Natural paw", "Natural tail"] as Array[String])
	assert_eq(_text("Count"), "0 stamps")
	assert_eq(_text("Owned"), "1")
	Fixture.gear(player, &"airmail")
	player.satchel.gain(Stamp.named(&"thorn", 1))
	menu.back()
	_open()
	assert_eq(_titles(), ["Postal cap", "Airmail hat", "Bare head", "Natural paw", "Natural tail"] as Array[String])
	assert_eq(_text("Count"), "1 stamp")
	assert_eq(_text("Owned"), "2")


func test_the_worn_tiles_and_shoulders_reveal_a_worn_choice_without_rebuilding_the_grid() -> void:
	_open()
	var first := _tiles()[0]
	_part(PAW).pressed.emit()
	assert_eq(_text("Name"), "Natural paw")
	assert_same(_tiles()[0], first)
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(_text("Name"), "Natural tail")
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(_text("Name"), "Postal cap", "wraps from Back to Headwear")
	_pad(JOY_BUTTON_LEFT_SHOULDER)
	assert_eq(_text("Name"), "Natural tail")


# A tap at `at` in the viewport, down and up, through the GUI as a finger's would come.
func _tap(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = pressed
		press.position = at
		get_viewport().push_input(press, true)


func _with_many_spares() -> void:
	var body := player.appearance.body.duplicate() as GearBody
	body.pieces = player.appearance.body.pieces.duplicate()
	for i in 40: # more than fit even in the tests' square window
		var hat := EMBLEM.duplicate() as GearPiece
		hat.word = StringName("emblem%d" % i)
		hat.title = "Emblem cap %d" % i
		body.pieces.append(hat)
	player.appearance.body = body
	player.satchel.own_everything()


func test_tapping_the_foxs_head_paw_or_tail_opens_that_area_at_its_first_tile() -> void:
	_open()
	await wait_process_frames(2) # the Standee turns to the camera
	var fox := screen.get_node("Fox") as StandeePicture
	var body := player.appearance.body
	var at: Dictionary[GearPiece.Area, Vector2] = {}
	for area: GearPiece.Area in [PAW, BACK, HAT]:
		var middle := GearPrint.middle(body, 0, area, player.appearance.worn(area)) * body.resolution
		at[area] = fox.get_global_rect().position + fox.shown_at(fox.standee.print_point(middle))
		assert_true(fox.get_global_rect().has_point(at[area]), "%s on the picture" % area)
	assert_lt(at[HAT].y, at[PAW].y, "the head above the paw")
	assert_lt(at[HAT].y, at[BACK].y, "and above the tail")
	for area: GearPiece.Area in [PAW, BACK, HAT]:
		_tiles()[1].grab_focus(true)
		_tap(at[area])
		assert_eq(_text("Area"), GearScreen.HEADINGS[area].to_upper())
		assert_eq(screen._selected.gear, player.satchel.worn(area))
	_tap(fox.get_global_rect().position + Vector2(4.0, 4.0))
	assert_eq(_text("Area"), "HEADWEAR", "the courtyard's corner is no part")
	Fixture.finger(self, at[PAW], true, true)
	Fixture.finger_moves(self, at[BACK], at[BACK] - at[PAW], true)
	Fixture.finger(self, at[PAW], false, true)
	assert_eq(_text("Area"), "HEADWEAR", "returning from a swipe does not select the paw")


func test_on_a_controller_focus_selects_a_acts_and_b_goes_back() -> void:
	_open()
	_press(&"ui_right")
	assert_eq(_text("Name"), "Airmail hat", "moving focus selects")
	_press(&"ui_accept")
	assert_eq(player.appearance.worn(HAT).title, "Airmail hat", "A equips")
	_press(&"ui_accept")
	assert_eq(player.appearance.worn(HAT).title, "Airmail hat", "the stamp holds against a second A")
	_press(&"ui_right")
	_press(&"ui_left")
	_press(&"ui_accept")
	assert_null(player.appearance.worn(HAT), "A removes the worn piece")
	_press(&"ui_cancel")
	assert_true((menu.get_node("%Menu") as Control).visible, "B goes back to the pause menu")


func test_on_a_controller_the_hints_name_the_action() -> void:
	menu.show_device(InputDevice.Device.CONTROLLER)
	_open()
	var hints := screen.get_node("%Hints") as ControllerHints
	assert_true(hints.is_visible_in_tree())
	await wait_process_frames(2)
	assert_true(SafeArea.within_margin(screen).encloses(hints.get_global_rect()))
	assert_false(hints.get_global_rect().intersects((screen.get_node("%Equip") as Control).get_global_rect()))
	var word := ((hints.get_child(0) as Control).get_child(1) as Label)
	assert_eq(word.text, "Remove")
	_tiles()[1].grab_focus(false)
	assert_eq(word.text, "Equip")
	screen.area = PAW
	_open()
	assert_false((hints.get_child(0) as Control).visible, "nothing to do to a natural paw")


# Far more Spares than fit: 400 for the head, their Rarities and Sockets mixed.
func _with_a_full_satchel() -> void:
	var hats := player.appearance.body.pieces_for(HAT).filter(func(piece: GearPiece) -> bool: return not piece.is_natural() and not piece.is_starting)
	for i in 400:
		var gear := Gear.plain(hats[i % hats.size()] as GearPiece)
		gear.rarity = i % 7 % Rarity.WORDS.size() as Rarity.Tier
		gear.stamps.resize(i % 3)
		player.satchel.gear.append(gear)


# The tiles in view, row by row, and that they lie as in a full grid.
func _in_view() -> Array[GearTile]:
	var tray := screen.get_node("%Tray") as ScrollContainer
	var found: Array[GearTile] = []
	for tile in _tiles():
		if tile.get_global_rect().intersects(tray.get_global_rect()):
			found.append(tile)
	found.sort_custom(func(a: GearTile, b: GearTile) -> bool:
		return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	for i in found.size() - 1:
		var step := found[i + 1].position - found[i].position
		assert_true(step in [Vector2(106, 0), Vector2(-212, 106)], "no gap after tile %d: %s" % [i, step])
	return found


func test_a_full_satchel_makes_few_tiles_and_scrolls_past_every_piece_once_in_order() -> void:
	_with_a_full_satchel()
	_open()
	await wait_process_frames(2)
	var tray := screen.get_node("%Tray") as ScrollContainer
	var seen: Array[Gear] = []
	while true:
		for tile in _in_view():
			if tile.gear == null:
				continue
			if tile.gear not in seen:
				seen.append(tile.gear)
			assert_eq((tile.get_node("Check") as Control).visible, player.satchel.is_worn(tile.gear), "checked if worn")
			assert_eq((tile.get_node("Sockets") as SocketMarks).count(), tile.gear.stamps.size(), "its own Sockets")
		var before := tray.scroll_vertical
		tray.scroll_vertical += 300
		await wait_process_frames(2)
		if tray.scroll_vertical == before:
			break
	assert_lt(_tiles().size(), 100, "tiles, for 402 pieces")
	assert_eq(seen.size(), 404, "every owned piece")
	assert_eq(seen[0], player.satchel.worn(HAT), "the worn one first")
	var body := player.appearance.body.pieces_for(HAT)
	for i in range(1, seen.size() - 2):
		var a := seen[i - 1]
		var b := seen[i]
		assert_true([body.find(a.piece), -a.rarity, -a.stamps.size()] <= [body.find(b.piece), -b.rarity, -b.stamps.size()], "in order at %d" % i)


func test_holding_down_goes_through_a_full_satchel_row_by_row_and_back() -> void:
	_with_a_full_satchel()
	_open()
	await wait_process_frames(2)
	var tray := screen.get_node("%Tray") as ScrollContainer
	var rows := ceili(float(screen._pieces.size()) / 3.0)
	for row in range(1, rows):
		_press(&"ui_down")
		assert_eq(screen._selected.position, Vector2(0, row * 106), "one row on")
		assert_eq(get_viewport().gui_get_focus_owner(), screen._selected)
		await wait_process_frames(1)
	assert_true(tray.get_global_rect().grow(1.0).encloses(screen._selected.get_global_rect()), "the last row in view")
	for row in range(rows - 2, -1, -1):
		_press(&"ui_up")
		await wait_process_frames(1)
	assert_eq(screen._selected, _tiles()[0])
	assert_eq(tray.scroll_vertical, 0, "at the top again")
	assert_true(_shown("Remove"), "on the worn piece")


func test_scrolled_far_away_the_selected_piece_stays_and_focus_goes_on_from_it() -> void:
	_with_a_full_satchel()
	_open()
	await wait_process_frames(2)
	for i in 7:
		_press(&"ui_down")
	var chosen := screen._selected.gear
	var tray := screen.get_node("%Tray") as ScrollContainer
	tray.scroll_vertical = 9000
	await wait_process_frames(2)
	assert_gt(_in_view()[0].position.y, 8800.0, "far down")
	assert_eq(screen._selected.gear, chosen, "still the selected piece")
	assert_eq(screen._selected.position, Vector2(0, 7 * 106), "in its place")
	for tile in _in_view():
		assert_false(tile._selected, "no other looks selected")
	_press(&"ui_down")
	await wait_process_frames(2)
	assert_eq(screen._selected.position, Vector2(0, 8 * 106), "the row under it")
	assert_true(tray.get_global_rect().grow(1.0).encloses(screen._selected.get_global_rect()), "in view")


func test_tab_goes_through_a_full_satchel_piece_by_piece_wherever_it_was_scrolled() -> void:
	_with_a_full_satchel()
	_open()
	await wait_process_frames(2)
	var tray := screen.get_node("%Tray") as ScrollContainer
	for to: int in [9000, 300, 5000]:
		tray.scroll_vertical = to
		await wait_process_frames(2)
	screen._go_to(_in_view()[0], false)
	var from := roundi(screen._selected.position.y / 106.0) * 3 + roundi(screen._selected.position.x / 106.0)
	for key: StringName in [&"ui_focus_next", &"ui_focus_prev"]:
		for i in 40:
			_press(key)
			await wait_process_frames(1)
			from += 1 if key == &"ui_focus_next" else -1
			assert_eq(screen._selected.position, Vector2(from % 3, from / 3) * 106.0, "%s %d" % [key, i])
	screen._go_to(_tiles()[0], false)
	await wait_process_frames(1)
	_press(&"ui_focus_prev")
	assert_eq(screen._selected.gear, screen._pieces[-1], "around from the first to the last")
	await wait_process_frames(1)
	_press(&"ui_focus_next")
	assert_eq(screen._selected.gear, screen._pieces[0], "and back")


func test_a_new_height_of_the_window_leaves_the_grid_where_it_was_scrolled() -> void:
	_with_a_full_satchel()
	_open()
	await wait_process_frames(2)
	(screen.get_node("Back") as Button).focus_mode = Control.FOCUS_ALL
	(screen.get_node("Back") as Button).grab_focus() # no tile: that is fine too
	var tray := screen.get_node("%Tray") as ScrollContainer
	tray.scroll_vertical = 5000
	await wait_process_frames(2)
	tray.size.y -= 60.0
	await wait_process_frames(2)
	assert_eq(tray.scroll_vertical, 5000)


func test_it_opens_on_a_new_piece_far_down_and_marks_the_others() -> void:
	_with_a_full_satchel()
	var far := player.satchel.gear.filter(func(gear: Gear) -> bool:
		return gear.piece == player.satchel.gear[-1].piece and not player.satchel.is_worn(gear))
	for gear: Gear in far:
		player.satchel.unseen.append(gear)
	_open()
	await wait_process_frames(3)
	var chosen := screen._selected.gear
	assert_true(chosen in far, "a new one selected")
	assert_eq(player.satchel.unseen.size(), far.size() - 1, "only that one looked at")
	for tile in _in_view():
		assert_eq((tile.get_node("New") as Control).visible, tile.gear in player.satchel.unseen, _title(tile))
	assert_true(_in_view().has(screen._selected), "in view")


func test_a_natural_choice_remains_when_an_area_has_no_owned_gear() -> void:
	screen.area = PAW
	player.satchel.gear = player.satchel.gear.filter(func(gear: Gear) -> bool: return gear.piece.area != PAW)
	menu.show_device(InputDevice.Device.CONTROLLER)
	_open()
	assert_has(_titles(), "Natural paw")
	assert_does_not_have(_titles(), "Zombie hare paw")
	assert_eq(_text("Name"), "Natural paw")
	assert_eq(get_viewport().gui_get_focus_owner(), screen._selected, "focus on it")
	assert_false((screen.get_node("%Hints").get_child(0) as Control).visible, "no A: nothing to do")
	_press(&"ui_accept")
	assert_eq(player.appearance.worn(PAW).title, "Natural paw")


func test_a_drag_in_the_grid_leaves_the_selection_and_focus_and_a_tap_selects() -> void:
	_with_many_spares()
	_open()
	await wait_process_frames(2)
	var cap := _tiles()[0]
	var tray := screen.get_node("%Tray") as ScrollContainer
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = _tiles()[4].get_global_rect().get_center()
	get_viewport().push_input(press, true) # the finger lands on a Spare, which Godot focuses
	tray.scroll_started.emit() # and moves past the dead zone
	press.pressed = false
	get_viewport().push_input(press, true) # and lifts on it
	tray.scroll_ended.emit()
	assert_eq(_text("Name"), "Postal cap", "the selection stays")
	assert_eq(get_viewport().gui_get_focus_owner(), cap, "and focus")
	_tap(_tiles()[4].get_global_rect().get_center())
	assert_eq(_text("Name"), _titles()[4], "a tap selects")
	assert_eq(get_viewport().gui_get_focus_owner(), _tiles()[4])
	assert_eq(player.appearance.worn(HAT).title, "Postal cap", "and only selects")


# Drags the grid from `at`, `by` a frame, `times` over, and checks that it follows. Where the finger ends.
func _drag(at: Vector2, by: float, times: int, mouse: bool) -> Vector2:
	var tray := screen.get_node("%Tray") as ScrollContainer
	for i in times:
		var before := tray.scroll_vertical
		at.y += by
		Fixture.finger_moves(self, at, Vector2(0.0, by), mouse)
		await wait_process_frames(1)
		assert_almost_eq(tray.scroll_vertical, before - by, 1.0, "with the finger, %d" % i)
	return at


func test_a_drag_from_an_unselected_tile_far_down_follows_the_finger_and_gives_focus_back() -> void:
	Input.emulate_touch_from_mouse = true
	_with_a_full_satchel()
	_open()
	await wait_process_frames(2)
	var tray := screen.get_node("%Tray") as ScrollContainer
	for mouse: bool in [false, true]:
		screen._go_to(_tiles()[0], true)
		await wait_process_frames(2)
		for i in 7:
			_press(&"ui_down")
		var chosen := screen._selected
		var gear := chosen.gear
		tray.scroll_vertical = 5000
		await wait_process_frames(2)
		var tile := _in_view()[7]
		assert_ne(tile, chosen)
		var at := tile.get_global_rect().get_center()
		Fixture.finger(self, at, true, mouse)
		assert_eq(get_viewport().gui_get_focus_owner(), tile, "Godot focuses the tile it lands on")
		at = await _drag(at, -20.0, 10, mouse)
		assert_eq(get_viewport().gui_get_focus_owner(), chosen, "focus is back, mouse %s" % mouse)
		Fixture.finger(self, at, false, mouse)
		var lifted := tray.scroll_vertical
		await wait_process_frames(10)
		assert_gt(tray.scroll_vertical, lifted, "and it rolls on")
		assert_eq(screen._selected, chosen, "nothing selected")
		assert_eq(chosen.gear, gear)
		_press(&"ui_down")
		await wait_process_frames(2)
		assert_eq(screen._selected.position, chosen.position + Vector2(0, 106), "a key goes on from there")
		assert_true(tray.get_global_rect().grow(1.0).encloses(screen._selected.get_global_rect()), "in view")
		tray.scroll_vertical = 5000
		await wait_process_frames(2)
		tile = _in_view()[7]
		for down: bool in [true, false]:
			Fixture.finger(self, tile.get_global_rect().get_center(), down, mouse)
		assert_eq(screen._selected, tile, "a tap selects")


func test_a_drag_goes_on_when_the_tile_under_the_finger_moves_to_another_piece() -> void:
	Input.emulate_touch_from_mouse = true
	_with_a_full_satchel()
	_open()
	await wait_process_frames(2)
	(screen.get_node("%Tray") as ScrollContainer).scroll_vertical = 3000
	await wait_process_frames(2)
	var worn := _tiles()[0]
	var tile := _in_view()[7]
	var gear := tile.gear
	var at := tile.get_global_rect().get_center()
	Fixture.finger(self, at, true)
	at = await _drag(at, -40.0, 60, false)
	assert_ne(tile.gear, gear, "it shows another piece")
	Fixture.finger(self, at, false)
	assert_eq(get_viewport().gui_get_focus_owner(), worn, "focus stayed")
	assert_eq(screen._selected, worn, "and the selection")
	assert_eq(worn.gear, player.satchel.worn(HAT), "on the same piece")


func test_the_picture_stops_drawing_when_equip_is_followed_by_back_and_resume() -> void:
	_open()
	_tiles()[1].grab_focus(true)
	(screen.get_node("%Equip") as Button).pressed.emit()
	var view := screen.get_node("Fox/View") as SubViewport
	assert_eq(view.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "the equip effect plays")
	menu.back()
	menu.back()
	assert_false(get_tree().paused, "back in play")
	await wait_seconds(GearScreen.EQUIP_SECONDS + 0.2)
	assert_eq(view.render_target_update_mode, SubViewport.UPDATE_DISABLED, "not drawn in play")


func test_a_change_by_the_console_shows_and_the_screens_own_keeps_its_stamp() -> void:
	_open()
	Console.execute("gear hat airmail")
	await wait_process_frames(2)
	assert_false(_checked()[0], "the old piece is unchecked")
	assert_true(_checked()[1], "the new worn piece holds its place")
	_tiles()[0].grab_focus(true)
	(screen.get_node("%Equip") as Button).pressed.emit()
	player.appearance.printed.emit()
	assert_true(_shown("Stamp"), "its own Equip's print keeps the stamp")


func test_the_shoulder_buttons_leave_the_open_console_alone() -> void:
	_open()
	Console._toggle_panel(true)
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(_text("Heading"), "Inventory")


func test_the_stamp_is_gone_after_back_and_reopening() -> void:
	_open()
	_tiles()[1].grab_focus(true)
	(screen.get_node("%Equip") as Button).pressed.emit()
	assert_true(_shown("Stamp"))
	menu.back()
	(menu.get_node("%GearTag") as Button).pressed.emit()
	assert_false(_shown("Stamp"))
	assert_true(_shown("Remove"), "the worn Airmail hat can come off")


func test_controls_are_touch_targets_inside_the_safe_area() -> void:
	var target := float(ThemeDB.get_project_theme().get_constant(&"touch_target", &"Sticker"))
	_open()
	_tiles()[1].grab_focus(true)
	await wait_process_frames(2)
	var inside := SafeArea.within_margin(screen)
	for control: Control in [screen.get_node("Back"), _part(HAT), _part(PAW), _part(BACK),
			screen.get_node("%Equip"), _tiles()[0], _tiles()[1]]:
		assert_gte(control.size.y, target, control.name)
		assert_gte(control.size.x, target, control.name)
		assert_true(inside.grow(0.5).encloses(control.get_global_rect()), "%s inside the safe area" % control.name)


func test_equipped_stays_clear_of_the_hat_with_controller_hints() -> void:
	_open()
	menu.show_device(InputDevice.Device.CONTROLLER)
	await wait_process_frames(2)
	var label := screen.get_node("%Equipped") as Control
	var fox := screen.get_node("Fox") as Control
	assert_lte(label.get_global_rect().end.y, fox.global_position.y)
	var camera := (fox.get_node("View") as SubViewport).get_camera_3d()
	assert_gte(camera.size / fox.size.aspect(), GearScreen.FOX_VIEW_HEIGHT - 0.001)


func test_a_wear_gear_tip_on_a_natural_choice_points_to_a_visible_spare() -> void:
	_open()
	var bare := _tiles().filter(func(tile: GearTile) -> bool: return tile.gear == null)[0] as GearTile
	bare.grab_focus()
	await wait_process_frames(2)
	var targets := menu.targets(Tips.Tip.WEAR_GEAR)
	assert_eq(targets.size(), 1)
	var spare := targets[0] as GearTile
	assert_not_null(spare)
	if spare:
		assert_true(spare.is_visible_in_tree())
		assert_not_null(spare.gear)
		assert_false(player.satchel.is_worn(spare.gear))


# Sockets and Stamps (.scratch/gear-and-loot/spec.md).

func _sockets() -> Array[GearTile]:
	var found: Array[GearTile] = []
	found.assign(screen.get_node("%Sockets").get_children())
	return found


func _gain_stamps(words: Array[String]) -> void:
	for word in words:
		Console.execute("loot stamp " + word)


func test_a_pressed_socket_shows_the_stamps_and_sticks_the_chosen_one_in() -> void:
	_gain_stamps(["thorn_1", "thorn_1", "heart_2"])
	_open()
	assert_eq(_sockets().size(), 1, "the cap's one Socket")
	assert_eq((_tiles()[0].get_node("Sockets") as SocketMarks).count(), 1, "on its tile too")
	assert_false((_tiles()[1].get_node("Sockets") as Control).visible, "the airmail hat has none")
	assert_true((_sockets()[0].get_node("New") as Control).visible, "a loose Stamp waits for it")
	_sockets()[0].pressed.emit()
	assert_eq(_text("Heading"), "Stamps")
	assert_eq(_tiles().size(), 3, "the empty Socket, two kinds of Stamp")
	assert_eq(_text("Name"), "Thorn stamp", "the first loose one selected")
	assert_eq(_text("Power"), "+30% stagger duration")
	(screen.get_node("%Equip") as Button).pressed.emit()
	var cap := player.satchel.worn(HAT)
	assert_eq(cap.stamps[0], Stamp.named(&"thorn", 1))
	assert_true(_shown("Stamp"), "the Confirmation stamp")
	assert_eq(_tiles()[0].stamp, Stamp.named(&"thorn", 1), "what it holds first")
	menu.back()
	assert_true(screen.visible, "Back closes the Socket first")
	assert_eq(_text("Name"), "Postal cap")
	assert_false(_shown("Power"), "the Stamp line cleared")
	assert_eq(_sockets()[0].stamp, Stamp.named(&"thorn", 1))
	_sockets()[0].pressed.emit()
	(screen.get_node("%Remove") as Button).pressed.emit()
	assert_null(cap.stamps[0], "taken out")
	assert_eq(player.satchel.stamps.size(), 3)


func test_a_socket_lists_the_loose_stamps_by_kind_the_higher_grade_first_with_their_copies() -> void:
	_gain_stamps(["clover_1", "heart_1", "thorn_1", "heart_3", "thorn_2", "heart_1"])
	_open()
	_sockets()[0].pressed.emit()
	var words := _tiles().slice(1).map(func(tile: GearTile) -> String:
		var copies := tile.get_node("Copies") as Label
		return tile.stamp.word() + (copies.text if copies.visible else ""))
	assert_eq(words, ["thorn_2", "thorn_1", "heart_3", "heart_1×2", "clover_1"])


func test_a_socket_refresh_keeps_a_loose_stamp_distinct_from_the_held_copy() -> void:
	_gain_stamps(["thorn_1", "thorn_1"])
	var stamp := Stamp.named(&"thorn", 1)
	var cap := player.satchel.worn(HAT)
	assert_eq(player.satchel.stick(cap, stamp, 0), "")
	_open()
	_sockets()[0].pressed.emit()
	_tiles()[1].grab_focus(false)
	assert_true(_shown("Equip"), "the loose copy can be stuck in")
	player.satchel.gain_gold(1)
	await wait_process_frames(2)
	assert_eq(screen._selected.get_index(), 1)
	assert_true(_shown("Equip"), "refresh keeps the loose copy selected")
	assert_false(_shown("Remove"), "the held copy remains a separate choice")


func test_on_a_controller_x_opens_a_socket_a_sticks_and_y_presses() -> void:
	_gain_stamps(["thorn_1", "thorn_1", "thorn_1"])
	_open()
	_press(&"ui_left") # shows focus
	_pad(JOY_BUTTON_X)
	assert_eq(_text("Heading"), "Stamps")
	assert_true(_shown("Press"))
	_pad(JOY_BUTTON_Y)
	assert_eq(player.satchel.stamps, [Stamp.named(&"thorn", 2)] as Array[Stamp], "three into one better")
	assert_eq(_text("Name"), "Thorn stamp")
	assert_false(_shown("Press"))
	_press(&"ui_right")
	_press(&"ui_accept")
	assert_eq(player.satchel.worn(HAT).stamps[0], Stamp.named(&"thorn", 2))
	_press(&"ui_cancel")
	assert_eq(_text("Heading"), "Inventory")


func test_the_arrows_go_from_socket_to_socket() -> void:
	player.satchel.worn(HAT).stamps.resize(2)
	_open()
	assert_eq(_sockets().size(), 2)
	_sockets()[0].pressed.emit()
	assert_string_contains(_text("Area"), "SOCKET 1 · Postal cap")
	(screen.get_node("AreaBar/Next") as Button).pressed.emit()
	assert_string_contains(_text("Area"), "SOCKET 2 · Postal cap")


func test_several_of_a_kind_show_the_rarest_first_and_what_each_would_change() -> void:
	var better := Fixture.gear(player, &"airmail", Rarity.Tier.EPIC)
	better.affixes = {Affix.named(&"sharp"): 11, Affix.named(&"brisk"): 5, Affix.named(&"roots"): 17}
	player.satchel.worn(HAT).affixes = {Affix.named(&"roots"): 20}
	player.satchel.unseen.clear()
	_open()
	assert_eq(_titles().slice(0, 3), ["Postal cap of Roots", "Sharp airmail hat of Roots", "Airmail hat"] as Array[String])
	_tiles()[1].grab_focus(true)
	assert_eq(_text("Name"), "Sharp airmail hat of Roots")
	assert_eq(_text("Words"), "Epic")
	assert_string_contains(_text("Instead"), "Postal cap of Roots")
	assert_eq(_text("Stats"), "+11% damage\n-5% cooldown\n+17 health")
	assert_false((screen.get_node("%Power") as Control).visible, "only a legendary one has a power")
	var stats := screen.get_node("%StatList") as StatList
	assert_eq([Stat.Id.DAMAGE, Stat.Id.COOLDOWN, Stat.Id.HEALTH, Stat.Id.SPEED].map(stats.change_line), ["+11", "-5", "-3", ""])
	(screen.get_node("%Equip") as Button).pressed.emit()
	assert_true(player.satchel.is_worn(better))
	assert_eq(stats.change_line(Stat.Id.DAMAGE), "")
	_tiles()[2].grab_focus(true)
	assert_eq(_text("Words"), "Common")
	assert_string_contains(_text("Instead"), "Sharp airmail hat of Roots · Epic")


func test_a_legendary_piece_says_what_its_power_does() -> void:
	Fixture.gear(player, &"zombie", Rarity.Tier.LEGENDARY, 1)
	_open()
	assert_eq(_text("Words"), "Legendary")
	assert_string_contains(_text("Instead"), "Natural paw")
	assert_eq(_text("Power"), player.appearance.body.piece_called(&"zombie").power_line)


func test_it_opens_on_a_new_piece_which_is_then_no_longer_new() -> void:
	Fixture.gear(player, &"postmark")
	_open()
	assert_eq(_text("Area"), "CASTING PAW")
	assert_eq(_text("Name"), "Postmark paw")
	assert_true(_shown("Equip"), "one press from wearing it")
	assert_eq(player.satchel.unseen.size(), 0)


# A bar that takes room only while it shows narrows the lines, which can hide it again, without end: that
# filled the engine's message queue and crashed the game on an iPhone.
func test_the_lines_keep_their_width_whether_the_scroll_bar_shows_or_not() -> void:
	Fixture.gear(player, &"sender", Rarity.Tier.LEGENDARY, 1)
	_open()
	assert_true(_shown("Power"))
	var about := screen.get_node("%About") as ScrollContainer
	var lines := about.get_node(^"Text") as Control
	about.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var widths: Dictionary[float, bool] = {}
	var shown: Dictionary[bool, bool] = {}
	for height: float in [1200.0, 20.0]:
		about.custom_minimum_size.y = height
		await wait_process_frames(3)
		widths[lines.size.x] = true
		shown[lines.size.y > about.size.y] = true
	assert_eq(shown.size(), 2, "once with room to spare, once too long")
	assert_eq(widths.size(), 1, str(widths))


func test_reading_a_long_comparison_keeps_the_fox_grid_and_action_still() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_with_many_spares()
	var chosen := Fixture.gear(player, &"postmark", Rarity.Tier.LEGENDARY, 3)
	chosen.affixes = {Affix.named(&"sharp"): 11, Affix.named(&"brisk"): 5, Affix.named(&"roots"): 17}
	_open()
	await wait_process_frames(3)
	var comparison := screen.get_node("%About") as ScrollContainer
	var tray := screen.get_node("%Tray") as ScrollContainer
	var fox := screen.get_node("Fox") as Control
	var action := screen.get_node("%Equip") as Control
	var strip := screen.get_node("%SelectedPiece") as Control
	var bounds := [fox.get_global_rect(), tray.get_global_rect(), action.get_global_rect()]
	assert_false(strip.visible)
	var before := tray.scroll_vertical
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_RIGHT_Y
	stick.axis_value = 1.0
	get_viewport().push_input(stick, true)
	await wait_process_frames(90)
	stick.axis_value = 0.0
	get_viewport().push_input(stick, true)
	var last := screen.get_node("%StatList/HealthPerKill") as Label
	assert_true(strip.visible)
	assert_eq(_text("SelectedName"), chosen.title())
	assert_eq((screen.get_node("%SelectedRarity") as RarityMark).rarity, chosen.rarity)
	assert_true(comparison.get_global_rect().grow(1.0).encloses(last.get_global_rect()))
	assert_true(comparison.get_global_rect().end.y <= strip.get_global_rect().position.y)
	assert_true(strip.get_global_rect().end.y <= action.get_global_rect().position.y)
	assert_eq([fox.get_global_rect(), tray.get_global_rect(), action.get_global_rect()], bounds)
	assert_eq(tray.scroll_vertical, before)
	assert_eq(screen._selected.gear, chosen)
	_pad(JOY_BUTTON_LEFT_SHOULDER)
	await wait_process_frames(1)
	assert_eq(comparison.scroll_vertical, 0, "a different piece starts at the top")
	assert_false(strip.visible)


func test_a_touch_scroll_carries_the_exact_piece_through_changes_in_gear() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var first := Fixture.gear(player, &"airmail", Rarity.Tier.EPIC, 3)
	var second := Fixture.gear(player, &"airmail", Rarity.Tier.EPIC, 3)
	first.affixes = {Affix.named(&"sharp"): 11, Affix.named(&"roots"): 17}
	second.affixes = {Affix.named(&"brisk"): 5, Affix.named(&"roots"): 17}
	_open()
	Input.emulate_touch_from_mouse = true
	await wait_process_frames(3)
	var comparison := screen.get_node("%About") as ScrollContainer
	var heading := screen.get_node("%Head") as Control
	var name_label := screen.get_node("%Name") as Label
	var scroll := ceili(heading.position.y + name_label.size.y)
	var at := comparison.get_global_rect().get_center()
	Fixture.finger(self, at, true)
	for step in ceili(scroll / 32.0) + 1:
		at.y -= 32.0
		Fixture.finger_moves(self, at, Vector2(0, -32))
		await wait_process_frames(1)
	Fixture.finger(self, at, false)
	assert_true(_shown("SelectedPiece"))
	assert_eq(_text("SelectedName"), first.title())
	comparison.scroll_vertical = scroll - 1
	assert_false(_shown("SelectedPiece"), "the heading still has room as it returns")
	comparison.scroll_vertical = scroll
	assert_true(_shown("SelectedPiece"), "keep the name even while its Rarity is still on screen")
	for tile in _tiles():
		if tile.gear == second:
			tile.grab_focus(false)
			break
	await wait_process_frames(3)
	assert_same(screen._selected.gear, second)
	assert_eq(comparison.scroll_vertical, 0)
	comparison.scroll_vertical = ceili(heading.position.y + heading.size.y)
	await wait_process_frames(2)
	assert_true(_shown("SelectedPiece"))
	assert_eq(_text("SelectedName"), second.title())
	_sockets()[0].pressed.emit()
	assert_false(_shown("SelectedPiece"))
	assert_eq(_text("SelectedName"), "")
	menu.back()
	await wait_process_frames(3)
	assert_true(_shown("SelectedPiece"))
	assert_eq(_text("SelectedName"), second.title())
	var strip := screen.get_node("%SelectedPiece") as Control
	_tap(strip.get_global_rect().get_center())
	assert_false(player.satchel.is_worn(second), "the strip takes no input")
	var equip := screen.get_node("%Equip") as Button
	_tap(equip.get_global_rect().get_center())
	assert_same(player.satchel.worn(HAT), second)
	assert_true(_shown("Stamp"))
	assert_eq(_text("SelectedName"), second.title())
	for tile in _tiles():
		if tile.gear == null:
			tile.grab_focus(false)
			break
	assert_false(_shown("SelectedPiece"))
	assert_eq(_text("SelectedName"), "")


func test_back_from_a_socket_restores_the_piece_comparison_and_grid_scroll() -> void:
	_with_many_spares()
	var chosen := Fixture.gear(player, &"postmark", Rarity.Tier.LEGENDARY, 3)
	_open()
	await wait_process_frames(3)
	var comparison := screen.get_node("%About") as ScrollContainer
	var tray := screen.get_node("%Tray") as ScrollContainer
	comparison.scroll_vertical = 64
	var inventory := tray.scroll_vertical
	var before := comparison.scroll_vertical
	_sockets()[0].pressed.emit()
	await wait_process_frames(2)
	menu.back()
	await wait_process_frames(3)
	assert_same(screen._selected.gear, chosen)
	assert_eq(tray.scroll_vertical, inventory)
	assert_eq(comparison.scroll_vertical, before)
	assert_eq(get_viewport().gui_get_focus_owner(), screen._selected)


func test_compares_and_equips_exact_rolls_of_the_same_gear_piece() -> void:
	var spare := Fixture.gear(player, &"airmail", Rarity.Tier.EPIC)
	var better := Fixture.gear(player, &"airmail", Rarity.Tier.EPIC)
	spare.affixes[Affix.named(&"sharp")] = 11
	better.affixes[Affix.named(&"sharp")] = 15
	player.satchel.wear(spare)
	player.satchel.unseen.clear()
	_open()
	var tiles := _tiles()
	for tile: GearTile in tiles:
		if tile.gear == better:
			tile.grab_focus(false)
			break
	assert_eq(_text("Name"), spare.title())
	assert_eq(_text("Stats"), "+15% damage")
	assert_eq(_text("Instead"), "%s · Epic\nNo extra power." % spare.title())
	assert_eq((screen.get_node("%StatList") as StatList).change_line(Stat.Id.DAMAGE), "+4")
	(screen.get_node("%Equip") as Button).pressed.emit()
	assert_same(player.satchel.worn(HAT), better)
	assert_true(_shown("Stamp"))
	assert_eq((screen.get_node("%StatList") as StatList).change_line(Stat.Id.DAMAGE), "")


func test_a_vanished_piece_is_refreshed_before_an_action() -> void:
	_open()
	_tiles()[1].grab_focus(true)
	var cap := player.satchel.worn(HAT)
	player.satchel.gear.erase(screen._selected.gear)
	player.satchel.changed.emit()
	(screen.get_node("%Equip") as Button).pressed.emit()
	assert_same(player.satchel.worn(HAT), cap)
	assert_same(screen._selected.gear, cap)
	assert_eq(_text("Owned"), "3")
	assert_true(_shown("Remove"))


func test_a_drag_or_cancelled_press_cannot_equip_a_spare() -> void:
	_open()
	var spare := _tiles()[1]
	spare.grab_focus(false)
	var equip := screen.get_node("%Equip") as Button
	await wait_process_frames(2)
	var at := equip.get_global_rect().get_center()
	var dx := Vector2(26.0, 0)
	Fixture.finger(self, at, true, true)
	Fixture.finger_moves(self, at + dx, dx, true)
	Fixture.finger(self, at, false, true)
	assert_false(player.satchel.is_worn(spare.gear), "coming back to the press still ends a drag")
	Fixture.finger(self, at, true, true)
	screen.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	Fixture.finger(self, at, false, true)
	assert_false(player.satchel.is_worn(spare.gear), "a delayed release after focus loss is ignored")
	Fixture.finger(self, at, true, true)
	var cancelled := InputEventMouseButton.new()
	cancelled.button_index = MOUSE_BUTTON_LEFT
	cancelled.position = at
	cancelled.canceled = true
	get_viewport().push_input(cancelled, true)
	assert_false(player.satchel.is_worn(spare.gear), "a release marked cancelled is ignored")
	Fixture.finger(self, at, true, true)
	Fixture.finger(self, at, false, true)
	assert_true(player.satchel.is_worn(spare.gear), "a new tap still equips")


func test_refresh_invalidates_a_press_already_held_on_equip() -> void:
	_open()
	var spare := _tiles()[1]
	spare.grab_focus(false)
	var gear := spare.gear
	var equip := screen.get_node("%Equip") as Button
	await wait_process_frames(2)
	var at := equip.get_global_rect().get_center()
	Fixture.finger(self, at, true, true)
	player.satchel.gain_gold(10)
	await wait_process_frames(2)
	assert_same(screen._selected.gear, gear)
	Fixture.finger(self, at, false, true)
	assert_false(player.satchel.is_worn(gear), "the release belongs to the old comparison")
	Fixture.finger(self, at, true, true)
	Fixture.finger(self, at, false, true)
	assert_true(player.satchel.is_worn(gear))


func test_a_cancelled_finger_cannot_equip_through_mouse_emulation() -> void:
	_open()
	var spare := _tiles()[1]
	spare.grab_focus(false)
	var equip := screen.get_node("%Equip") as Button
	await wait_process_frames(2)
	var at := equip.get_global_rect().get_center()
	Fixture.finger(self, at, true)
	var cancelled := InputEventScreenTouch.new()
	cancelled.canceled = true
	cancelled.position = get_viewport().get_screen_transform() * at
	Input.parse_input_event(cancelled)
	Input.flush_buffered_events()
	assert_false(player.satchel.is_worn(spare.gear))
	Fixture.finger(self, at, true)
	Fixture.finger(self, at, false)
	assert_true(player.satchel.is_worn(spare.gear), "the next finger can equip")


func test_opening_and_closing_the_console_invalidates_a_held_equip_press() -> void:
	_open()
	var spare := _tiles()[1]
	spare.grab_focus(false)
	var equip := screen.get_node("%Equip") as Button
	await wait_process_frames(2)
	var at := equip.get_global_rect().get_center()
	Fixture.finger(self, at, true)
	Console._toggle_panel()
	Console._toggle_panel()
	Fixture.finger(self, at, false)
	assert_false(player.satchel.is_worn(spare.gear))
	Fixture.finger(self, at, true)
	Fixture.finger(self, at, false)
	assert_true(player.satchel.is_worn(spare.gear), "a new tap still equips")
