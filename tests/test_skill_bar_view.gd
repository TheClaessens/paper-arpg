extends GutTest
## Skills, from the Pause menu to the drawer, Skill page and combat positions.
@warning_ignore_start("unsafe_call_argument")

const Fixture := preload("res://tests/fixture.gd")
const MenuScene := preload("res://ui/pause_menu.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")

var menu: PauseMenu
var hud: SkillBarHud
var player: Player
var view: SkillBarView
var drawer: SkillDrawer
var undo: Button
var page: Button
var film: VideoStreamPlayer


func before_each() -> void:
	player = Fixture.player(self)
	hud = HudScene.instantiate()
	hud.player = player
	menu = MenuScene.instantiate()
	menu.player = player
	menu.hud = hud
	var layer: CanvasLayer = add_child_autofree(CanvasLayer.new())
	layer.layer = 129 # above GUT's window, so the controls receive the touch
	layer.add_child(menu)
	layer.add_child(hud)
	view = menu.get_node("%SkillBarView")
	drawer = view.get_node("%Drawer")
	undo = view.get_node("%Undo")
	page = view.get_node("%Page")
	film = view.get_node("%Preview/%Player")
	player.skill_bar.set_skill(1, _skill("Carrot Throw"))


func after_each() -> void:
	get_tree().paused = false
	Input.emulate_touch_from_mouse = false


func _open() -> void:
	menu.open()
	(menu.get_node("%SkillBarTag") as Button).pressed.emit()


func _cell(slot: int) -> Button:
	return view.get_node("Fan/Cell%d" % slot)


func _face(slot: int) -> SkillSlotButton:
	return _cell(slot).get_node("Slot")


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func _skill(title: String) -> Skill:
	return Fixture.skill_titled(player, title)


func _tap(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	Fixture.finger(self, at, true, true)
	Fixture.finger(self, at, false, true)


func _drag(at: Vector2, by: Vector2, mouse := true) -> void:
	Fixture.finger(self, at, true, mouse)
	Fixture.finger_moves(self, at + by, by, mouse)
	Fixture.finger(self, at + by, false, mouse)


func _pad(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		get_viewport().push_input(event, true)


func _button(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		get_viewport().push_input(event, true)


func test_first_visit_opens_on_carrot_throw_and_empty_is_last() -> void:
	_open()
	assert_true(view.is_visible_in_tree())
	assert_eq(view.selected, _skill("Carrot Throw"))
	assert_eq(_focused(), drawer.row())
	assert_eq(drawer.skills.slice(0, -1), player.skills)
	assert_null(drawer.skills.back())
	assert_eq((view.get_node("Count") as Label).text, str(player.skills.size()))
	assert_true(drawer.row().selected)
	assert_true((drawer.row().get_node("InSlot") as Control).visible)
	assert_true(_face(1).highlighted)
	assert_false(undo.visible)
	assert_true(page.visible)
	assert_eq((view.get_node("%Name") as Label).text, view.selected.title)
	assert_string_contains((view.get_node("%Numbers") as Label).text, "1.5 s")
	assert_eq((view.get_node("%Description") as Label).text, view.selected.description)
	assert_eq(film.stream, view.selected.preview)
	assert_true(get_tree().paused)
	assert_lt(hud.z_index, view.z_index)


func test_a_single_skill_then_no_skills_leave_empty_reachable() -> void:
	for slot in range(1, SkillBar.SLOTS):
		player.skill_bar.set_skill(slot, null)
	for skill: Skill in player.skills.slice(1):
		skill.free()
	_open()
	assert_eq(view.selected, player.skill_bar.skill_in(0))
	assert_eq(drawer.skills.size(), 2)
	assert_false(page.visible)
	assert_true((view.get_node("Sheet/Cue") as Control).visible)
	assert_null(player.skill_bar.skill_in(1))
	menu.back()
	player.skill_bar.set_skill(0, null)
	player.skills[0].free()
	_open()
	assert_null(view.selected)
	assert_eq(drawer.skills.size(), 1)
	assert_eq(drawer.row(), _focused())
	assert_eq((view.get_node("Count") as Label).text, "0")
	assert_null(film.stream)


func test_even_an_attached_tree_needs_nodes_and_a_missing_film_keeps_the_picture() -> void:
	var skill := _skill("Burrow")
	skill.tree = SkillTree.new()
	skill.preview = null
	_open()
	view.select_skill(skill)
	assert_false(page.visible)
	assert_null(film.stream)
	assert_eq((view.get_node("%Frame/Picture") as TextureRect).texture, skill.icon)
	_button(JOY_BUTTON_Y)
	assert_true(view.visible)
	_cell(4).pressed.emit()
	assert_eq(player.skill_bar.skill_in(4), skill)


func test_a_tap_browses_then_a_destination_changes_only_that_slot() -> void:
	_open()
	await wait_process_frames(2)
	var fireball := _skill("Fireball")
	_tap(drawer.visible_row(fireball))
	assert_eq(view.selected, fireball)
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))
	assert_eq(player.skill_bar.skill_in(1), _skill("Carrot Throw"))
	assert_false(undo.visible)
	assert_true(drawer.row().has_focus())
	assert_false(drawer.row().has_focus(true))
	assert_eq(film.stream, fireball.preview)
	_tap(_cell(0))
	assert_eq(player.skill_bar.skill_in(0), fireball)
	assert_eq(player.skill_bar.skill_in(1), _skill("Carrot Throw"))
	assert_true((drawer.row().get_node("InSlot") as Control).visible)
	assert_true(_face(0).highlighted)
	assert_true(undo.visible)
	assert_true(_skill("Attack") in drawer.skills)


func test_assigning_the_same_skill_twice_and_clearing_have_one_undo_per_real_change() -> void:
	_open()
	var skill := view.selected
	skill.start_cooldown(1.25)
	assert_false(&"on_cooldown" in _face(1).state(), "the destination shows what is assigned")
	_cell(1).pressed.emit()
	assert_false(undo.visible)
	_cell(0).pressed.emit()
	_cell(0).pressed.emit()
	assert_true(_face(0).highlighted and _face(1).highlighted)
	view.select_skill(null)
	assert_null(film.stream)
	assert_false(page.visible)
	assert_eq(player.skill_bar.skill_in(0), skill)
	_cell(0).pressed.emit()
	_cell(0).pressed.emit()
	assert_null(player.skill_bar.skill_in(0))
	assert_eq(player.skill_bar.skill_in(1), skill)
	view.select_skill(_skill("Fireball"))
	undo.pressed.emit()
	assert_eq(player.skill_bar.skill_in(0), skill)
	assert_true(undo.visible)
	undo.pressed.emit()
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))
	assert_eq(skill.cooldown_left, 1.25)
	assert_false(undo.visible)
	assert_eq(view.selected, _skill("Fireball"))


func test_external_changes_invalidate_undo_and_refresh_the_bar() -> void:
	_open()
	_cell(0).pressed.emit()
	player.skill_bar.set_skill(0, _skill("Burrow"))
	assert_false(undo.visible)
	assert_false(_face(0).highlighted)
	undo.pressed.emit()
	assert_eq(player.skill_bar.skill_in(0), _skill("Burrow"))


func test_back_returns_to_pause_and_next_visit_remembers_selection_only() -> void:
	_open()
	view.select_skill(_skill("Carrot Rain"))
	_cell(0).pressed.emit()
	(view.get_node("%Back") as Button).pressed.emit()
	assert_false(view.visible)
	assert_true((menu.get_node("%Resume") as Control).is_visible_in_tree())
	assert_null(film.stream)
	_open()
	assert_eq(view.selected, _skill("Carrot Rain"))
	assert_true(drawer.get_global_rect().encloses(drawer.row().get_global_rect()))
	assert_false(undo.visible)
	_pad(&"ui_cancel")
	assert_false(view.visible)


func test_y_visits_a_tree_and_keeps_the_same_row_scroll_and_undo() -> void:
	_many_skills()
	_open()
	var skill := _skill("Fireball")
	view.select_skill(skill)
	_cell(0).pressed.emit()
	_drag(drawer.global_position + Vector2(90, 300), Vector2(0, -94))
	var before := drawer.offset
	assert_gt(before, 0.0)
	_button(JOY_BUTTON_Y)
	assert_false(view.visible)
	assert_null(film.stream)
	assert_true((menu.get_node("%SkillPage") as Control).is_visible_in_tree())
	skill.invest(skill.tree_nodes()[0])
	menu.back()
	assert_true(view.visible)
	assert_eq(view.selected, skill)
	assert_eq(drawer.offset, before)
	assert_eq(_focused(), drawer.row())
	assert_eq((drawer.row().get_node("Words/Points") as Label).text, "1 invested")
	assert_eq(film.stream, skill.preview)
	assert_true(undo.visible)
	undo.pressed.emit()
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))
	assert_eq(skill.points_held(), 1)


func test_controller_browses_then_chooses_or_cancels_a_destination() -> void:
	_open()
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_true((view.get_node("%Hints") as Control).visible)
	_pad(&"ui_accept")
	assert_eq(_focused(), _cell(1), "matching slot")
	_pad(&"ui_right")
	assert_eq(_focused(), _cell(0))
	_pad(&"ui_cancel")
	assert_eq(_focused(), drawer.row())
	assert_false(undo.visible)
	_pad(&"ui_up")
	assert_eq(view.selected, _skill("Fireball"))
	assert_eq(film.stream, view.selected.preview)
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))
	_pad(&"ui_accept")
	assert_eq(_focused(), _cell(0), "main slot when unslotted")
	_pad(&"ui_accept")
	assert_eq(player.skill_bar.skill_in(0), view.selected)
	assert_eq(_focused(), drawer.row())
	_pad(&"ui_accept")
	_pad(&"ui_down")
	assert_eq(_focused(), undo)
	_pad(&"ui_accept")
	assert_false(undo.visible)
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))
	assert_eq(_focused(), drawer.row())


func test_pause_the_film_then_assign_without_losing_the_paused_frame() -> void:
	_open()
	_button(JOY_BUTTON_X)
	assert_true(film.paused)
	_cell(0).pressed.emit()
	assert_true(film.paused)
	view.select_skill(_skill("Fireball"))
	assert_false(film.paused)
	_button(JOY_BUTTON_X)
	assert_true(film.paused)
	_button(JOY_BUTTON_X)
	assert_false(film.paused)


func _many_skills() -> void:
	for n in range(8, 71):
		Fixture.stand_in(player, "Skill %d" % n)


func test_seventy_skills_render_a_buffer_and_the_marker_reaches_the_final_skill_and_empty() -> void:
	_many_skills()
	_open()
	assert_eq(drawer.skills.size(), 71)
	assert_lte(drawer.get_child_count(), ceili(drawer.size.y / SkillDrawer.PITCH) + 4)
	var original := view.selected
	var stream := film.stream
	_drag(drawer.global_position + Vector2(drawer.size.x - 12, 8), Vector2.DOWN * (drawer.size.y - 20))
	assert_eq(view.selected, original)
	assert_eq(film.stream, stream)
	assert_lte(drawer.get_child_count(), ceili(drawer.size.y / SkillDrawer.PITCH) + 4)
	assert_not_null(drawer.visible_row(null))
	_tap(drawer.visible_row(_skill("Skill 70")))
	assert_eq(view.selected, _skill("Skill 70"))
	_tap(drawer.visible_row(null))
	assert_null(view.selected)
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))
	_tap(_cell(0))
	assert_null(player.skill_bar.skill_in(0))


func test_swiping_the_right_edge_of_a_row_moves_the_list_with_the_finger() -> void:
	_many_skills()
	_open()
	var row := drawer.visible_row(_skill("Fireball")).get_global_rect()
	assert_gte(drawer.get_global_rect().end.x - row.end.x, 72.0)
	var start := Vector2(row.end.x - 12, row.get_center().y)
	var before := drawer.offset
	var by := Vector2.UP * 48.0
	_drag(start, by, false)
	assert_almost_eq(drawer.offset, before + 48.0, 1.0)
	_drag(start + by, -by)
	assert_almost_eq(drawer.offset, before, 1.0)
	assert_eq(view.selected, _skill("Carrot Throw"))
	assert_eq(film.stream, view.selected.preview)


func test_swiping_a_row_by_finger_or_mouse_neither_selects_nor_assigns() -> void:
	Input.emulate_touch_from_mouse = true
	_many_skills()
	_open()
	for mouse: bool in [false, true]:
		var before := drawer.offset
		_drag(drawer.global_position + Vector2(86, 200), Vector2.UP * 68, mouse)
		assert_almost_eq(drawer.offset, before + 68.0, 1.0)
		assert_eq(view.selected, _skill("Carrot Throw"))
		assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))
		assert_false(undo.visible)


func test_mouse_wheel_scrolls_without_changing_focus_or_preview() -> void:
	_many_skills()
	_open()
	var start := _focused()
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = drawer.get_global_rect().get_center()
	for i in 3:
		get_viewport().push_input(wheel, true)
	assert_gt(drawer.offset, 0.0)
	assert_eq(_focused(), start)
	assert_eq(film.stream, view.selected.preview)
	_pad(&"ui_up")
	assert_eq(view.selected, _skill("Fireball"))
	assert_true(drawer.get_global_rect().encloses(drawer.row().get_global_rect()))


func test_an_interrupted_drawer_press_cannot_change_selection() -> void:
	_open()
	await wait_process_frames(2)
	var fireball := _skill("Fireball")
	var at := drawer.visible_row(fireball).get_global_rect().get_center()
	Fixture.finger(self, at, true, true)
	drawer.notification(NOTIFICATION_APPLICATION_PAUSED)
	Fixture.finger(self, at, false, true)
	assert_eq(view.selected, _skill("Carrot Throw"))
	Fixture.finger(self, at, true, true)
	Console._toggle_panel()
	Console._toggle_panel()
	Fixture.finger(self, at, false, true)
	assert_eq(view.selected, _skill("Carrot Throw"))
	_tap(drawer.visible_row(fireball))
	assert_eq(view.selected, fireball)


func test_a_lost_press_or_drag_on_a_destination_cannot_assign() -> void:
	_open()
	var at := _cell(0).get_global_rect().get_center()
	_drag(at, Vector2(25, 0))
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))
	assert_eq(_focused(), drawer.row())
	_pad(&"ui_accept")
	assert_eq(_focused(), _cell(1), "A enters the fan after a cancelled tap")
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))
	_pad(&"ui_cancel")
	Fixture.finger(self, at, true, true)
	view.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	Fixture.finger(self, at, false, true)
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))
	assert_false(undo.visible)
	_tap(_cell(0))
	assert_true(undo.visible)


func test_fan_and_undo_stay_in_reach_as_the_sheet_scrolls() -> void:
	_skill("Carrot Throw").description = "Long description. ".repeat(120)
	_open()
	_cell(0).pressed.emit()
	await wait_process_frames(3)
	var inside := SafeArea.within_margin(view)
	var centers := SkillFan.centers(inside)
	assert_true(inside.encloses(undo.get_global_rect()))
	assert_true(inside.encloses(page.get_global_rect()))
	assert_true(inside.encloses(drawer.get_global_rect()))
	for slot in SkillBar.SLOTS:
		assert_eq(_face(slot).centre(), centers[slot])
		assert_true(inside.encloses(_cell(slot).get_global_rect()))
		assert_false(_cell(slot).get_global_rect().intersects(undo.get_global_rect()))
		assert_gte(_cell(slot).size.x, 72.0)
	assert_gte(page.size.y, 72.0)
	assert_gte(undo.size.y, 72.0)
	var rect := page.get_global_rect()
	var details := view.get_node("%Details") as ScrollContainer
	_button(JOY_BUTTON_RIGHT_SHOULDER)
	assert_gt(details.scroll_vertical, 0)
	assert_eq(page.get_global_rect(), rect)
	_button(JOY_BUTTON_LEFT_SHOULDER)
	assert_eq(details.scroll_vertical, 0)
	assert_eq(view.selected, _skill("Carrot Throw"))
	assert_eq(_focused(), drawer.row())
	assert_true(undo.visible)


func test_tips_lead_from_a_skill_without_nodes_to_a_tree_and_an_unslotted_skill_to_a_slot() -> void:
	_open()
	view.select_skill(_skill("Attack"))
	var targets := view.ways_to_page()
	assert_eq(targets.size(), 1)
	assert_true(targets[0] is SkillTile)
	(targets[0] as Button).pressed.emit()
	assert_eq(view.ways_to_page(), [page] as Array[Control])
	assert_eq(view.selected, _skill("Fireball"))
	assert_eq(view.ways_to_slot(), [] as Array[Control], "no arrow over an occupied slot")
	player.skill_bar.set_skill(3, null)
	assert_eq(view.ways_to_slot(), [_cell(3)] as Array[Control])
	assert_eq(player.skill_bar.skill_in(0), _skill("Attack"))


func test_a_tree_visit_cannot_revive_undo_after_a_console_change() -> void:
	_open()
	_cell(0).pressed.emit()
	page.pressed.emit()
	assert_false(view.visible)
	player.skill_bar.set_skill(0, _skill("Fireball"))
	menu.back()
	assert_true(view.visible)
	assert_false(undo.visible)
	assert_eq(player.skill_bar.skill_in(0), _skill("Fireball"))


func test_real_tap_pauses_the_film_and_the_back_key_exits_the_drawer() -> void:
	_open()
	await wait_process_frames(2)
	_tap(view.get_node("%Preview") as Control)
	assert_true(film.paused)
	_tap(view.get_node("%Preview") as Control)
	assert_false(film.paused)
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	get_viewport().push_input(escape, true)
	assert_false(view.visible)
	assert_true(get_tree().paused)
	assert_null(film.stream)


func test_tab_reaches_undo_without_moving_through_invisible_rows() -> void:
	_many_skills()
	_open()
	_cell(0).pressed.emit()
	view.select_skill(_skill("Skill 70"))
	_pad(&"ui_focus_next")
	assert_eq(_focused(), _cell(0))
	_pad(&"ui_focus_next")
	assert_eq(_focused(), undo)
	_pad(&"ui_focus_next")
	assert_eq(_focused(), drawer.row())
	assert_eq(view.selected, _skill("Skill 70"))
	assert_eq(player.skill_bar.skill_in(0), _skill("Carrot Throw"))


func test_returning_from_the_console_refreshes_points_without_restarting_the_film() -> void:
	_open()
	_button(JOY_BUTTON_X)
	Console._toggle_panel()
	assert_true(view.selected.invest(view.selected.tree_nodes()[0]))
	Console._toggle_panel()
	assert_eq((drawer.row().get_node("Words/Points") as Label).text, "1 invested")
	assert_eq(_focused(), drawer.row())
	assert_true(film.paused)
