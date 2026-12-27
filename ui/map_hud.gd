class_name MapHud
extends Control
## The maps of a Dungeon (see GLOSSARY.md): the Minimap at the HUD's top right, the Map overlay and
## the Map button that turns the overlay on and off. The Minimap's entire folded sheet is the button.
## On a controller the "BACK Map" hint sits below that sheet. In any other Level nothing shows. It keeps which
## cells are Explored: every floor and wall cell within Map reach of the player's Character, checked
## each time the Character enters a new cell; and which are the current room's, which both maps draw
## lighter.
## The Map overlay is drawn over play, under the HUD's buttons, and the game keeps running (Q12).
## While it shows, the Minimap doesn't and the folded Map button is latched.

const MAP_ICON := preload("res://ui/icon_map.svg")
const NO_POINTER := -1
const MOUSE_POINTER := -2
const TAP_SLOP := 16.0

## How far from the Character cells become Explored, and the Minimap draws, in metres.
@export var reach := 12.0
## The player's Character, and the camera the maps turn with. Handed by the game scene.
@export var player: Player
@export var camera: Camera3D

## The Explored floor and wall cells of the Dungeon.
var explored: Dictionary[Vector2i, bool] = {}
## The cells of the room the Character is in, or of the corridor: both maps draw them lighter (Q17).
var current: Dictionary[Vector2i, bool] = {}

var _layout: DungeonLayout
var _device := InputDevice.Device.TOUCH
var _cell := Vector2i.MAX # the cell the Character was last in; MAX before the first check
var _pointer := NO_POINTER
var _pointer_origin := Vector2.ZERO
var _swiped := false

@onready var _minimap: MapView = $Minimap
@onready var _overlay: MapView = $Overlay
@onready var _button: Button = $MapButton
@onready var _hint: Control = $MapHint


func _ready() -> void:
	for view: MapView in [_minimap, _overlay]:
		view.player = player
		view.camera = camera
		view.reach = reach
		view.explored = explored # the same dictionaries, so the maps see them change
		view.current = current
	_button.draw.connect(_draw_fold)
	_button.pressed.connect(_toggle_map)
	get_viewport().size_changed.connect(_place)
	_hint.resized.connect(_place) # its size is known only once it is laid out
	_place()
	show_level(null)


## Shows the controller hint below the sheet when appropriate. Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_device = device
	_show_button()
	_place()


## Hands the maps the game's new Level: a Dungeon, or null (any other Level) to show nothing.
## The Explored cells start empty, and the Map overlay is off.
func show_level(level: Node3D) -> void:
	cancel_touch()
	var dungeon := level as Dungeon
	_layout = dungeon.layout if dungeon else null
	_minimap.dungeon = dungeon
	_overlay.dungeon = dungeon
	_show_map(false)
	explored.clear()
	current.clear()
	_cell = Vector2i.MAX
	visible = _layout != null
	set_process(_layout != null)
	_show_button()
	if _layout:
		_process(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_map") and _layout:
		get_viewport().set_input_as_handled()
		_toggle_map()


func _input(event: InputEvent) -> void:
	# Godot sends an emulated mouse press before the first finger's touch.
	# Handle both native pointers here so a swipe or Level change cancels either of them.
	var mouse := event as InputEventMouseButton
	if mouse and mouse.button_index == MOUSE_BUTTON_LEFT:
		if mouse.device != InputEvent.DEVICE_ID_EMULATION:
			_press_pointer(MOUSE_POINTER, mouse.position, mouse.pressed, mouse.canceled)
		elif _over_button(mouse.position):
			get_viewport().set_input_as_handled()
		return
	var touch := event as InputEventScreenTouch
	if touch:
		_press_pointer(touch.index, touch.position, touch.pressed, touch.canceled)
		return
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _pointer:
		_move_pointer(drag.position)
	var motion := event as InputEventMouseMotion
	if motion and motion.device != InputEvent.DEVICE_ID_EMULATION and _pointer == MOUSE_POINTER:
		_move_pointer(motion.position)


func _press_pointer(id: int, at: Vector2, down: bool, cancelled: bool) -> void:
	if down and _over_button(at):
		get_viewport().set_input_as_handled()
		if _pointer == NO_POINTER and not cancelled:
			_pointer = id
			_pointer_origin = at
			_swiped = false
			_button.queue_redraw()
	elif not down and _pointer == id:
		get_viewport().set_input_as_handled()
		var tapped := not cancelled and not _swiped and _pointer_origin.distance_to(at) <= TAP_SLOP and _over_button(at)
		cancel_touch()
		if tapped:
			_button.pressed.emit()


func _move_pointer(at: Vector2) -> void:
	if not _swiped and _pointer_origin.distance_to(at) > TAP_SLOP:
		_swiped = true
		_button.queue_redraw()
	get_viewport().set_input_as_handled()


func _over_button(at: Vector2) -> bool:
	return _button.is_visible_in_tree() and _button.get_global_rect().has_point(at) and not Console.covers(at)


## Invalidates a press begun before play was interrupted.
func cancel_touch() -> void:
	_pointer = NO_POINTER
	if is_instance_valid(_button):
		_button.queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		cancel_touch()


# The Map overlay on or off, from Tab, the controller's Back button or the Map button.
func _toggle_map() -> void:
	if _layout and not get_tree().paused:
		_show_map(not _overlay.visible)


func _show_map(on: bool) -> void:
	_overlay.visible = on
	_minimap.visible = not on
	_button.set_pressed_no_signal(on)
	_button.queue_redraw()


func _show_button() -> void:
	_hint.visible = _device == InputDevice.Device.CONTROLLER


func _process(_delta: float) -> void:
	var cell := Vector2i(floori(player.global_position.x), floori(player.global_position.z))
	if cell == _cell:
		return
	_cell = cell
	current.clear()
	var areas := _layout.areas_at(cell) # the room or corridor the Character is in comes first
	if not areas.is_empty():
		for x in range(areas[0].position.x, areas[0].end.x):
			for z in range(areas[0].position.y, areas[0].end.y):
				current[Vector2i(x, z)] = true
	var at := Vector2(player.global_position.x, player.global_position.z)
	var span := ceili(reach)
	for x in range(cell.x - span, cell.x + span + 1):
		for z in range(cell.y - span, cell.y + span + 1):
			var near := Vector2i(x, z)
			if _layout.is_mapped(near) and Vector2(x + 0.5, z + 0.5).distance_to(at) <= reach:
				explored[near] = true


# The folded sheet stays in place on both devices, open and closed.
func _place() -> void:
	var inside := SafeArea.within_margin(self)
	_button.position = Vector2(inside.end.x - _button.size.x, inside.position.y)
	_minimap.position = _button.position
	_minimap.size = _button.size
	_hint.position = _button.get_rect().end - Vector2(_hint.size.x, 0.0) + Vector2(0.0, 5.0)


func _draw_fold() -> void:
	var pressed := _pointer != NO_POINTER and not _swiped
	var face := Rect2(Vector2(2.0, 1.0), _button.size - Vector2(4.0, 7.0))
	var ink := _button.get_theme_color(&"post_ink", &"Sticker")
	var cream := _button.get_theme_color(&"post_cream", &"Sticker")
	PostPaper.ticket(_button, Rect2(face.position + Vector2(0.0, 4.0), face.size), ink, ink)
	var fill := _button.get_theme_color(&"post_blue", &"Sticker") if _overlay.visible else cream
	if pressed:
		fill = fill.darkened(0.12)
	PostPaper.ticket(_button, face, fill, ink)
	var crease := Color(ink, 0.24)
	for fold: int in [1, 2]:
		var x := face.position.x + face.size.x * fold / 3.0
		_button.draw_line(Vector2(x, face.position.y + 3.0), Vector2(x, face.end.y - 2.0), crease, 2.0, true)
		_button.draw_line(Vector2(x + 2.0, face.position.y + 3.0), Vector2(x + 2.0, face.end.y - 2.0),
				Color(cream, 0.6), 1.0, true)
	if _overlay.visible:
		var icon := Vector2.ONE * 62.0
		_button.draw_texture_rect(MAP_ICON, Rect2(face.get_center() - icon / 2.0, icon), false, cream)

