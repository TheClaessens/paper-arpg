class_name SkillSlotButton
extends Control
## One Skill slot's button on the Skill bar HUD (see GLOSSARY.md). It shows the slot's Skill, or
## an empty slot. In play it follows the finger that lands on it, like the Touch stick
## does, and reports where it goes and where it lifts, or that the finger was lost without lifting;
## it takes a second finger while the thumb holds the stick. While the Skill bar is being changed it
## shows a focusable Button instead, which emits `chosen`.
## It is drawn as a Sticker in its Skill colour, a disc or, for the main slot, a diamond, in one of
## the states of .scratch/ui-overhaul/spec.md, shared rule 11: Ready; On cooldown, striped dark with
## the seconds left and a wedge in the Skill colour; Just came off cooldown, lit for a moment with
## sparks; Held, a small face sunk into its base; and Empty, a faint hatched shape with no face. Held and On
## cooldown can show together. Its colours come from the Theme (the SkillColour and Sticker types).

signal chosen
## A finger landed on the button at `at`, moved to `at`, or lifted at `at` (viewport coordinates).
signal touch_started(at: Vector2)
signal touch_moved(at: Vector2)
signal touch_ended(at: Vector2)
## The finger was taken away without lifting: the system cancelled its touch, or the app lost focus.
signal touch_lost

const NO_FINGER := -1

## The shortest time a slot shows Held, so a quick tap shows (Q26), and how long it shows Just came
## off cooldown (Q27). In real seconds: neither a hitstop nor a pause stops them.
const PRESS_TIME := 0.15
const FLASH_TIME := 0.3
## Held: the face's share of its size, the icon's, and the tint that darkens its dark tone.
const HELD_SCALE := 0.74
const HELD_ICON := 0.7
const HELD_TINT := Color(0.85, 0.85, 0.85)
## On cooldown: how far the face sinks into its base, on a disc and on the diamond.
const COOLDOWN_SINK := 4.0
const DIAMOND_COOLDOWN_SINK := 5.0
## Just came off cooldown: how far the face rises, and how much the icon grows.
const FRESH_RISE := 5.0
const FRESH_ICON := 1.12
## The diamond's corner radius; a disc's is half its width.
const DIAMOND_CORNER := 24
## The icon across, as a share of the face: 46 on an 88 disc, 72 on a 108 diamond.
const DISC_ICON := 46.0 / 88.0
const DIAMOND_ICON := 72.0 / 108.0
## The three sparks: their angles from 12 o'clock, and how far out from the centre they stand, as a
## share of the face (41 on an 88 disc, 55 on a 108 diamond).
const DISC_SPARKS: Array[float] = [-85.0, -55.0, -25.0]
const DIAMOND_SPARKS: Array[float] = [-70.0, -45.0, -20.0]
const DISC_SPARK_REACH := 41.0 / 88.0
const DIAMOND_SPARK_REACH := 55.0 / 108.0

## The main slot is a diamond; the others are discs.
@export var diamond := false
## Degrees, clockwise: the Sticker's tilt, drawn only, so the icon, the seconds and the touch area
## stay upright.
@export var tilt := 0.0

## Whether the slot's controller button or key is down: the Skill bar HUD sets it each frame.
var button_held := false

var _skill: Skill
var _finger := NO_FINGER # touch index that landed on the button
var _held_until := 0.0 # real seconds: Held shows at least until then
var _fresh_until := 0.0 # real seconds: Just came off cooldown shows until then
var _face_top := 0.0 # where the face sits when it neither sinks nor rises
var _look := [] # the state last drawn, so the Sticker is only restyled when it changes

@onready var _face: Control = $Face
@onready var _sticker: Sticker = $Face/Sticker
@onready var _icon: TextureRect = $Face/Icon
@onready var _shadow: TextureRect = $Face/Icon/Shadow
@onready var _count: Label = $Face/Count
@onready var _sparks: Control = $Face/Sparks
@onready var _ring: Control = $Ring
@onready var _choose: Button = $Choose


func _ready() -> void:
	_choose.pressed.connect(chosen.emit)
	_icon.self_modulate = get_theme_color(&"text", &"Sticker")
	_shadow.self_modulate = get_theme_color(&"ink", &"Sticker")
	_sticker.diamond = diamond
	_sticker.tilt = tilt
	if diamond:
		_count.theme_type_variation = &"SkillSlotCountMain"
	set_editing(false)
	set_ringed(false)


## Puts the button with its centre at `at`, `diameter` across: the round area a finger presses.
## The Sticker inside is `face` across, the same by default; the main slot's diamond is smaller
## than its touch area (Q29).
func place(at: Vector2, diameter: float, face := diameter) -> void:
	size = Vector2.ONE * diameter
	position = at - size / 2.0
	_face.size = Vector2.ONE * face
	_face_top = (diameter - face) / 2.0
	_face.position = Vector2.ONE * _face_top
	_sticker.corner_radius = DIAMOND_CORNER if diamond else roundi(face / 2.0)
	_icon.size = _face.size * (DIAMOND_ICON if diamond else DISC_ICON)
	_icon.position = (_face.size - _icon.size) / 2.0
	_icon.pivot_offset = _icon.size / 2.0
	var angles := DIAMOND_SPARKS if diamond else DISC_SPARKS
	var reach := face * (DIAMOND_SPARK_REACH if diamond else DISC_SPARK_REACH)
	for i in angles.size():
		var spark := _sparks.get_child(i) as Control
		spark.pivot_offset = spark.size / 2.0
		spark.rotation_degrees = angles[i]
		spark.position = _face.size / 2.0 + Vector2.UP.rotated(deg_to_rad(angles[i])) * reach - spark.pivot_offset
	_look = [] # restyle with the new sizes


## The button's centre, in viewport coordinates.
func centre() -> Vector2:
	return global_position + size / 2.0


## Whether `at` lies on the round button.
func covers(at: Vector2) -> bool:
	return at.distance_to(centre()) <= size.x / 2.0


## Shows `skill`, or an empty slot when it is null, and Just came off cooldown whenever that Skill
## is ready again.
func show_skill(skill: Skill) -> void:
	if _skill:
		_skill.ready_again.disconnect(_freshen)
	_skill = skill
	if skill:
		skill.ready_again.connect(_freshen)
	_icon.texture = skill.icon if skill else null
	_shadow.texture = _icon.texture
	_look = []


## In play the slot is pressed by touch; while editing it is chosen with a tap, click or controller.
func set_editing(on: bool) -> void:
	_choose.visible = on


## Rings the slot, marking it as the one being changed.
func set_ringed(on: bool) -> void:
	_ring.visible = on


func focus(hidden := false) -> void:
	_choose.grab_focus(hidden)


## Whether the slot has focus and shows it: not after a tap or a click (see focus()).
func shows_focus() -> bool:
	return _choose.has_focus(true)


## Shows the slot Held for at least PRESS_TIME, for an activation however short its press.
func show_held() -> void:
	_held_until = _now() + PRESS_TIME


func _freshen() -> void:
	_fresh_until = _now() + FLASH_TIME


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## The slot's state now, as shared rule 11 names them: &"empty", or any of &"held" and
## &"on_cooldown" together, or &"just_came_off_cooldown", or &"ready".
func state() -> Array[StringName]:
	if _skill == null:
		return [&"empty"]
	var now := _now()
	var states: Array[StringName] = []
	if _finger != NO_FINGER or button_held or now < _held_until:
		states.append(&"held")
	if _skill.cooldown_left > 0.0:
		states.append(&"on_cooldown")
	elif states.is_empty() and now < _fresh_until:
		states.append(&"just_came_off_cooldown")
	if states.is_empty():
		states.append(&"ready")
	return states


# Draws the slot in its state. The face sinks or rises by moving the Face; the base shrinks or grows
# by as much, so its bottom stays put.
func _restyle(states: Array[StringName]) -> void:
	var held := &"held" in states
	var cooling := &"on_cooldown" in states
	var fresh := &"just_came_off_cooldown" in states
	var empty := &"empty" in states
	var base := get_theme_constant(&"base_large" if diamond else &"base", &"Sticker")
	var drop := 0.0
	if held or empty:
		drop = base # sunk into its base; an empty slot sits as low
	elif cooling:
		drop = DIAMOND_COOLDOWN_SINK if diamond else COOLDOWN_SINK
	elif fresh:
		drop = -FRESH_RISE
	_face.position.y = _face_top + drop
	_sticker.base = 0 if empty else base - roundi(drop)
	_sticker.edged = not (held or empty)
	_sticker.hatched = not (held or empty)
	_sticker.face_scale = HELD_SCALE if held else 1.0
	_sticker.stripes = &"empty" if empty else &"cooldown" if cooling else &""
	_sticker.line = &"empty_line" if empty else &"ink"
	_sticker.self_modulate = HELD_TINT if held else Color.WHITE
	# The Skill colour, named after the Skill's scene; Indigo for a Skill without one.
	var colour := StringName(_skill.scene_file_path.get_file().get_basename()) if _skill else &""
	_sticker.face_type = &"SkillColour" if has_theme_color(colour, &"SkillColour") else &"Sticker"
	if _sticker.face_type == &"Sticker":
		colour = &"indigo"
	_sticker.face = StringName(colour + ("_dark" if held else "_light" if fresh else ""))
	_icon.visible = not (empty or cooling)
	_icon.scale = Vector2.ONE * (HELD_ICON if held else FRESH_ICON if fresh else 1.0)
	_sparks.visible = fresh


# _input, so the button claims its finger before the Touch stick or the world sees it.
# A new finger only counts in play, on a button that shows (the pause menu's Skill bar tile holds
# hidden ones); one already held is followed to the end.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch:
		if touch.pressed and _finger == NO_FINGER and not _choose.visible and not get_tree().paused \
				and is_visible_in_tree() and covers(touch.position):
			_finger = touch.index
			show_held()
			get_viewport().set_input_as_handled()
			touch_started.emit(touch.position)
		elif not touch.pressed and touch.index == _finger:
			get_viewport().set_input_as_handled()
			if _is_lift(touch):
				_finger = NO_FINGER
				touch_ended.emit(touch.position)
			else:
				_lose_finger()
		return
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger:
		get_viewport().set_input_as_handled()
		touch_moved.emit(drag.position)


func _notification(what: int) -> void:
	# The app losing focus can take the finger with no lift this button hears. A pause can't: the
	# button runs while paused (it inherits the HUD's process_mode ALWAYS, so it never gets
	# NOTIFICATION_PAUSED) and follows its finger to the end.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_lose_finger()


func _lose_finger() -> void:
	if _finger == NO_FINGER:
		return
	_finger = NO_FINGER
	touch_lost.emit()


## Whether `touch`, a release, is a lift and not the system taking the touch away. Android marks a
## taken touch `canceled`; Godot 4.7 on iOS doesn't, and puts it at (-1, -1).
# ponytail: a lift left of or above the window (the Mac's mouse emulating touch) counts as lost;
# drop the position check once Godot on iOS sets `canceled`.
static func _is_lift(touch: InputEventScreenTouch) -> bool:
	return not touch.canceled and touch.position.x >= 0.0 and touch.position.y >= 0.0


func _process(_delta: float) -> void:
	var states := state()
	if states != _look:
		_look = states
		_restyle(states)
	var left := _skill.cooldown_fraction() if _skill else 0.0
	if _sticker.wedge != left:
		_sticker.wedge = left
	# The seconds left, rounded up so 2.1 reads 3; under one second the wedge alone. An empty slot
	# shows a plus while the Skill bar is changed.
	if _skill == null:
		_count.text = "+" if _choose.visible else ""
	else:
		_count.text = str(ceili(_skill.cooldown_left)) if _skill.cooldown_left >= 1.0 else ""
	_count.visible = _count.text != ""
