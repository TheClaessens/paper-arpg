class_name Villager
extends StaticBody3D
## A Villager (see GLOSSARY.md): a Standee the player can talk to, such as the bunny. It has no
## Faction, so it is not a Character: no Health, Hurtbox, Skills, Aggro or Chase, so nothing hits it
## and Auto-aim never picks it. Its body stands on the `world` layer, as a pot's does: Characters
## walk around it, and a ball stops on it with no Hit. It stands still.
## The player's Character finds the Villagers by their group, asks which one it can talk to
## (nearest()) and shows that one's hint, hiding it again when it leaves reach (show_hint()).
## The hint is a small Sticker over its head with the word "Talk" and, while a controller is the
## Device in use, the main slot's controller button in front of the word, drawn as a Controller hint
## draws it. Like a Drop's title, the hint is a CanvasLayer drawn on the window, so it stays sharp in
## the pixelated view, and each frame it moves to where the Villager's head shows. It hides while
## the game is paused: a Conversation pauses it (and so do the pause menu and the Console).

## Every Villager in the tree is in this group, so the player's Character can find them.
const GROUP := &"villagers"

## How near the player's centre must come to its centre, on the ground, to talk to it, in metres.
@export var talk_reach := 1.6
## How high over its feet the hint's lower edge floats, in metres: just over its head.
@export var hint_height := 1.0
## Its Portrait, on the right of the ribbon during its Conversation.
@export var portrait: Portrait
## What it says. Without a Conversation, or with one of no Lines, it can't be talked to.
@export var conversation: Conversation

var _reached := false # the player's Character is within reach: the hint shows while the game runs

@onready var _standee: Standee = $Standee
@onready var _hint: CanvasLayer = $Hint
@onready var _plate: Control = $Hint/Plate
@onready var _button: Control = %Button
@onready var _letter: Label = %Letter


func _init() -> void:
	add_to_group(GROUP)


func _enter_tree() -> void:
	# Before `Hint` enters the tree, as a Drop's look does: set later, Godot 4.7 detaches it from the
	# wrong viewport.
	($Hint as CanvasLayer).custom_viewport = get_tree().root


func _ready() -> void:
	# The main slot's controller button, read from the input map; its disc takes that button's colour.
	_letter.text = ButtonBadge.button_name(Controls.SLOT_ACTIONS[0])
	_button.theme_type_variation = StringName("ControllerHint" + _letter.text)
	show_device(InputDevice.Device.TOUCH)
	_show_or_hide_hint()


## The nearest of `villagers` that can be talked to (see can_talk()) whose centre lies within its
## own talk_reach of `spot` on the ground, or null. Height doesn't count.
static func nearest(villagers: Array[Villager], spot: Vector3) -> Villager:
	var found: Villager = null
	var found_distance := INF
	for villager in villagers:
		var offset := villager.global_position - spot
		var distance := Vector2(offset.x, offset.z).length()
		if villager.can_talk() and distance <= villager.talk_reach and distance < found_distance:
			found = villager
			found_distance = distance
	return found


## Whether it has anything to say: a Conversation with at least one Line.
func can_talk() -> bool:
	return conversation != null and not conversation.lines.is_empty()


## Shows its hint while the player's Character is within reach (`reached`), or hides it. The
## player's Character calls it as it comes within reach and as it leaves.
func show_hint(reached: bool) -> void:
	_reached = reached
	_show_or_hide_hint()


## Shows the main slot's controller button in front of "Talk" while a controller is the Device in
## use, none on touch (the start). Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_button.visible = device == InputDevice.Device.CONTROLLER
	_plate.reset_size() # shrinks to its content again once the button hides
	_follow()


## Turns its Standee toward `spot` on the ground: at a Conversation's start, toward the player.
func face_toward(spot: Vector3) -> void:
	_standee.face(Vector3(spot.x - global_position.x, 0.0, spot.z - global_position.z))


# The hint hides while the game is paused, and shows again once it runs, if still within reach.
func _notification(what: int) -> void:
	if (what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED) and is_node_ready():
		_show_or_hide_hint()


func _process(_delta: float) -> void:
	if _hint.visible:
		_follow()


func _show_or_hide_hint() -> void:
	_hint.visible = _reached and can_process()
	_follow()


## Puts the hint's lower edge, centred, where the point hint_height over its feet shows on the window.
## Where it already is, without a camera.
func _follow() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var head := PixelatedView.on_window(camera, global_position + Vector3.UP * hint_height)
	_plate.position = head - Vector2(_plate.size.x / 2.0, _plate.size.y)
