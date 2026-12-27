extends GutTest
## The Skill page opens on the Skill selected in the drawer. The player pans the map
## independently of the inspection and sees the consequences before taking points back.
@warning_ignore_start("unsafe_call_argument")

const Fixture := preload("res://tests/fixture.gd")
const MenuScene := preload("res://ui/pause_menu.tscn")
const RowScene := preload("res://ui/support_row.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")

var menu: PauseMenu
var hud: SkillBarHud
var player: Player
var page: SkillPage
var fireball: Skill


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
	page = menu.get_node("%SkillPage")
	fireball = Fixture.skill_titled(player, "Fireball")


func after_each() -> void:
	get_tree().paused = false


## Selects the Skill in this slot, then opens its tree from the drawer.
func _open_page(slot: int) -> void:
	_choose_slot(slot)
	(menu.get_node("%SkillBarView/%Page") as Button).pressed.emit()


## Opens the Skill bar view with its drawer on `slot`.
func _choose_slot(slot: int) -> void:
	menu.open()
	(menu.get_node("%SkillBarTag") as Button).pressed.emit()
	(menu.get_node("%SkillBarView") as SkillBarView).select_skill(player.skill_bar.skill_in(slot))


func _shown_skill() -> String:
	return (page.get_node("%SkillName") as Label).text if page.is_visible_in_tree() else ""


func _press_pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		get_viewport().push_input(event, true)


## The words of the Controller hints, by button.
func _hint_words() -> Array[String]:
	var words: Array[String] = []
	for hint in page.get_node("%Hints").get_children():
		words.append((hint.get_child(1) as Label).text)
	return words


func test_on_a_controller_it_shows_what_a_and_b_do_here() -> void:
	var hints := page.get_node("%Hints") as ControllerHints
	_open_fireball()
	assert_false(hints.visible, "not by touch")
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_true(hints.visible)
	assert_eq(hints.hints.keys(), ["A", "B", "X"])
	assert_eq(_hint_words(), ["Inspect", "Back", ""] as Array[String])
	_button("Longer reach").pressed.emit()
	assert_eq(_hint_words(), ["Choose", "Close", ""] as Array[String])
	menu.back()
	assert_eq(_hint_words(), ["Inspect", "Back", ""] as Array[String])
	_button("").pressed.emit()
	assert_false((page.get_node("%Hints").get_child(0) as Control).visible, "the Skill's panel has no button for A")


## Opens Fireball's page from the drawer of Slot 2, which holds it.
func _open_fireball() -> void:
	_open_page(1)


func _node(title: String) -> TreeNode:
	return Fixture.node_titled(fireball, title)


## The page's button for `title`'s Node, or for the Skill itself with "".
func _button(title: String) -> SkillNodeButton:
	for child in page.get_node("%Tree").get_children():
		var button := child as SkillNodeButton
		if button and (button.node.title == title if button.node else title == ""):
			return button
	return null


func _text(unique: String) -> String:
	return (page.get_node(unique) as Label).text


func _panel_open() -> bool:
	return (page.get_node("%Panel") as Control).visible


func _readout() -> String:
	return _text("%Said") if (page.get_node("%Readout") as Control).visible else ""


func _invest_button() -> Button:
	return page.get_node("%Invest")


func _take_back_button() -> Button:
	return page.get_node("%TakeBack")


func _invest(title: String, times := 1) -> void:
	for time in times:
		assert_true(fireball.invest(_node(title)), "invests in %s" % title)


func test_the_tree_has_the_skill_and_each_node_with_sockets_square() -> void:
	_open_fireball()
	assert_not_null(_button(""), "the Skill at the root")
	for node in fireball.tree_nodes():
		var button := _button(node.title)
		assert_not_null(button, node.title)
		assert_eq(button.theme_type_variation, &"PageButton" if node.is_socket else &"PageButtonRound", node.title)
	assert_eq(_button("Longer reach").position + _button("Longer reach").size / 2.0, _node("Longer reach").position, "where the developer set it")


func test_nodes_that_hold_points_are_in_the_skill_colour() -> void:
	_invest("Longer reach")
	_open_fireball()
	assert_eq((_button("Longer reach").get_node("Sticker") as Sticker).face_type, &"SkillColour")
	assert_eq((_button("Quick ember").get_node("Sticker") as Sticker).face, &"tile", "open, holding none")
	assert_eq((_button("Lance of fire").get_node("Sticker") as Sticker).face, &"well", "not open")


func test_the_header_shows_level_experience_and_points() -> void:
	player.character_level.earn(18) # 5 and 10, with 3 of 15 past them
	_open_fireball()
	assert_eq(_text("%SkillName"), "Fireball")
	var heading: Label = page.get_node("%SkillName")
	assert_eq(heading.accessibility_description, "Level 3, 3 / 15 XP, 2 points")


func test_pressing_a_node_opens_its_panel_and_changes_nothing() -> void:
	player.build.points = 1
	_open_fireball()
	_button("Longer reach").pressed.emit()
	assert_true(_panel_open())
	assert_eq(_text("%Title"), "Longer reach")
	assert_eq(_text("%Rank/Margin/Text"), "RANK 0 / 5")
	assert_string_contains(_text("%Does"), "+1 Range")
	var numbers := page.get_node("%Numbers").get_children().map(func(said: Label) -> String: return said.text)
	assert_eq(numbers.size(), 1)
	assert_string_starts_with(numbers[0] as String, "Range ")
	assert_string_contains(numbers[0] as String, "→")
	assert_eq(fireball.rank(_node("Longer reach")), 0, "changes nothing in the Build")
	assert_eq(player.build.points, 1)


func test_an_inspected_node_moves_only_as_far_as_needed_to_clear_the_paper() -> void:
	_open_fireball()
	var near := _button("Longer reach")
	var x := near.global_position.x
	near.pressed.emit()
	assert_eq(near.global_position.x, x)
	var far := _button("Meteor")
	far.pressed.emit()
	var edge := (page.get_node("%Panel") as Control).global_position.x
	assert_almost_eq(far.get_global_rect().get_center().x, edge - SkillPage.IN_VIEW, 1.0)


func test_invest_and_take_back_each_show_while_they_apply() -> void:
	player.build.points = 1
	_open_fireball()
	_button("Piercing flame").pressed.emit()
	assert_true(_invest_button().visible)
	assert_false(_take_back_button().visible, "nothing to take back at Rank 0")
	_invest_button().grab_focus()
	_invest_button().pressed.emit()
	assert_true(_take_back_button().has_focus(), "focus moves off Invest as it hides")
	assert_eq(fireball.rank(_node("Piercing flame")), 1)
	assert_eq(_text("%Rank/Margin/Text"), "RANK 1 / 1")
	assert_false(_invest_button().visible, "nothing to invest at the highest Rank")
	assert_true(_take_back_button().visible)
	_take_back_button().pressed.emit()
	assert_eq(fireball.rank(_node("Piercing flame")), 0)
	assert_eq(player.build.points, 1)


func test_without_points_its_button_is_faded_and_says_why() -> void:
	_open_fireball()
	_button("Piercing flame").pressed.emit()
	assert_eq(_invest_button().modulate, SkillPage.DIM)
	_invest_button().pressed.emit()
	assert_eq(_readout(), "Out of skill points. Get 1 when you level up")


func test_a_node_not_open_names_its_connection() -> void:
	player.build.points = 3
	_open_fireball()
	_button("Lance of fire").pressed.emit()
	assert_true((page.get_node("%Needs") as Control).visible, "on its own plate")
	assert_eq(_text("%NeedsSaid"), "Needs 2 points in Quick ember")
	assert_eq(_invest_button().modulate, SkillPage.DIM, "faded")
	assert_eq(_invest_button().text, "Locked")
	_invest_button().pressed.emit()
	assert_eq(_readout(), "Needs 2 points in Quick ember", "pressing it says the same")


func test_the_skill_itself_shows_its_numbers_and_has_no_button() -> void:
	_invest("Longer reach")
	_open_fireball()
	_button("").pressed.emit()
	assert_eq(_text("%Title"), "Fireball")
	assert_eq(_text("%Rank/Margin/Text"), "1 / %d POINTS" % fireball.most_points())
	var wells: Dictionary[String, String] = {}
	for well in page.get_node("%Stats").get_children():
		wells[(well.get_node("Margin/Words/Name") as Label).text] = (well.get_node("Margin/Words/Number") as Label).text
	assert_eq(wells.get("Damage"), str(int(fireball.damage)))
	assert_eq(wells.get("Cooldown"), "%d s" % fireball.cooldown, "with its unit")
	assert_false("Chain" in wells, "a number that is 0 is left out")
	assert_false(_invest_button().is_visible_in_tree())
	assert_false(_take_back_button().is_visible_in_tree())


func test_a_socket_picks_its_support_inside_its_panel() -> void:
	var pierce: Modifier = load("res://skills/modifiers/pierce.tres")
	var melee := Modifier.new()
	melee.title = "Melee only"
	melee.filter = [&"Melee"]
	player.build.add_support(pierce)
	player.build.add_support(melee)
	_invest("Longer reach", 2)
	_open_fireball()
	var sockets := fireball.tree_nodes().filter(func(node: TreeNode) -> bool: return node.is_socket)
	var socket: TreeNode = sockets[0]
	var socket_button: SkillNodeButton = _button("Support socket")
	assert_eq(socket_button.node, socket)
	socket_button.pressed.emit()
	assert_false((page.get_node("%Picker") as Control).visible, "no picker before its point")
	player.build.points += 1
	_invest_button().pressed.emit()
	assert_false(_invest_button().visible, "a Socket with its point in keeps one button")
	assert_true(_take_back_button().visible)
	assert_true((page.get_node("%Picker") as Control).visible)
	var rows := page.get_node("%Rows").get_children()
	assert_eq(rows.size(), 3, "Empty, then each Support")
	assert_null((rows[0] as SupportRow).support)
	assert_eq((rows[0] as SupportRow).modulate, SupportRow.DIM, "Empty is faded while the Socket is empty")
	assert_eq((rows[2] as SupportRow).modulate, SupportRow.DIM, "one that does not fit is faded")
	(rows[1] as SupportRow).pressed.emit()
	assert_eq(fireball.socketed.get(socket), pierce)
	assert_eq((socket_button.get_node("Holds") as Label).text, pierce.title, "named under the Socket")
	(page.get_node("%Rows").get_child(1) as SupportRow).pressed.emit()
	assert_false(socket in fireball.socketed, "choosing the one in it takes it out")
	(page.get_node("%Rows").get_child(1) as SupportRow).pressed.emit()
	(page.get_node("%Rows").get_child(0) as SupportRow).pressed.emit()
	assert_false(socket in fireball.socketed, "the Empty row takes it out")
	assert_eq(fireball.rank(socket), 1, "and the Socket keeps its point")


func test_the_row_of_a_support_on_another_skill_only_says_where_it_is() -> void:
	var pierce: Modifier = load("res://skills/modifiers/pierce.tres")
	var thrown := Fixture.skill_titled(player, "Carrot Throw")
	for copy in 2:
		player.build.add_support(pierce)
	var socket := Fixture.socket(fireball)
	player.build.socket_support(thrown, Fixture.socket(thrown), pierce)
	player.build.socket_support(fireball, socket, pierce)
	_open_fireball()
	var button: SkillNodeButton = page._buttons[socket]
	button.pressed.emit()
	var row := page.get_node("%Rows").get_child(-1) as SupportRow
	row.pressed.emit()
	assert_eq(fireball.socketed.get(socket), pierce, "its own copy stays")
	assert_eq(_text("%Said"), "%s is on Carrot Throw" % pierce.title)
	assert_true((page.get_node("%Rows").get_child(-1) as SupportRow).has_focus())


func test_pressing_another_node_switches_the_panel_and_its_ring() -> void:
	_open_fireball()
	_button("Longer reach").pressed.emit()
	assert_true(_button("Longer reach").inspected)
	_button("Wider flare").pressed.emit()
	assert_eq(_text("%Title"), "Wider flare")
	assert_false(_button("Longer reach").inspected)
	assert_true(_button("Wider flare").inspected)
	(page.get_node("%Close") as Button).pressed.emit()
	assert_false(_panel_open(), "its close button closes it")
	assert_false(_button("Wider flare").inspected)


func test_dragging_keeps_the_panel_and_a_fresh_blank_tap_closes_it() -> void:
	_open_fireball()
	_button("Longer reach").pressed.emit()
	var tree := page.get_node("%Tree") as Control
	var before := tree.position
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(-40.0, 10.0)
	(page.get_node("%Map") as Control).gui_input.emit(drag)
	assert_true(_panel_open())
	assert_eq(tree.position, before + drag.relative)
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	var map: Control = page.get_node("%Map")
	map.gui_input.emit(tap)
	assert_true(_panel_open(), "end of drag")
	tap.pressed = true
	page._input(tap)
	tap.pressed = false
	map.gui_input.emit(tap)
	assert_false(_panel_open(), "fresh release")


func test_panning_after_inspecting_a_far_node_moves_the_tree_without_a_jump() -> void:
	_open_fireball()
	_button("Meteor").pressed.emit()
	var tree := page.get_node("%Tree") as Control
	var before := tree.position
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(40.0, 0.0)
	(page.get_node("%Map") as Control).gui_input.emit(drag)
	assert_eq(tree.position, before + drag.relative, "it moves with the finger")
	drag.relative = Vector2(-80.0, 0.0)
	(page.get_node("%Map") as Control).gui_input.emit(drag)
	assert_eq(tree.position, before - Vector2(40.0, 0.0), "pans in either direction")


func test_the_panels_button_and_the_pickers_rows_are_as_tall_as_a_thumb_needs() -> void:
	_open_fireball()
	_button("Longer reach").pressed.emit()
	assert_gte(_invest_button().size.y, 72.0)
	assert_gte(_take_back_button().get_combined_minimum_size().y, 72.0)
	assert_gte(_take_back_button().get_combined_minimum_size().x, 72.0)
	var row := RowScene.instantiate() as Control
	assert_gte(row.get_combined_minimum_size().y, 72.0)
	row.free()


func test_the_header_back_arrow_leaves_in_one_go_even_with_a_panel_open() -> void:
	_open_fireball()
	_button("Longer reach").pressed.emit()
	(page.get_node("%Back") as Button).pressed.emit()
	assert_eq(_shown_skill(), "", "left the page")
	_open_fireball()
	assert_false(_panel_open(), "and the panel is closed when it opens again")


func test_it_opens_with_the_skill_and_its_highest_first_node_in_view() -> void:
	_open_fireball()
	var map := (page.get_node("%Map") as Control).get_global_rect()
	assert_true(map.encloses(_button("").get_global_rect()), "the Skill")
	assert_true(map.encloses(_button("Longer reach").get_global_rect()), "the highest Node it leads to")


func test_a_tree_that_fits_the_map_opens_whole_with_its_labels() -> void:
	_open_fireball()
	var map: Control = page.get_node("%Map")
	map.offset_bottom = 450.0 - (map.size.y - map.offset_bottom) # as with an iPhone's inset at the bottom
	assert_eq(map.size.y, 450.0)
	page.show_skill(player.get_node("Skills/CarrotThrow") as Skill)
	for title: String in ["Nimble paws", "Fast carrots"]: # its highest and its lowest
		var node := _button(title)
		assert_true(map.get_global_rect().encloses(node.get_global_rect()), title)
		assert_true(map.get_global_rect().encloses((node.get_node("Title") as Label).get_global_rect()), "%s, its label" % title)


func test_on_a_controller_back_closes_the_panel_then_leaves_the_page() -> void:
	_open_fireball()
	_button("Longer reach").pressed.emit()
	_press_pad(JOY_BUTTON_B)
	assert_false(_panel_open())
	assert_eq(_shown_skill(), "Fireball", "still on the page")
	assert_true(_button("Longer reach").has_focus(), "focus back on the Node")
	_press_pad(JOY_BUTTON_B)
	assert_eq(_shown_skill(), "")


func test_a_change_says_what_it_cleared() -> void:
	_invest("Piercing flame")
	_invest("Searing line")
	_open_fireball()
	_button("Piercing flame").pressed.emit()
	assert_string_contains(_text("%Refund"), "Refund 2 points")
	assert_string_contains(_text("%Refund"), "Removes Searing line")
	_take_back_button().pressed.emit()
	assert_eq(_readout(), "Cleared Searing line")


func test_focus_starts_on_the_skill_then_on_the_node_last_inspected() -> void:
	_open_fireball()
	assert_true(_button("").has_focus())
	_button("Echo").pressed.emit()
	menu.back()
	menu.back()
	_open_fireball()
	assert_true(_button("Echo").has_focus())


func test_a_opens_the_panel_on_invest_which_reaches_take_back_and_b_returns_to_the_node() -> void:
	_invest("Longer reach")
	_invest("Quick ember", 2)
	player.build.points = 2 # points left, so Invest still applies
	_open_fireball()
	_button("Quick ember").grab_focus()
	_press_pad(JOY_BUTTON_A)
	assert_true(_panel_open())
	assert_true(_invest_button().has_focus())
	_press_pad(JOY_BUTTON_DPAD_LEFT)
	assert_true(_take_back_button().has_focus(), "Take back can be reached")
	for direction: JoyButton in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP]:
		_press_pad(direction)
		assert_true(_take_back_button().has_focus(), "focus stays in the panel")
	_press_pad(JOY_BUTTON_A)
	assert_eq(fireball.rank(_node("Quick ember")), 1)
	_press_pad(JOY_BUTTON_B)
	assert_false(_panel_open())
	assert_true(_button("Quick ember").has_focus())


func test_a_direction_moves_focus_to_the_nearest_node_that_way_in_view() -> void:
	_open_fireball()
	_press_pad(JOY_BUTTON_DPAD_RIGHT)
	var focused := page.get_viewport().gui_get_focus_owner() as SkillNodeButton
	assert_not_null(focused)
	assert_eq(focused.node, _node("Piercing flame"), "level with the Skill")
	for step in 4:
		_press_pad(JOY_BUTTON_DPAD_RIGHT)
	focused = page.get_viewport().gui_get_focus_owner() as SkillNodeButton
	assert_eq(focused.node, _node("Meteor"))
	var map := (page.get_node("%Map") as Control).get_global_rect()
	assert_true(map.has_point(focused.get_global_rect().get_center()), "scrolled into view")


func test_a_drag_that_starts_on_a_node_moves_the_tree_and_presses_nothing() -> void:
	_open_fireball()
	var tree := page.get_node("%Tree") as Control
	var before := tree.position
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	get_viewport().push_input(down, true) # the finger lands, at the corner, on nothing
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(-60.0, 0.0)
	_button("Searing line").gui_input.emit(drag)
	_button("Searing line").pressed.emit() # the lift
	assert_eq(tree.position, before + drag.relative)
	assert_false(_panel_open(), "the lift ends the drag, not a press")


func test_a_node_at_the_edge_stays_under_the_finger_until_the_lift() -> void:
	_open_fireball()
	await wait_process_frames(2)
	var tree: Control = page.get_node("%Tree")
	var button := _button("Piercing flame")
	tree.position.x = 35.0 - button.node.position.x
	var at := button.get_global_rect().get_center()
	Fixture.finger(self, at, true, true)
	assert_eq(button.get_global_rect().get_center(), at)
	Fixture.finger(self, at, false, true)
	assert_eq(_text("%Title"), button.node.title)
	assert_true(_panel_open())
	assert_gt(button.get_global_rect().get_center().x, at.x)


func test_a_node_out_of_view_shows_no_labels() -> void:
	_open_fireball()
	var map := page.get_node("%Map") as Control
	assert_true(map.get_global_rect().intersects(_button("Piercing flame").get_global_rect()))
	assert_true((_button("Piercing flame").get_node("Title") as Label).visible)
	assert_false(map.get_global_rect().intersects(_button("Meteor").get_global_rect()), "past the right edge")
	assert_false((_button("Meteor").get_node("Title") as Label).visible)


func test_invest_ignores_a_drag_and_an_interrupted_press() -> void:
	player.build.points = 2
	_open_fireball()
	_button("Longer reach").pressed.emit()
	await wait_process_frames(2)
	var at := _invest_button().get_global_rect().get_center()
	Fixture.finger(self, at, true, true)
	Fixture.finger_moves(self, at + Vector2(26, 0), Vector2(26, 0), true)
	Fixture.finger(self, at, false, true)
	assert_eq(player.build.points, 2)
	Fixture.finger(self, at, true, true)
	page.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	Fixture.finger(self, at, false, true)
	assert_eq(player.build.points, 2)
	Fixture.finger(self, at, true, true)
	Console._toggle_panel()
	Console._toggle_panel()
	Fixture.finger(self, at, false, true)
	assert_eq(player.build.points, 2, "the release after the Console closes cannot invest")
	Fixture.finger(self, at, true, true)
	Fixture.finger(self, at, false, true)
	assert_eq(player.build.points, 1)


func test_refund_stays_beside_take_back_on_a_short_screen() -> void:
	_invest("Longer reach")
	_invest("Quick ember", 2)
	_open_fireball()
	menu.show_device(InputDevice.Device.CONTROLLER)
	(page.get_node("%Content") as Control).size = Vector2(1088, 566)
	_button("Quick ember").pressed.emit()
	await wait_process_frames(2)
	assert_true(_take_back_button().has_focus(), "without points Take back is the first available action")
	var refund: Label = page.get_node("%Refund")
	var body: ScrollContainer = page.get_node("%Body")
	assert_string_contains(refund.text, "Refund 1 point")
	assert_lte(body.get_global_rect().end.y, refund.global_position.y)
	assert_lte(refund.get_global_rect().end.y, _take_back_button().global_position.y)
	var before := refund.get_global_rect()
	body.scroll_vertical = 200
	assert_eq(refund.get_global_rect(), before)
	player.build.points = 2
	Console.closed.emit()
	assert_eq(_invest_button().modulate, Color.WHITE)
	assert_true(_invest_button().has_focus())


func test_inspecting_a_travel_node_leaves_the_label_above_it_clear() -> void:
	_open_fireball()
	page.show_skill(Fixture.skill_titled(player, "Carrot Throw"))
	var upper := _button("Nimble paws")
	var lower := _button("Sharper carrots")
	lower.pressed.emit()
	await wait_process_frames(2)
	var title := upper.get_node("Title") as Label
	var ring_top := lower.global_position.y - SkillNodeButton.RING_GAP - SkillNodeButton.RING / 2.0
	assert_lte(title.get_global_rect().end.y, ring_top)
	assert_gte((page.get_node("%Does") as Label).get_theme_font_size(&"font_size"), 20)
	var number := page.get_node("%Numbers").get_child(0) as Label
	assert_gte(number.get_theme_font_size(&"font_size"), 20)


func test_bunch_survives_when_either_path_still_meets_its_rank() -> void:
	var skill := Fixture.skill_titled(player, "Carrot Throw")
	var quick := Fixture.node_titled(skill, "Nimble paws")
	var sharp := Fixture.node_titled(skill, "Sharper carrots")
	var bunch := Fixture.node_titled(skill, "Bunch")
	assert_true(skill.invest(Fixture.node_titled(skill, "Leftover carrot")))
	assert_true(skill.invest(quick))
	assert_true(skill.invest(bunch))
	var lost := skill.refund(quick)
	assert_eq(lost.points, 2)
	assert_eq(lost.cleared, [bunch] as Array[TreeNode])
	assert_eq(skill.rank(bunch), 1)
	assert_true(skill.invest(quick))
	assert_eq(skill.refund(quick).points, 1, "Rank 1 still opens Bunch")
	player.build.take_back(skill, quick)
	assert_true(skill.invest(sharp))
	assert_eq(skill.refund(quick).points, 1, "Sharper carrots keeps the path open")
	var change := player.build.take_back(skill, quick)
	assert_true(change.cleared.is_empty())
	assert_eq(skill.rank(bunch), 1)


func test_refund_marks_follow_bunchs_paths_and_clear_with_the_inspection() -> void:
	var skill := Fixture.skill_titled(player, "Carrot Throw")
	var quick := Fixture.node_titled(skill, "Nimble paws")
	var sharp := Fixture.node_titled(skill, "Sharper carrots")
	var bunch := Fixture.node_titled(skill, "Bunch")
	player.build.points = 5
	for node: TreeNode in [Fixture.node_titled(skill, "Leftover carrot"), quick, bunch]:
		assert_eq(player.build.invest(skill, node).refusal, "")
	_open_fireball()
	menu.show_device(InputDevice.Device.CONTROLLER)
	(page.get_node("%Content") as Control).size = Vector2(1088, 566)
	page.show_skill(skill)
	var quick_button := _button(quick.title)
	var sharp_button := _button(sharp.title)
	var bunch_button := _button(bunch.title)
	var ranks_before := skill.ranks.duplicate()
	quick_button.pressed.emit()
	await wait_process_frames(2)
	assert_eq(skill.ranks, ranks_before, "opening a preview changes no Rank")
	assert_eq(player.build.points, 2, "and spends no points")
	assert_string_contains(_text("%Refund"), "Refund 2 points")
	assert_string_contains(_text("%Refund"), "Removes Bunch")
	assert_true(quick_button.refund_marked)
	assert_true(bunch_button.refund_marked)
	assert_false(sharp_button.refund_marked)
	var map: Control = page.get_node("%Map")
	var panel: Control = page.get_node("%Panel")
	var exposed := map.get_global_rect()
	exposed.end.x = panel.global_position.x
	for button: SkillNodeButton in [quick_button, bunch_button]:
		var rank := button.get_node("Rank") as Control
		assert_true(exposed.encloses(rank.get_global_rect()), "both Rank tabs fit left of the panel")
		assert_false((rank.get_node("Sticker") as Sticker).visible, "the torn tab replaces its gold Sticker")

	_invest_button().pressed.emit()
	assert_eq(skill.rank(quick), 2)
	assert_true(quick_button.refund_marked)
	assert_false(bunch_button.refund_marked, "a remaining Rank answers Bunch's Connection")
	assert_string_contains(_text("%Refund"), "Refund 1 point")
	_take_back_button().pressed.emit()
	assert_eq(skill.rank(quick), 1)
	assert_true(bunch_button.refund_marked, "the refund now clears Bunch again")
	sharp_button.pressed.emit()
	assert_false(quick_button.refund_marked)
	assert_false(bunch_button.refund_marked, "switching to an uninvested Node clears the old marks")
	_invest_button().pressed.emit()
	quick_button.pressed.emit()
	assert_true(quick_button.refund_marked)
	assert_false(sharp_button.refund_marked)
	assert_false(bunch_button.refund_marked, "Sharper carrots answers the other Connection")
	assert_true((bunch_button.get_node("Rank/Sticker") as Sticker).visible)
	assert_string_contains(_text("%Refund"), "Refund 1 point")
	assert_true(page.back())
	assert_false(quick_button.refund_marked, "dismissing the inspection clears its tear")
	quick_button.pressed.emit()
	_take_back_button().pressed.emit()
	assert_false(quick_button.refund_marked, "a Rank with no points cannot show a refund")
	assert_eq(skill.rank(bunch), 1, "the alternate path survives the actual refund too")
