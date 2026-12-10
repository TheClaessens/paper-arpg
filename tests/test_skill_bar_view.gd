extends GutTest
## The Skill bar view, opened from the pause menu: the five slots on the tray with their tags, and the
## Skill drawer always open under them for the chosen slot (Q31, Q32). A tap or A on a slot moves the
## drawer to it; a tile puts its Skill in the slot or empties it, and the drawer stays open. Tiles show
## the Skill level (Q33), and the tile of what is in the slot is marked "IN SLOT" (Q34). The page
## button follows the focused tile and opens its Skill's page; it hides on the Empty tile (Q35).

const MenuScene := preload("res://ui/pause_menu.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")
const PlayerScene := preload("res://characters/player/player.tscn")

var menu: PauseMenu
var hud: SkillBarHud
var player: Player
var view: SkillBarView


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
	view = menu.get_node("%SkillBarView")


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
	return player.get_node("Skills/" + title) as Skill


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
	assert_eq(_focused(), _tile("Teleport"), "the tile of what is in it")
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
	assert_eq(read, ["Empty/", "Attack/Skill level 1", "Fireball/Skill level 2", "Teleport/Skill level 1", "Spark/Skill level 1", "Shards/Skill level 1", "War cry/Skill level 1", "Nova/Skill level 1", "Leap/Skill level 1"] as Array[String])


func test_only_the_tile_of_what_is_in_the_slot_is_marked_in_slot() -> void:
	_open()
	var marked: Array[String] = []
	for tile in _tiles():
		if tile.in_slot:
			marked.append(tile.name)
			assert_true((tile.get_node("InSlot") as Control).visible, "with the badge")
			assert_eq((tile.get_node("Sticker") as Sticker).face, &"cut_edge", "white")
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
	_tile("Teleport").grab_focus()
	_page().pressed.emit()
	var page := menu.get_node("%SkillPage") as SkillPage
	assert_true(page.is_visible_in_tree())
	assert_eq((page.get_node("%SkillName") as Label).text, "Teleport", "the focused tile's Skill")
	menu.back()
	assert_true(view.is_visible_in_tree(), "back in the view")
	assert_eq(view.chosen_slot, 2, "on the same slot")
	assert_eq(_focused(), _tile("Teleport"), "on the tile whose page was open")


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
	assert_true(_tile("Teleport").has_focus(), "the slot's tile has focus")
	assert_false(_tile("Teleport").has_focus(true), "but doesn't show it")


func test_a_tap_on_a_tile_picks_it_and_takes_focus_hidden() -> void:
	_open()
	await wait_process_frames(1) # the grid lays its tiles out: until then they overlap, and the last one takes the tap
	_click(_tile("Teleport"))
	assert_eq(player.skill_bar.skill_in(0), _skill("Teleport"))
	assert_true(_tile("Teleport").has_focus())
	assert_false(_tile("Teleport").has_focus(true))
	assert_eq(_text("PageTitle"), "Teleport page", "the page button follows the tile just tapped (Q35)")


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


# Every Skill in view: the player's nine Skills, made up of stand-ins until they exist.

## Gives the player stand-in Skills until it has nine, named for the Skills the spec adds.
func _nine_skills() -> void:
	var names: Array[String] = ["Nova", "Leap", "Raise"] # the Skills still to build, the last built first
	for stand_in: String in names.slice(names.size() - (9 - player.skills.size())):
		var skill := Skill.new()
		skill.name = stand_in
		skill.title = stand_in
		skill.aim_mode = preload("res://skills/aim_modes/steer.tres") # a Skill in a Skill slot needs one
		player.add_skill(skill)


func test_ten_tiles_lie_in_two_rows_of_five_clear_of_the_page_button() -> void:
	_nine_skills()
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
	_nine_skills()
	_open()
	await wait_process_frames(1) # the grid lays its tiles out
	for skill in player.skills:
		_click(_tile(skill.title))
		assert_eq(player.skill_bar.skill_in(0), skill, "a tap on %s's tile" % skill.title)
	_click(_tile("Empty"))
	assert_null(player.skill_bar.skill_in(0), "a tap on the Empty tile")


func test_the_d_pad_moves_down_and_up_between_the_rows() -> void:
	_nine_skills()
	_open()
	await wait_process_frames(1) # the grid lays its tiles out
	_pad(&"ui_right") # Attack to Fireball
	_pad(&"ui_down")
	assert_eq(_focused(), _tile("Nova"), "down to the tile under it")
	_pad(&"ui_left")
	assert_eq(_focused(), _tile("War cry"), "left along the second row")
	_pad(&"ui_up")
	assert_eq(_focused(), _tile("Attack"), "up to the tile over it")
	_pad(&"ui_up")
	assert_eq(_focused().get_parent().name, &"Tray", "and up into the tray")
