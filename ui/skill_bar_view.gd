class_name SkillBarView
extends Control
## Skills: browse the drawer, inspect the selected Skill, then press a place
## on the same fan as in combat. Only a destination or Undo changes the bar.

signal back_pressed
signal page_chosen(skill: Skill)

## The Learn screen still uses its smaller row of labelled slots.
const SLOT_Y := 80.0
const MAIN_AREA := 136.0
const MAIN_DIAMOND := 92.0
const SMALL := 88.0

@export var slot_sound: AudioStream
var player: Player
var selected: Skill # null for Empty

class Change:
	var slot: int
	var previous: Skill

	func _init(index: int, skill: Skill) -> void:
		slot = index
		previous = skill

var _history: Array[Change] = []
var _writing := false
var _choosing := false # controller focus is on a destination
var _return_focus: Control
var _tap := MenuTap.new()
var _cells: Array[Button] = []
var _faces: Array[SkillSlotButton] = []

@onready var _drawer: SkillDrawer = %Drawer
@onready var _sheet: Control = $Sheet
@onready var _details: ScrollContainer = %Details
@onready var _preview: Preview = %Preview
@onready var _page: Button = %Page
@onready var _cue: Label = $Sheet/Cue
@onready var _undo: Button = %Undo
@onready var _hints: ControllerHints = %Hints
@onready var _instruction: Label = $Instruction


func _ready() -> void:
	PostPaper.back(%Back as Button)
	PostPaper.action(_page, true)
	PostPaper.action(_undo)
	PostPaper.title($Title as Label, 45, &"post_cream")
	PostPaper.title($DrawerTitle as Label, 30, &"post_cream")
	PostPaper.title($Count as Label, 27, &"post_gold")
	PostPaper.title(%Name as Label, 34)
	PostPaper.title(%Numbers as Label, 22, &"post_green")
	PostPaper.title(%Description as Label, 23)
	PostPaper.title(_cue, 22, &"post_green")
	PostPaper.title($FanTitle as Label, 34, &"post_cream")
	PostPaper.title(_instruction, 24, &"post_cream")
	PostPaper.title($Chosen as Label, 28, &"post_gold")
	for line: Label in [%Description, %Numbers, _cue, _instruction]:
		line.label_settings.font = get_theme_font(&"font", &"Button")
	(%Numbers as Label).draw.connect(_draw_rule)
	for hint in _hints.get_children():
		PostPaper.title(hint.get_child(1) as Label, 22, &"post_cream")
	(%Back as Button).pressed.connect(_leave)
	_page.draw.connect(_draw_page)
	_page.pressed.connect(_open_tree)
	_undo.pressed.connect(_restore)
	_preview.tappable = true
	_preview.pause_changed.connect(_film_hint.unbind(1))
	_preview.visibility_changed.connect(_film_hint)
	Console.closed.connect(_resume_drawer)
	_drawer.chosen.connect(_inspect)
	_drawer.destination_requested.connect(_enter_fan)
	for slot in SkillBar.SLOTS:
		var cell := $Fan.get_child(slot) as Button
		_cells.append(cell)
		_faces.append(cell.get_node("Slot") as SkillSlotButton)
		cell.pressed.connect(_place.bind(slot))
	_undo.focus_entered.connect(_update_hints)
	_undo.focus_exited.connect(_update_hints)
	get_viewport().size_changed.connect(_layout)
	_layout()


static func slot_name(of: int) -> String:
	return "Main slot" if of == 0 else "Slot %d" % (of + 1)


## Opening from Pause starts a fresh visit. The last real Skill survives visits.
func open(hidden: bool) -> void:
	_history.clear()
	_tap = MenuTap.new()
	_choosing = false
	if not player.skill_bar.changed.is_connected(_changed):
		player.skill_bar.changed.connect(_changed)
		player.build.points_changed.connect(queue_redraw)
		player.character_level.changed.connect(queue_redraw)
	var owned := player.skills
	if not is_instance_valid(selected) or selected not in owned:
		selected = player.skill_bar.skill_in(0)
		if selected not in owned:
			selected = owned[0] if not owned.is_empty() else null
		for skill in owned:
			if skill.title == "Carrot Throw":
				selected = skill
				break
	($Count as Label).text = str(owned.size())
	_drawer.populate(owned, player.skill_bar, selected)
	_drawer.row().grab_focus(hidden)
	_inspect(selected)
	_details.scroll_vertical = 0


## A visit to the tree keeps the two scroll offsets, selection and Undo.
func come_back(hidden: bool) -> void:
	_tap = MenuTap.new()
	_inspect(selected)
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus(hidden)
	else:
		_focus_row(hidden)


func _resume_drawer() -> void:
	if not is_visible_in_tree() or not player:
		return
	_tap.cancel()
	_drawer.cancel()
	var owned := player.skills
	if _drawer.skills.slice(0, -1) != owned:
		if not is_instance_valid(selected) or selected not in owned:
			selected = null
		_drawer.populate(owned, player.skill_bar, selected)
		($Count as Label).text = str(owned.size())
	_inspect(selected)
	_focus_row(not _hints.visible)


func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER
	_layout()
	_update_hints()


## The Tips can also point into the drawer when the selection has no tree.
func ways_to_page() -> Array[Control]:
	if _page.visible:
		return [_page]
	for skill in _drawer.skills:
		if skill and not skill.tree_nodes().is_empty():
			var tile := _drawer.visible_row(skill)
			if tile:
				return [tile]
	return []


func ways_to_slot() -> Array[Control]:
	var used: Array[Skill] = []
	for slot in SkillBar.SLOTS:
		used.append(player.skill_bar.skill_in(slot))
	var empty := used.find(null)
	if empty < 0:
		return [] # Never suggest replacing something the player relies on.
	if selected and selected not in used:
		return [_cells[empty]]
	for skill in _drawer.skills:
		if skill and skill not in used:
			var tile := _drawer.visible_row(skill)
			if tile:
				return [tile]
	return []


func select_skill(skill: Skill) -> void:
	var index := _drawer.skills.find(skill)
	if index >= 0:
		_drawer.choose(index, true)


func _inspect(skill: Skill) -> void:
	if selected != skill:
		_details.scroll_vertical = 0
		_choosing = false
	selected = skill
	var title := skill.title if skill else "Empty"
	(%Name as Label).text = title
	($Chosen as Label).text = title if skill else ""
	var numbers := %Numbers as Label
	var words := %Description as Label
	var frame := %Frame as Control
	(frame.get_node("Empty") as Control).visible = not skill
	(frame.get_node("Picture") as TextureRect).texture = skill.icon if skill else null
	_preview.show_film(skill.preview if skill else null, "", skill)
	_page.visible = skill and not skill.tree_nodes().is_empty()
	_cue.visible = skill and not _page.visible
	numbers.visible = skill != null
	if skill:
		numbers.text = "Cooldown  %s s" % _number(skill.cooldown)
		if skill.range > 0.0 and skill.aim_mode.holds != AimMode.Holds.NOTHING:
			numbers.text += "    •    Range  %s" % _number(skill.range)
		words.text = skill.description
		if words.text.is_empty() and skill.damage > 0.0:
			words.text = "Deals %s damage." % _number(skill.damage)
		_cue.text = "Hold to repeat. Drag to steer." if skill.aim_mode.repeats_while_held else "Tap to use. Drag to aim."
	else:
		words.text = "Choose a slot to clear it. Its Skill stays in the drawer."
	_refresh()


static func _number(value: float) -> String:
	return ("%.2f" % value).rstrip("0").trim_suffix(".")


func _refresh() -> void:
	_drawer.refresh()
	for slot in SkillBar.SLOTS:
		var current := player.skill_bar.skill_in(slot)
		_faces[slot].show_skill(current)
		_faces[slot].highlighted = current == selected
		_cells[slot].accessibility_name = "%s, %s" % [slot_name(slot), current.title if current else "Empty"]
	_undo.visible = not _history.is_empty()
	_update_hints()
	queue_redraw()


func _place(slot: int) -> void:
	if not _tap.allows():
		return
	var current := player.skill_bar.skill_in(slot)
	if current != selected:
		_history.append(Change.new(slot, current))
		_write(slot, selected)
	_focus_row(not _cells[slot].has_focus(true))


func _restore() -> void:
	if not _tap.allows() or _history.is_empty():
		return
	var hidden := not _undo.has_focus(true)
	var change: Change = _history.pop_back()
	_write(change.slot, change.previous)
	if not _undo.visible or hidden:
		_focus_row(hidden)


func _write(slot: int, skill: Skill) -> void:
	_writing = true
	player.skill_bar.set_skill(slot, skill)
	_writing = false
	Sounds.play(slot_sound)


# SkillBar.changed is synchronous, including changes made through the Console.
func _changed(_slot: int, _skill: Skill) -> void:
	if not _writing:
		_history.clear()
	if is_visible_in_tree():
		_refresh()


func _open_tree() -> void:
	if _page.visible and _tap.allows():
		_return_focus = get_viewport().gui_get_focus_owner()
		page_chosen.emit(selected)


func _leave() -> void:
	if _tap.allows():
		back_pressed.emit()


## PauseMenu owns the stack. Only choosing a destination adds a step here.
func back() -> bool:
	if not _choosing:
		return false
	_focus_row(false)
	return true


func _focus_row(hidden: bool) -> void:
	_choosing = false
	if not hidden:
		_drawer.reveal()
	_drawer.row().grab_focus(hidden)
	_update_hints()


func _enter_fan() -> void:
	_choosing = true
	var match_slot := 0
	for slot in SkillBar.SLOTS:
		if _faces[slot].highlighted:
			match_slot = slot
			break
	_cells[match_slot].grab_focus()
	_update_hints()


func _update_hints() -> void:
	_hints.set_word("A", "Undo" if _undo.has_focus() else "Assign" if _choosing else "Choose slot")
	_hints.set_word("B", "Cancel" if _choosing else "Back")
	_film_hint()
	_hints.set_word("Y", "Skill tree" if _page.visible else "")
	if not selected:
		_instruction.text = "Choose a slot to clear"
	elif _hints.visible:
		_instruction.text = "Choose where to place"
	else:
		_instruction.text = "Tap a slot to place"


func _film_hint() -> void:
	var word := "Resume" if _preview.is_paused() else "Pause"
	_hints.set_word("X", word if _preview.visible else "")


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_VISIBILITY_CHANGED]:
		_tap.cancel()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	_tap.track(event, SkillDrawer.DEADZONE)
	if Console.is_open():
		_drawer.cancel()
		return
	var mouse := event as InputEventMouseButton
	if mouse and mouse.button_index == MOUSE_BUTTON_LEFT:
		if mouse.pressed:
			_choosing = false
		elif not _tap.allows():
			_drawer.cancel()
			if get_viewport().gui_get_focus_owner() in _cells:
				_focus_row(true)
		return
	if not event.is_pressed() or event is InputEventScreenTouch:
		return
	if not _choosing and event.is_action_pressed(&"ui_accept") and get_viewport().gui_get_focus_owner() in _cells:
		_enter_fan()
		get_viewport().set_input_as_handled()
		return
	var pad := event as InputEventJoypadButton
	var key := event as InputEventKey
	if (pad and pad.button_index == JOY_BUTTON_Y) or (key and key.keycode == KEY_Y):
		if _page.visible:
			_page.pressed.emit()
	elif (pad and pad.button_index == JOY_BUTTON_X) or (key and key.keycode == KEY_X):
		if _preview.visible:
			_preview.toggle_pause()
	elif event.is_action_pressed(&"ui_focus_next") or event.is_action_pressed(&"ui_focus_prev"):
		# Tab travels between regions. The drawer's recycled rows have no fixed tab order.
		var reverse := event.is_action_pressed(&"ui_focus_prev")
		if _undo.has_focus():
			if reverse:
				_enter_fan()
			else:
				_focus_row(false)
		elif _undo.visible and reverse != _choosing:
			_choosing = true
			_undo.grab_focus()
		elif _choosing:
			_focus_row(false)
		else:
			_enter_fan()
	elif event.is_action_pressed(&"ui_page_down", true) or (pad and pad.button_index == JOY_BUTTON_RIGHT_SHOULDER):
		_details.scroll_vertical += 100
	elif event.is_action_pressed(&"ui_page_up", true) or (pad and pad.button_index == JOY_BUTTON_LEFT_SHOULDER):
		_details.scroll_vertical -= 100
	elif event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"ui_up", true):
		var by := 1 if event.is_action_pressed(&"ui_down", true) else -1
		if _choosing:
			_move_in_fan(0, by)
		else:
			_drawer.move_selection(by)
	elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"ui_left", true):
		if _choosing:
			_move_in_fan(1 if event.is_action_pressed(&"ui_right", true) else -1, 0)
		else:
			_focus_row(false)
	else:
		return
	get_viewport().set_input_as_handled()


# Directional neighbours of the curved fan. Down from either bottom slot
# reaches Undo. Up from Undo returns to the main slot.
func _move_in_fan(x: int, y: int) -> void:
	var at := _cells.find(get_viewport().gui_get_focus_owner())
	if at < 0:
		_cells[0].grab_focus()
	elif y > 0 and at in [0, 1] and _undo.visible:
		_undo.grab_focus()
	else:
		var neighbours: Array[int]
		if x > 0:
			neighbours = [4, 0, 0, 4, 4]
		elif x < 0:
			neighbours = [1, 1, 1, 2, 3]
		elif y < 0:
			neighbours = [3, 2, 3, 3, 4]
		else:
			neighbours = [0, 1, 1, 2, 0]
		_cells[neighbours[at]].grab_focus()
	_update_hints()


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	var top := inside.position.y + 80.0
	var left := inside.position.x
	var bottom := inside.end.y - (46.0 if _hints.visible else 0.0)
	var sheet_x := left + clampf(inside.size.x * 0.31, 300.0, 354.0)
	var right := inside.end.x - 368.0
	var sheet_width := right - sheet_x
	(%Back as Control).position = inside.position
	_place_rect($Title as Control, Rect2(left + 90, inside.position.y, 240, 66))
	_place_rect($DrawerTitle as Control, Rect2(left + 4, top, 210, 56))
	_place_rect($Count as Control, Rect2(sheet_x - 112, top, 72, 56))
	_place_rect(_drawer, Rect2(left, top + 56, sheet_x - left - 6, bottom - top - 56))
	_place_rect(_sheet, Rect2(sheet_x, top, sheet_width, bottom - top))
	# Keep the film close to its recorded aspect on wide phones.
	var inset := maxf(0.0, (sheet_width - 506.0) / 2.0)
	_place_rect(_details, Rect2(24 + inset, 6, sheet_width - 44 - inset * 2, _sheet.size.y - 100))
	(%Frame as Control).custom_minimum_size.y = clampf(_details.size.y - 198, 124, 234)
	var action := Rect2(30 + inset, _sheet.size.y - 80, sheet_width - 60 - inset * 2, 72)
	_place_rect(_page, action)
	_place_rect(_cue, action)
	_place_rect(_hints, Rect2(left, inside.end.y - 40, right - left, 40))
	var centers := SkillFan.centers(inside)
	var room := centers[4].y - SkillFan.diameter(4) / 2.0 - top
	var heading := top + maxf(0, (room - 140) / 2)
	_place_rect($FanTitle as Control, Rect2(right, heading, 368, 44))
	_place_rect(_instruction, Rect2(right, heading + 48, 368, 30))
	_place_rect($Chosen as Control, Rect2(right + 8, heading + 78, 352, 58))
	for slot in SkillBar.SLOTS:
		var diameter := SkillFan.diameter(slot)
		var extent := Vector2.ONE * diameter
		_place_rect(_cells[slot], Rect2(centers[slot] - extent / 2, extent))
		_faces[slot].place(extent / 2, diameter)
	_place_rect(_undo, Rect2(SkillFan.undo_center(inside) - SkillFan.UNDO_SIZE / 2, SkillFan.UNDO_SIZE))
	queue_redraw()


static func _place_rect(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _draw_page() -> void:
	if _page.size.x >= 252:
		PostPaper.sprigs(_page, _page.size / 2.0, 86, _page.get_theme_color(&"post_cream", &"Sticker"))


func _draw_rule() -> void:
	var line := %Numbers as Label
	var start := Vector2(0, line.size.y - 2)
	line.draw_line(start, start + Vector2(line.size.x, 0), Color(line.get_theme_color(&"post_brown", &"Sticker"), 0.6), 1.0)


func _draw() -> void:
	var inside := SafeArea.within_margin(self)
	var top := _sheet.position.y
	var paper := _sheet.get_rect()
	paper.end.y = size.y
	draw_rect(Rect2(Vector2.ZERO, size), get_theme_color(&"post_cloth", &"Sticker"))
	PostPaper.garden(self, Rect2(paper.end.x, top, size.x - paper.end.x, size.y - top))
	PostPaper.sheet(self, paper)
	if _hints.visible:
		draw_rect(Rect2(0, _sheet.get_rect().end.y, paper.end.x, 70), get_theme_color(&"post_navy", &"Sticker"))
	PostPaper.header(self, top)
	if player:
		var level := player.character_level
		var y := inside.position.y + 33
		PostPaper.progress(self, Vector2(inside.get_center().x + 80, y), level.current, level.experience / float(level.needed()))
		PostPaper.points(self, Vector2(inside.end.x - 104, y), player.build.points)
	var at := Vector2(_sheet.position.x - 80, top + 28)
	var gold := get_theme_color(&"post_gold", &"Sticker")
	PostPaper.diamond(self, at, 5, gold)
	draw_line(at - Vector2(66, 0), at, gold, 1.5)
	var middle := ($FanTitle as Control).get_rect().get_center()
	for side: int in [-1, 1]:
		var tip := middle + Vector2(side * 89, 0)
		PostPaper.diamond(self, tip, 5, gold)
	PostPaper.sprigs(self, middle, 92, gold)
	var centers := SkillFan.centers(inside)
	var seam := Color(get_theme_color(&"post_cream", &"Sticker"), 0.65)
	for slot in range(1, SkillBar.SLOTS - 1):
		draw_dashed_line(centers[slot], centers[slot + 1], seam, 1.5, 6.0)
