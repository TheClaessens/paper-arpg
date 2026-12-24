class_name ReachHint
extends CanvasLayer
## The hint over a Reachable while the player's Character is within its reach: a small Sticker with a
## word, such as "Talk", and, while a controller is the Device in use, the main slot's controller button
## in front of the word, drawn as a Controller hint draws it. Like a Drop's title it is a CanvasLayer
## drawn on the window (its Reachable sets that), so it stays sharp in the pixelated view, and each frame
## it moves to where the point `height` over its parent's feet shows. It hides while the game is paused.

## What a press of the main slot does here, in a word.
@export var word := "Talk"
## How high over its parent's feet its lower edge floats, in metres: just over what stands there.
@export var height := 1.0

var _reached := false # the player's Character is within reach: it shows while the game runs

@onready var _plate: Control = $Plate
@onready var _button: Control = %Button
@onready var _letter: Label = %Letter


func _ready() -> void:
	(%Word as Label).text = word
	# The main slot's controller button, read from the input map; its disc takes that button's colour.
	_letter.text = ButtonBadge.button_name(Controls.SLOT_ACTIONS[0])
	_button.theme_type_variation = StringName("ControllerHint" + _letter.text)
	show_device(InputDevice.Device.TOUCH)
	_show_or_hide()


## Shows it while the player's Character is within reach (`reached`), or hides it.
func show_reached(reached: bool) -> void:
	_reached = reached
	_show_or_hide()


## Shows the main slot's controller button in front of the word while a controller is the Device in
## use, none on touch (the start).
func show_device(device: InputDevice.Device) -> void:
	_button.visible = device == InputDevice.Device.CONTROLLER
	_plate.reset_size() # shrinks to its content again once the button hides
	_follow()


# It hides while the game is paused, and shows again once it runs, if still within reach.
func _notification(what: int) -> void:
	if (what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED) and is_node_ready():
		_show_or_hide()


func _process(_delta: float) -> void:
	if visible:
		_follow()


func _show_or_hide() -> void:
	visible = _reached and can_process()
	_follow()


## Puts its lower edge, centred, where the point `height` over its parent's feet shows on the window.
## Where it already is, without a camera.
func _follow() -> void:
	var thing := get_parent() as Node3D
	var camera := thing.get_viewport().get_camera_3d()
	if camera == null:
		return
	var head := PixelatedView.on_window(camera, thing.global_position + Vector3.UP * height)
	_plate.position = head - Vector2(_plate.size.x / 2.0, _plate.size.y)
