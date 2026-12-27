class_name PickUpButton
extends Control
## The Pick-up button (see GLOSSARY.md) of the Skill bar HUD: it pops up above and to the right of the main
## slot while a Drop is within the player's reach, and a finger landing on it takes that Drop. A second finger
## counts too, while the thumb holds the Touch stick. Drawn as a Sticker, the face of a round Skill slot.

## How far it grows past its size as it pops up, and how long that takes and a press shows, in seconds.
const POPS_FROM := 0.4
const POP := 0.22
const PRESS := 0.12
const PRESSED_SCALE := 0.86

## Handed by the Skill bar HUD.
var player: Player

var _pop: Tween
var _finger := SkillSlotButton.NO_FINGER


func _ready() -> void:
	hide()


## Puts it with its centre at `at`, `diameter` across.
func place(at: Vector2, diameter: float) -> void:
	size = Vector2.ONE * diameter
	position = at - size / 2.0
	pivot_offset = size / 2.0
	($Sticker as Sticker).corner_radius = roundi(diameter / 2.0)


func _process(_delta: float) -> void:
	var shows := player.pick_up.nearest() != null
	if shows and not visible:
		_scale_from(POPS_FROM, POP, Tween.TRANS_BACK)
	visible = shows


# _input, so it claims its finger before the Touch stick or the world sees it (see SkillSlotButton).
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var center := get_global_transform() * (size / 2.0)
	if touch and touch.pressed and _finger == SkillSlotButton.NO_FINGER and is_visible_in_tree() and not get_tree().paused \
			and touch.position.distance_to(center) <= size.x / 2.0:
		_finger = touch.index
		get_viewport().set_input_as_handled()
		_scale_from(PRESSED_SCALE, PRESS, Tween.TRANS_QUAD)
		player.pick_up.take()
	elif touch and not touch.pressed and touch.index == _finger:
		cancel_touch()
		get_viewport().set_input_as_handled()
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger:
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		cancel_touch()


## Ends a touch that began before the Level changed.
func cancel_touch() -> void:
	_finger = SkillSlotButton.NO_FINGER


func _scale_from(from: float, seconds: float, how: Tween.TransitionType) -> void:
	if _pop:
		_pop.kill()
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		scale = Vector2.ONE
		return
	scale = Vector2.ONE * from
	_pop = create_tween().set_trans(how).set_ease(Tween.EASE_OUT)
	_pop.tween_property(self, ^"scale", Vector2.ONE, seconds)
