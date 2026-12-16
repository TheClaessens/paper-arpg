extends GutTest
## The Skill bar view, opened from the pause menu: the five slots on the tray with their tags, and the
## Skill drawer always open under them for the chosen slot (Q31, Q32). A tap or A on a slot moves the
## drawer to it; a tile puts its Skill in the slot or empties it, and the drawer stays open. Tiles show
## the Skill level (Q33), and the tile of what is in the slot is marked "IN SLOT" (Q34). The page
## button follows the focused tile and opens its Skill's page; it hides on the Empty tile (Q35).

const Fixture := preload("res://tests/fixture.gd")
const MenuScene := preload("res://ui/pause_menu.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")

var menu: PauseMenu
var hud: SkillBarHud
var player: Player
var view: SkillBarView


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
	view = menu.get_node("%SkillBarView")
	# Stand-ins fill the drawer to ten tiles, two full rows, with Skill 3 in Slot 2.
	for n in range(3, 10):
		Fixture.stand_in(player, "Skill %d" % n)
	player.skill_bar.set_skill(1, _skill("Skill 3"))


func after_each() -> void:
	get_tree().paused = false


## Opens the view from the pause menu, as its Skill bar tile does.
func _open() -> void:
	menu.open()
	(menu.get_node("%SkillBarTile") as Button).pressed.emit()


func _cell(slot: int) -> Button:
	return view.get_node("%%Content/Tray/Cell%d" % slot)


func _tile(title: String) -> SkillTile:
	return view.get_node("%Tiles").get_node_or_null(title) as SkillTile


func _tiles() -> Array[SkillTile]:
	var tiles: Array[SkillTile] = []
	tiles.assign(view.get_node("%Tiles").get_children())
	return tiles


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func _text(unique: String) -> String:
	return (view.get_node("%" + unique) as Label).text


func _page() -> Button:
	return view.get_node("%Page")


func _skill(title: String) -> Skill:
	return Fixture.skill_titled(player, title)


# Q31: always open for one slot; opens on the main slot; picking keeps it open; Back in one step.

func test_it_opens_on_the_main_slot_with_focus_on_its_skills_tile() -> void:
	_open()
	assert_true(view.is_visible_in_tree())
	assert_eq(view.chosen_slot, 0)
	assert_eq(_text("DrawerTitle"), "Main slot")
	assert_eq(_focused(), _tile("Attack"), "the main slot holds the Attack")
	assert_true((_cell(0).get_node("Well") as Control).visible, "the chosen slot sits in a Well")
	assert_false((_cell(1).get_node("Well") as Control).visible)


func test_choosing_a_slot_moves_the_drawer_to_it() -> void:
	_open()
	_cell(1).pressed.emit()
	assert_eq(_text("DrawerTitle"), "Slot 2", "the lowest small slot")
	assert_eq(_focused(), _tile("Skill 3"), "the tile of what is in it")
	assert_true((_cell(1).get_node("Well") as Control).visible)
	assert_false((_cell(0).get_node("Well") as Control).visible, "one chosen slot")
	_cell(4).pressed.emit()
	assert_eq(_text("DrawerTitle"), "Slot 5")


func test_an_empty_slot_focuses_the_empty_tile() -> void:
	player.skill_bar.set_skill(3, null)
	_open()
	_cell(3).pressed.emit()
	assert_eq(_focused(), _tile("Empty"))


func test_picking_a_tile_fills_the_slot_and_the_drawer_stays_open() -> void:
	_open()
	_cell(1).pressed.emit()
	_tile("Fireball").pressed.emit()
	assert_eq(player.skill_bar.skill_in(1), _skill("Fireball"))
	assert_eq(view.chosen_slot, 1, "still the same slot")
	assert_true(_tile("Fireball").is_visible_in_tree(), "the drawer stays open")
	assert_eq((_cell(1).get_node("Title") as Label).text, "Fireball", "the tray shows it")


func test_the_empty_tile_empties_the_slot() -> void:
	_open()
	_tile("Empty").pressed.emit()
	assert_null(player.skill_bar.skill_in(0))
	assert_eq((_cell(0).get_node("Title") as Label).text, "Empty")


func test_back_returns_to_the_pause_menu_in_one_step() -> void:
	_open()
	_cell(2).pressed.emit()
	(view.get_node("%Back") as Button).pressed.emit()
	assert_false(view.is_visible_in_tree())
	assert_true((menu.get_node("%Resume") as Button).is_visible_in_tree(), "the pause menu")
	_open()
	assert_eq(view.chosen_slot, 0, "and it opens on the main slot again")


func test_b_and_esc_step_back_too() -> void:
	_open()
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	get_viewport().push_input(escape, true)
	assert_true((menu.get_node("%Resume") as Button).is_visible_in_tree())


# Q32: the tags.

func test_the_slots_are_tagged_main_then_slot_2_to_slot_5() -> void:
	var tags: Array[String] = []
	for slot in SkillBar.SLOTS:
		tags.append((_cell(slot).get_node("Tag/Margin/Name") as Label).text)
	assert_eq(tags, ["MAIN", "SLOT 2", "SLOT 3", "SLOT 4", "SLOT 5"] as Array[String])
	assert_true((_cell(0).get_node("Slot") as SkillSlotButton).diamond, "the main slot is a diamond")


# Q33 and Q34: what a tile reads, and which one is "IN SLOT".

func test_the_empty_tile_comes_first_then_each_skill_with_its_skill_level() -> void:
	_skill("Fireball").skill_level = 2
	_open()
	var read: Array[String] = []
	for tile in _tiles():
		read.append("%s/%s" % [(tile.get_node("Title") as Label).text, (tile.get_node("Level") as Label).text])
	assert_eq(read, ["Empty/", "Attack/Skill level 1", "Fireball/Skill level 2", "Skill 3/Skill level 1", "Skill 4/Skill level 1", "Skill 5/Skill level 1", "Skill 6/Skill level 1", "Skill 7/Skill level 1", "Skill 8/Skill level 1", "Skill 9/Skill level 1"] as Array[String])


func test_only_the_tile_of_what_is_in_the_slot_is_marked_in_slot() -> void:
	_open()
	var marked: Array[String] = []
	for tile in _tiles():
		if tile.in_slot:
			marked.append(tile.name)
			assert_true((tile.get_node("InSlot") as Control).visible, "with the badge")
			assert_eq((tile.get_node("Sticker") as Sticker).face, &"cut_edge", "ivory")
		else:
			assert_false((tile.get_node("InSlot") as Control).visible)
	assert_eq(marked, ["Attack"] as Array[String])
	_tile("Fireball").pressed.emit()
	assert_true(_tile("Fireball").in_slot, "the mark moves with a pick")
	assert_false(_tile("Attack").in_slot)


# Q35: the page button.

func test_the_page_button_follows_the_focused_tile_and_hides_on_the_empty_tile() -> void:
	_open()
	assert_true(_page().is_visible_in_tree())
	assert_eq(_text("PageTitle"), "Attack page")
	_tile("Fireball").grab_focus()
	assert_eq(_text("PageTitle"), "Fireball page")
	assert_eq(_text("PageLevel"), "Skill level 1", "as its tile reads (Q33)")
	_skill("Fireball").skill_level = 3
	_cell(1).pressed.emit()
	_tile("Fireball").grab_focus()
	assert_eq(_text("PageLevel"), "Skill level 3", "its Skill level as it is now")
	_tile("Empty").grab_focus()
	assert_false(_page().is_visible_in_tree(), "hidden on the Empty tile")


func test_the_page_button_opens_its_skills_page_and_back_returns_to_the_view() -> void:
	_open()
	_cell(2).pressed.emit() # empty
	_tile("Skill 3").grab_focus()
	_page().pressed.emit()
	var page := menu.get_node("%SkillPage") as SkillPage
	assert_true(page.is_visible_in_tree())
	assert_eq((page.get_node("%SkillName") as Label).text, "Skill 3", "the focused tile's Skill")
	menu.back()
	assert_true(view.is_visible_in_tree(), "back in the view")
	assert_eq(view.chosen_slot, 2, "on the same slot")
	assert_eq(_focused(), _tile("Skill 3"), "on the tile whose page was open")


func _press_y() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_Y
		event.pressed = pressed
		get_viewport().push_input(event, true)


func test_y_opens_the_focused_tiles_page_and_does_nothing_on_the_empty_tile() -> void:
	_open()
	_tile("Empty").grab_focus()
	_press_y()
	assert_true(view.is_visible_in_tree(), "nothing on the Empty tile")
	_tile("Fireball").grab_focus()
	_press_y()
	assert_eq((menu.get_node("%SkillPage/%SkillName") as Label).text, "Fireball")


func test_on_a_controller_it_shows_pick_back_and_the_page_hint() -> void:
	var hints := view.get_node("%Hints") as ControllerHints
	_open()
	assert_false(hints.visible, "not by touch")
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_true(hints.visible)
	var words: Array[String] = []
	for hint in hints.get_children():
		words.append((hint.get_child(1) as Label).text if (hint as Control).visible else "")
	assert_eq(words, ["Pick", "Back", "Attack page"] as Array[String])
	_tile("Empty").grab_focus()
	assert_false((hints.get_child(2) as Control).visible, "no Y hint on the Empty tile")


func _pad(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		get_viewport().push_input(event, true)


func test_the_d_pad_moves_along_a_row_and_between_the_tray_and_the_drawer() -> void:
	_open()
	await wait_process_frames(1) # the grid lays its new tiles out
	assert_eq(_focused(), _tile("Attack"))
	_pad(&"ui_right")
	assert_eq(_focused(), _tile("Fireball"), "right along the tiles")
	_pad(&"ui_up")
	assert_true(_focused() is Button and _focused().get_parent().name == &"Tray", "up into the tray")
	_pad(&"ui_right")
	var cell := _focused()
	_pad(&"ui_accept")
	assert_eq(view.chosen_slot, cell.name.trim_prefix("Cell").to_int(), "A on a slot moves the drawer to it")
	assert_eq(_focused().get_parent(), view.get_node("%Tiles"), "and focus down into it")


# Focus shows only after a controller or key press: a tap moves it hidden.

func _click(control: Control) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.pressed = pressed
		get_viewport().push_input(event, true)


func test_a_tap_on_a_slot_moves_the_drawer_with_its_focus_hidden() -> void:
	_open()
	_click(_cell(1))
	assert_eq(view.chosen_slot, 1)
	assert_true(_tile("Skill 3").has_focus(), "the slot's tile has focus")
	assert_false(_tile("Skill 3").has_focus(true), "but doesn't show it")


func test_a_tap_on_a_tile_picks_it_and_takes_focus_hidden() -> void:
	_open()
	await wait_process_frames(1) # the grid lays its tiles out: until then they overlap, and the last one takes the tap
	_click(_tile("Skill 3"))
	assert_eq(player.skill_bar.skill_in(0), _skill("Skill 3"))
	assert_true(_tile("Skill 3").has_focus())
	assert_false(_tile("Skill 3").has_focus(true))
	assert_eq(_text("PageTitle"), "Skill 3 page", "the page button follows the tile just tapped (Q35)")


# Its place: a Menu screen over the HUD, Back in the safe-area margin's corner.

func test_it_hides_the_game_and_the_huds_skill_bar() -> void:
	_open()
	assert_true((view.get_node("Ground") as Control).is_visible_in_tree())
	assert_lt(hud.z_index, view.z_index, "the HUD's Skill bar is under it")


func test_back_sits_in_the_safe_area_margins_corner_and_is_a_touch_target() -> void:
	_open()
	var theme := ThemeDB.get_project_theme()
	var inside := SafeArea.of(view.get_viewport()).grow(-theme.get_constant(&"safe_margin", &"Sticker"))
	var back := view.get_node("%Back") as Button
	assert_eq(back.get_global_rect().position, inside.position)
	assert_true(back.size >= Vector2.ONE * theme.get_constant(&"touch_target", &"Sticker"))
	assert_true(_tile("Empty").size >= Vector2.ONE * theme.get_constant(&"touch_target", &"Sticker"), "a tile too")


func test_a_tiles_texts_stand_clear_of_its_disc_and_stay_inside_the_tile() -> void:
	_open()
	for tile in _tiles():
		var disc := tile.get_node("Disc") as Control
		var title := tile.get_node("Title") as Control
		var level := tile.get_node("Level") as Control
		var name := tile.name
		assert_gte(title.get_global_rect().position.x - disc.get_global_rect().end.x, 4.0, "%s: its title right of its disc" % name)
		assert_gte(level.get_global_rect().position.x - disc.get_global_rect().end.x, 4.0, "%s: its level right of its disc" % name)
		assert_lte(level.get_global_rect().end.y, tile.get_global_rect().end.y, "%s: its level stays in the tile" % name)


func test_ten_tiles_lie_in_two_rows_of_five_clear_of_the_page_button() -> void:
	_open()
	await wait_process_frames(1) # the grid lays its tiles out
	var tiles := _tiles()
	assert_eq(tiles.size(), 10, "Empty and nine Skills")
	var drawer := (view.get_node("%Content/Drawer") as Control).get_global_rect()
	var page := _page().get_global_rect()
	assert_true(_page().is_visible_in_tree())
	for i: int in tiles.size():
		var rect := tiles[i].get_global_rect()
		assert_true(drawer.encloses(rect), "%s lies in the drawer" % tiles[i].name)
		assert_false(rect.intersects(page), "%s lies clear of the page button" % tiles[i].name)
		assert_gte(minf(rect.size.x, rect.size.y), 110.0, "a comfortable touch target")
		assert_almost_eq(rect.position.y, tiles[0 if i < 5 else 5].get_global_rect().position.y, 0.5, "rows of five")
	assert_true(SafeArea.within_margin(view).encloses(drawer), "in the safe area's margin")
	var content := (view.get_node("%Content") as Control).get_global_rect()
	assert_gte(_page().size.y, ThemeDB.get_project_theme().get_constant(&"touch_target", &"Sticker"), "the page button is a touch target")
	# An iPhone 17 Pro in landscape (402 pt tall, 21 pt home indicator) leaves 648 - 34 - 2 x 24 units.
	assert_lte(drawer.end.y - content.position.y, 566.0, "it fits above the iPhone's home indicator")


func test_every_tile_of_ten_picks_its_skill_or_empties_the_slot_by_a_tap() -> void:
	_open()
	await wait_process_frames(1) # the grid lays its tiles out
	for skill in player.skills:
		_click(_tile(skill.title))
		assert_eq(player.skill_bar.skill_in(0), skill, "a tap on %s's tile" % skill.title)
	_click(_tile("Empty"))
	assert_null(player.skill_bar.skill_in(0), "a tap on the Empty tile")


func test_the_d_pad_moves_down_and_up_between_the_rows() -> void:
	_open()
	await wait_process_frames(1) # the grid lays its tiles out
	_pad(&"ui_right") # Attack to Fireball
	_pad(&"ui_down")
	assert_eq(_focused(), _tile("Skill 7"), "down to the tile under it")
	_pad(&"ui_left")
	assert_eq(_focused(), _tile("Skill 6"), "left along the second row")
	_pad(&"ui_up")
	assert_eq(_focused(), _tile("Attack"), "up to the tile over it")
	_pad(&"ui_up")
	assert_eq(_focused().get_parent().name, &"Tray", "and up into the tray")


# More Skills than fit (.scratch/skill-drawer-room/spec.md): two rows in view, scrolling a row at a
# time. Stand-in Skills fill the drawer to 16: Skill 10 to Skill 16, tiles 10 to 16 in rows 2 and 3.

## Gives the player Skill 10 to Skill 16 and opens the view, the drawer scrolling at once.
func _open_with_sixteen_skills() -> void:
	for n in range(10, 17):
		var skill := Skill.new()
		skill.title = "Skill %d" % n
		skill.cooldown = 1.0
		skill.aim_mode = AimMode.new()
		player.add_skill(skill)
	view.scroll_seconds = 0.0
	_open()
	await wait_process_frames(2) # the grid lays its tiles out, and the drawer scrolls to its row


## The tiles a player can see: those of the rows in view, inside the drawer.
func _in_view() -> Array[String]:
	var drawer := (view.get_node("%Content/Drawer") as Control).get_global_rect()
	var seen: Array[String] = []
	for tile in _tiles():
		if tile.modulate.a > 0.0 and drawer.encloses(tile.get_global_rect()):
			seen.append(tile.name)
	return seen


func _rows_in_view(first: int) -> Array[String]:
	var names: Array[String] = []
	for tile: SkillTile in _tiles().slice(first * 5, first * 5 + 10):
		names.append(tile.name)
	return names


func _track() -> ScrollBar:
	return (view.get_node("%Scroll") as ScrollContainer).get_v_scroll_bar()


func test_nine_skills_show_every_tile_and_no_track() -> void:
	_open()
	await wait_process_frames(2)
	assert_eq(_in_view().size(), 10, "all ten in view")
	assert_false(_track().visible, "no track")


func test_sixteen_skills_show_two_rows_and_a_track_that_is_only_a_mark() -> void:
	await _open_with_sixteen_skills()
	assert_eq(_tiles().size(), 17)
	assert_eq(_in_view(), _rows_in_view(0), "the first two rows")
	assert_true(_track().visible, "a track")
	assert_eq(_track().mouse_filter, Control.MOUSE_FILTER_IGNORE, "that can't be dragged or tapped")


func test_a_drag_starts_after_the_finger_moves_8_units() -> void:
	assert_eq((view.get_node("%Scroll") as ScrollContainer).scroll_deadzone, 8)


func test_focus_is_followed_a_whole_row_at_a_time() -> void:
	await _open_with_sixteen_skills()
	_pad(&"ui_down") # Attack to Skill 6, row 1: in view
	assert_eq(_in_view(), _rows_in_view(0))
	_pad(&"ui_down") # to Skill 11, row 2: the drawer scrolls one row
	assert_eq(_focused(), _tile("Skill 11"))
	await wait_process_frames(1)
	assert_eq(_in_view(), _rows_in_view(1), "down: its row becomes the lower row")
	_pad(&"ui_up") # Skill 6, row 1: in view, no scroll
	await wait_process_frames(1)
	assert_eq(_in_view(), _rows_in_view(1))
	_pad(&"ui_up") # Attack, row 0
	await wait_process_frames(1)
	assert_eq(_in_view(), _rows_in_view(0), "up: its row becomes the upper row")
	_pad(&"ui_up")
	assert_eq(_focused().get_parent().name, &"Tray", "only the first row goes up to the slots")


func test_up_on_the_top_row_in_view_moves_to_the_row_above() -> void:
	await _open_with_sixteen_skills()
	player.skill_bar.set_skill(1, player.skills.back() as Skill) # Skill 16 in Slot 2
	_cell(1).pressed.emit()
	await wait_process_frames(1)
	_pad(&"ui_left") # Skill 15
	_pad(&"ui_up") # Skill 10, row 2: the top row in view
	assert_eq(_focused(), _tile("Skill 10"))
	_pad(&"ui_up")
	assert_eq(_focused(), _tile("Skill 5"), "the row above, not the slots")
	await wait_process_frames(1)
	assert_eq(_in_view(), _rows_in_view(1))


func test_choosing_a_slot_opens_the_drawer_at_the_tile_in_it() -> void:
	await _open_with_sixteen_skills()
	player.skill_bar.set_skill(2, _tile("Skill 15").skill)
	_cell(2).pressed.emit()
	await wait_process_frames(1)
	assert_eq(_focused(), _tile("Skill 15"))
	assert_eq(_in_view(), _rows_in_view(2), "its row in view, as low as the last two rows allow")
	_cell(3).pressed.emit() # empty
	await wait_process_frames(1)
	assert_eq(_focused(), _tile("Empty"))
	assert_eq(_in_view(), _rows_in_view(0), "an empty slot opens at the top")


## How far apart the rows lie: a tile's height and the grid's gap.
func _row_pitch() -> float:
	return _tile("Empty").size.y + (view.get_node("%Tiles") as GridContainer).get_theme_constant(&"v_separation")


func _drag_to(row: float) -> void:
	var scroll := view.get_node("%Scroll") as ScrollContainer
	scroll.scroll_started.emit()
	scroll.scroll_vertical = roundi(row * _row_pitch())
	scroll.scroll_ended.emit()


func test_a_drag_settles_on_the_nearest_whole_row() -> void:
	await _open_with_sixteen_skills()
	_drag_to(1.4)
	await wait_process_frames(1)
	assert_eq(_in_view(), _rows_in_view(1))
	_drag_to(1.6)
	await wait_process_frames(1)
	assert_eq(_in_view(), _rows_in_view(2))
	assert_eq(_focused(), _tile("Attack"), "a drag doesn't move focus")


func test_a_drag_doesnt_pick_the_tile_it_started_on() -> void:
	await _open_with_sixteen_skills()
	var scroll := view.get_node("%Scroll") as ScrollContainer
	scroll.scroll_started.emit()
	_tile("Fireball").pressed.emit() # the finger lifts on the tile it dragged
	scroll.scroll_ended.emit()
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"), "the slot keeps its Skill")
	_tile("Fireball").pressed.emit()
	assert_eq(player.skill_bar.skill_in(0), _skill("Fireball"), "a tap after the drag picks")


func test_a_drag_that_starts_on_a_tile_leaves_focus_where_it_was() -> void:
	await _open_with_sixteen_skills()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = _tile("Skill 7").get_global_rect().get_center()
	get_viewport().push_input(press, true) # the finger lands on Skill 7, which Godot focuses
	(view.get_node("%Scroll") as ScrollContainer).scroll_started.emit() # and moves past the dead zone
	assert_eq(_focused(), _tile("Attack"))
	assert_eq(_text("PageTitle"), "Attack page")
	press.pressed = false
	get_viewport().push_input(press, true)


func test_down_from_the_slots_lands_on_the_top_row_in_view_in_the_slots_column() -> void:
	await _open_with_sixteen_skills()
	_pad(&"ui_up") # Attack to Slot 2, over its column
	_drag_to(2.0)
	await wait_process_frames(1)
	_pad(&"ui_down")
	assert_eq(_focused(), _tile("Skill 11"), "row 2, column 2")


func test_down_from_a_tile_with_none_below_goes_to_the_last_tile() -> void:
	await _open_with_sixteen_skills()
	_tile("Skill 13").grab_focus()
	_pad(&"ui_down")
	assert_eq(_focused(), _tile("Skill 16"))


func test_the_first_press_after_a_touch_scrolls_back_to_focus() -> void:
	await _open_with_sixteen_skills()
	_click(_tile("Empty")) # focus hidden on Empty, row 0, column 1
	_drag_to(2.0)
	await wait_process_frames(1)
	assert_false(_in_view().has("Empty"), "focus scrolled out of view")
	_pad(&"ui_left") # shows focus without moving it: there is no tile left of Empty
	await wait_process_frames(1)
	assert_eq(_focused(), _tile("Empty"))
	assert_eq(_in_view(), _rows_in_view(0), "focus is never shown off-screen")


func test_the_scroll_animates() -> void:
	await _open_with_sixteen_skills()
	view.scroll_seconds = 0.16
	var scroll := view.get_node("%Scroll") as ScrollContainer
	_tile("Skill 11").grab_focus()
	assert_lt(scroll.scroll_vertical, roundi(_row_pitch()), "it starts moving")
	await get_tree().create_timer(0.3, true).timeout # GUT's waits stop while the menu pauses the tree
	assert_eq(scroll.scroll_vertical, roundi(_row_pitch()), "and ends a row down")
	assert_eq(_in_view(), _rows_in_view(1))


func test_the_mouse_wheel_scrolls_one_row_per_notch() -> void:
	await _open_with_sixteen_skills()
	for button: MouseButton in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		var wheel := InputEventMouseButton.new()
		wheel.button_index = button
		wheel.pressed = true
		wheel.position = _tile("Skill 7").get_global_rect().get_center()
		get_viewport().push_input(wheel, true)
		await wait_process_frames(1)
	assert_eq(_in_view(), _rows_in_view(1), "down two rows, up one")


func test_coming_back_from_the_skill_page_scrolls_to_its_skill() -> void:
	await _open_with_sixteen_skills()
	_tile("Skill 16").grab_focus()
	_page().pressed.emit()
	_drag_to(0.0) # the drawer scrolled back to the top meanwhile
	menu.back()
	await wait_process_frames(2)
	assert_eq(_focused(), _tile("Skill 16"))
	assert_eq(_in_view(), _rows_in_view(2))


# Points badges (edge cases 7 and 10 of .scratch/skill-tree-nodes/spec.md).

func test_a_slot_and_a_tile_whose_skill_has_points_left_show_them() -> void:
	_skill("Fireball").points = 2
	player.skill_bar.set_skill(1, _skill("Fireball"))
	_open()
	var badge := _cell(1).get_node("Points") as Control
	assert_true(badge.visible)
	assert_eq((badge.get_node("Margin/Text") as Label).text, "2")
	assert_true(_cell(1).get_global_rect().encloses(badge.get_global_rect()), "inside its cell")
	assert_false(badge.get_global_rect().intersects((_cell(1).get_node("Tag") as Control).get_global_rect()), "clear of its tag")
	assert_false((_cell(0).get_node("Points") as Control).visible, "the Attack has none")
	assert_eq((_tile("Fireball").get_node("Points/Margin/Text") as Label).text, "2 POINTS")


func test_a_tap_on_a_tiles_points_badge_opens_its_page_and_leaves_the_slot_as_it_was() -> void:
	_skill("Fireball").points = 2
	_open()
	await wait_process_frames(1) # the grid lays its tiles out
	_click(_tile("Fireball").get_node("Points") as Control)
	var page := menu.get_node("%SkillPage") as SkillPage
	assert_true(page.is_visible_in_tree())
	assert_eq((page.get_node("%SkillName") as Label).text, "Fireball")
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"), "nothing put in the slot")
	menu.back()
	assert_eq(_focused(), _tile("Fireball"), "back on the tile whose badge was tapped")


func test_the_badge_takes_a_thumb_sized_tap_and_the_rest_of_the_tile_still_picks() -> void:
	_skill("Fireball").points = 1
	_open()
	await wait_process_frames(1)
	var tile := _tile("Fireball")
	assert_eq(tile.size, _tile("Attack").size, "the tile keeps its size")
	var target := tile._points_target()
	assert_true(target.size.x >= 64.0 and target.size.y >= 64.0, "a thumb's area")
	_click(tile) # its middle
	assert_eq(player.skill_bar.skill_in(0), _skill("Fireball"))
	assert_false((menu.get_node("%SkillPage") as Control).is_visible_in_tree())


func test_a_press_on_a_tiles_points_badge_still_reaches_the_drawer_so_a_drag_can_scroll_it() -> void:
	_skill("Fireball").points = 1
	await _open_with_sixteen_skills()
	var presses: Array[InputEvent] = []
	# The drawer drags only on a touchscreen, which a headless run lacks: the press reaching it is
	# what lets a drag start.
	(view.get_node("%Scroll") as ScrollContainer).gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed():
			presses.append(event))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = (_tile("Fireball").get_node("Points") as Control).get_global_rect().get_center()
	get_viewport().push_input(press, true)
	assert_eq(presses.size(), 1, "the drawer heard it")
	(view.get_node("%Scroll") as ScrollContainer).scroll_started.emit() # the finger moves on
	press.pressed = false
	get_viewport().push_input(press, true)
	(view.get_node("%Scroll") as ScrollContainer).scroll_ended.emit()
	assert_false((menu.get_node("%SkillPage") as Control).is_visible_in_tree(), "a drag opens no page")
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"), "and picks nothing")
