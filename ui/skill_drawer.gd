class_name SkillDrawer
extends Control
## A clipped column of rows. The drawer owns the entire pointer gesture, so moving
## across recycled rows never presses one. Only navigation or a tap changes selection.

signal chosen(skill: Skill)
signal destination_requested

const Tile := preload("res://ui/skill_tile.tscn")
const PITCH := 106.0
const DEADZONE := 8.0
const MARKER_WIDTH := 72.0

var skills: Array[Skill] = [] # owned Skills, then Empty
var selected := 0
var offset := 0.0
var _bar: SkillBar
var _rows: Dictionary[int, SkillTile] = {}
var _spare: Array[SkillTile] = []
var _start := Vector2.ZERO
var _start_offset := 0.0
var _down := false
var _marker := false
var _dragging := false


func _ready() -> void:
	resized.connect(_resize)


func populate(owned: Array[Skill], bar: SkillBar, initial: Skill) -> void:
	_bar = bar
	skills = owned.duplicate()
	skills.append(null)
	selected = skills.find(initial)
	_scroll(0.0)
	reveal()
	refresh()


func refresh() -> void:
	for index in _rows:
		_paint(index)
	queue_redraw()


func _paint(index: int) -> void:
	var skill := skills[index]
	var slotted := false
	for slot in SkillBar.SLOTS:
		if skill and _bar.skill_in(slot) == skill:
			slotted = true
			break
	_rows[index].show_skill(skill, index == selected, slotted)


## Selection is pinned even outside the clip, so a swipe never removes focus.
func row() -> SkillTile:
	return _rows[selected]


func _press(tile: SkillTile) -> void:
	if tile == row():
		destination_requested.emit()
	else:
		choose(skills.find(tile.skill), false)


func move_selection(by: int) -> void:
	choose(clampi(selected + by, 0, skills.size() - 1), false)


func choose(index: int, hidden: bool) -> void:
	selected = index
	reveal()
	row().grab_focus(hidden)
	chosen.emit(skills[index])


func reveal() -> void:
	var top := selected * PITCH
	_scroll(clampf(offset, top + PITCH - size.y, top))


func visible_row(skill: Skill) -> SkillTile:
	var tile := _rows.get(skills.find(skill)) as SkillTile
	return tile if tile and Rect2(Vector2.ZERO, size).encloses(tile.get_rect()) else null


func _resize() -> void:
	if not skills.is_empty():
		reveal()


func _limit() -> float:
	return maxf(0.0, skills.size() * PITCH - size.y)


# One buffer row either side. Reuse the tiles leaving view, including on a jump
# straight to the end of a large roster with the marker.
func _scroll(to: float) -> void:
	offset = clampf(to, 0.0, _limit())
	var first := maxi(0, floori(offset / PITCH) - 1)
	var end := mini(skills.size(), ceili((offset + size.y) / PITCH) + 1)
	var wanted := range(first, end)
	if selected not in wanted:
		wanted.append(selected)
	var gutter := MARKER_WIDTH if _limit() > 0 else 0.0
	for index: int in _rows.keys():
		if index not in wanted:
			_rows[index].hide()
			_spare.append(_rows[index])
			_rows.erase(index)
	for index: int in wanted:
		if not _rows.has(index):
			var tile: SkillTile
			if _spare.is_empty():
				tile = Tile.instantiate()
				add_child(tile)
				tile.pressed.connect(_press.bind(tile))
			else:
				tile = _spare.pop_back()
				tile.show()
			_rows[index] = tile
			_paint(index)
		var present := _rows[index]
		present.position = Vector2(6, index * PITCH + 4.0 - offset)
		present.size = Vector2(size.x - gutter - 8.0, PITCH - 8.0)
	queue_redraw()


func _length() -> float:
	return maxf(72.0, size.y * size.y / (size.y + _limit()))


func _draw() -> void:
	if _limit() <= 0.0:
		return
	var x := size.x - MARKER_WIDTH / 2.0
	var y := (size.y - _length()) * offset / _limit()
	draw_line(Vector2(x, 0), Vector2(x, size.y), get_theme_color(&"post_ink", &"Sticker"), 5.0)
	var gold := get_theme_color(&"post_gold", &"Sticker")
	draw_line(Vector2(x, y), Vector2(x, y + _length()), gold, 4.0)
	var at := Vector2(x, y + _length() * 0.5)
	draw_colored_polygon([at + Vector2.UP * 8, at + Vector2.RIGHT * 6,
			at + Vector2.DOWN * 8, at + Vector2.LEFT * 6], gold)


func cancel() -> void:
	_down = false


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_VISIBILITY_CHANGED]:
		cancel()


# Touch also arrives as a mouse press. Handling just that stream avoids a second
# finger completing the first one's tap, and supports a mouse drag on desktop.
func _gui_input(event: InputEvent) -> void:
	if Console.is_open():
		cancel()
		return
	var mouse := event as InputEventMouseButton
	if mouse and mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		cancel()
		_scroll(offset + (PITCH if mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN else -PITCH))
		accept_event()
	elif mouse and mouse.button_index == MOUSE_BUTTON_LEFT:
		if mouse.pressed:
			_down = not mouse.canceled
			_start = mouse.position
			_start_offset = offset
			# Only the gutter reserved by _scroll() drags the marker.
			_marker = _limit() > 0 and _start.x >= size.x - MARKER_WIDTH
			_dragging = false
		elif _down:
			cancel()
			if mouse.canceled or _dragging or _start.distance_to(mouse.position) > DEADZONE:
				return
			var index := floori((_start.y + offset) / PITCH)
			if _rows.has(index) and _rows[index].get_rect().has_point(_start):
				choose(index, true)
				Sounds.play(MenuSounds.press_sound)
	elif _down and event is InputEventMouseMotion:
		var at := (event as InputEventMouseMotion).position
		if _dragging or at.distance_to(_start) > DEADZONE:
			_dragging = true
			var scale_by := _limit() / maxf(1.0, size.y - _length()) if _marker else -1.0
			_scroll(_start_offset + (at.y - _start.y) * scale_by)
