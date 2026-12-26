class_name LearnButton
extends Control
## The Learn button (see GLOSSARY.md), under the player's Health at the top left while a Skill waits to be
## learned (see Learning), with how many when that is more than one. It opens the Learn screen: a tap, the
## `learn` key, or its controller button, which stands beside it while a controller is the device in use.

## It was pressed.
signal pressed

## Where it sits, from the top left of the safe area's margin: under the Status HUD and the Gold.
const AT := Vector2(0.0, 118.0)

## The player's Character. Handed by the game scene.
@export var player: Player

## While true it doesn't count what came to wait since: a chip of the Level up is on its way here. Set by the
## Level up.
var held := false

var _count := 0

@onready var _group: Control = $Group
@onready var _button: Button = %Button
@onready var _number: Control = %Number
@onready var _badge: Control = %Badge


func _ready() -> void:
	_button.pressed.connect(pressed.emit)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_group.hide()


func _process(_delta: float) -> void:
	var waiting := player.learning.waiting()
	if held:
		waiting = mini(waiting, _count)
	if waiting == _count:
		return
	var more := waiting > _count
	_count = waiting
	_group.visible = _count > 0
	_number.visible = _count > 1
	(%Number/Margin/Text as Label).text = str(_count)
	if more:
		jump()


## Its middle, on the HUD: where a Skill that came to wait goes.
func at() -> Vector2:
	return _button.get_global_rect().get_center()


## It jumps and settles, to be looked at.
func jump() -> void:
	_group.pivot_offset = _button.size / 2.0
	_group.scale = Vector2.ONE * 1.5
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_group, ^"scale", Vector2.ONE, 0.4)


## What a Tip's arrow points at: the button, while it shows and can be tapped.
func targets() -> Array[Control]:
	if _group.is_visible_in_tree() and not _badge.visible and not get_tree().paused:
		return [_button]
	return []


## Shows its controller button while a controller is the device in use. Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_badge.visible = device == InputDevice.Device.CONTROLLER


# A second finger counts too, while the thumb holds the Touch stick: Godot makes a mouse click, which is what
# a Button hears, of the first one only. _input, so it claims its finger as the Pick-up button does.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch and touch.pressed and touch.index > 0 and _group.is_visible_in_tree() and not get_tree().paused \
			and _button.get_global_rect().has_point(touch.position):
		get_viewport().set_input_as_handled()
		pressed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"learn") and _group.is_visible_in_tree():
		get_viewport().set_input_as_handled()
		pressed.emit()


func _layout() -> void:
	_group.position = SafeArea.within_margin(self).position + AT
