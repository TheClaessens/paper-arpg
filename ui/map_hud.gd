class_name MapHud
extends Control
## The maps of a Dungeon (see GLOSSARY.md): the Minimap at the HUD's top right, the Map overlay and
## the Map button that turns the overlay on and off. The Map button shows while touch is the device
## in use, with the Minimap to its left; on a controller a "BACK Map" hint takes the button's place
## under the Minimap, which moves into the corner. In any other Level nothing shows. It keeps which
## cells are Explored: every floor and wall cell within Map reach of the player's Character, checked
## each time the Character enters a new cell; and which are the current room's, which both maps draw
## lighter.
## The Map overlay is drawn over play, under the HUD's buttons, and the game keeps running (Q12).
## While it shows, the Minimap doesn't and the Map button is latched: its face turns Well.

## How far the Minimap's faded end tucks under the Map button on touch.
const UNDER_BUTTON := 12.0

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

@onready var _stamp: Sticker = $Stamp
@onready var _minimap: MapView = $Minimap
@onready var _overlay: MapView = $Overlay
@onready var _button: Button = $MapButton
@onready var _button_sticker: Sticker = $MapButton/Sticker
@onready var _hint: Control = $MapHint
@onready var _touch: TouchScreenButton = %Touch


func _ready() -> void:
	for view: MapView in [_minimap, _overlay]:
		view.player = player
		view.camera = camera
		view.reach = reach
		view.explored = explored # the same dictionaries, so the maps see them change
		view.current = current
	_touch.pressed.connect(_toggle_map)
	get_viewport().size_changed.connect(_place)
	_hint.resized.connect(_place) # its size is known only once it is laid out
	_place()
	show_level(null)


## Shows the Map button while touch is the device in use, or the "BACK Map" hint on a controller,
## and moves the Minimap to fit. Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_device = device
	_show_button()
	_place()


## Hands the maps the game's new Level: a Dungeon, or null (any other Level) to show nothing.
## The Explored cells start empty, and the Map overlay is off.
func show_level(level: Node3D) -> void:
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


## Shows the Map overlay: the pause menu's Map tile, which resumes the game, asks for it.
func show_map() -> void:
	_show_map(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_map") and _layout:
		get_viewport().set_input_as_handled()
		_toggle_map()


# The Map overlay on or off, from Tab, the controller's Back button or the Map button.
func _toggle_map() -> void:
	_show_map(not _overlay.visible)


func _show_map(on: bool) -> void:
	_overlay.visible = on
	_minimap.visible = not on
	_stamp.visible = not on
	_button_sticker.face = &"well" if on else &"indigo"


func _show_button() -> void:
	_button.visible = _device == InputDevice.Device.TOUCH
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


# The Map button is a touch-target square in the top-right corner on the safe-area margins, as
# Pause is at the top left. The Minimap's box has its top on the margin; on touch it runs
# UNDER_BUTTON under the button, on a controller its right side is on the margin, with the hint's
# lower right on the box's.
func _place() -> void:
	var inside := SafeArea.within_margin(self)
	_button.position = Vector2(inside.end.x - _button.size.x, inside.position.y)
	var right := _button.position.x + UNDER_BUTTON if _device == InputDevice.Device.TOUCH else inside.end.x
	_minimap.position = Vector2(right - _minimap.size.x, inside.position.y)
	_stamp.position = _minimap.position + (_minimap.size - _stamp.size) / 2.0
	_hint.position = _minimap.get_rect().end - _hint.size

