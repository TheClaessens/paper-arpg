class_name SkillSlotButton
extends Control
## One Skill slot's button on the Skill bar HUD (see GLOSSARY.md). It shows the slot's Skill, or
## an empty slot. In play it follows the finger that lands on it, like the Touch stick
## does, and reports where it goes and where it lifts, or that the finger was lost without lifting;
## it takes a second finger while the thumb holds the stick. The Skill bar view shows it too, only
## to draw a slot: while the game is paused it takes no finger.
## It is drawn as a Sticker in its Skill colour. The Combat and Skills fan uses round paper rims and
## a wax envelope for Attack in the main slot. Other views can still use the diamond or disc.
## Ready shows the Skill's picture. On
## cooldown, that picture as a dark print with the seconds left and a wedge in its own colours; Just
## came off cooldown, lit for a moment with sparks; Held, a small face sunk into its base; and Empty, a
## faint hatched shape with no face. Held and On cooldown can show together. A yellow ring behind the
## face, in any state, says the next activation spends a Super carrot (see Skill.uses_super_carrot()).
## Its colours come from the Theme (the SkillColour and Sticker types).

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
## Held: the face's and its picture's share of their size, and the tint that darkens them.
const HELD_SCALE := 0.74
const HELD_TINT := Color(0.85, 0.85, 0.85)
## On cooldown: how far the face sinks into its base, on a disc and on the diamond.
const COOLDOWN_SINK := 4.0
const DIAMOND_COOLDOWN_SINK := 5.0
## Just came off cooldown: how far the face rises, and how much the picture grows.
const FRESH_RISE := 5.0
const FRESH_PICTURE := 1.06
## The diamond's corner radius; a disc's is half its width.
const DIAMOND_CORNER := 24
## The picture across, as a share of the face: the rest shows around it as a ring in the Skill colour.
const PICTURE := 0.95
## The three sparks: their angles from 12 o'clock, and how far out from the centre they stand, as a
## share of the face (41 on an 88 disc, 55 on a 108 diamond).
const DISC_SPARKS: Array[float] = [-85.0, -55.0, -25.0]
const DIAMOND_SPARKS: Array[float] = [-70.0, -45.0, -20.0]
const DISC_SPARK_REACH := 41.0 / 88.0
const DIAMOND_SPARK_REACH := 55.0 / 108.0

## The ring behind the face while the next activation spends a Super carrot: how far it reaches past
## the face, and the Ink line around it.
const SUPER_RING := 13.0
const SUPER_LINE := 3.0
const FAN_FACE_INSET := 14.0
const FAN_PRESS_SCALE := 0.94
const FAN_RING_OUTSET := 2.0
const COST_CHECK_SECONDS := 0.1

## An optional cut for older slot pictures outside the fan.
@export var diamond := false
## Uses the paper rims and wax envelope shared by Combat and Skills.
@export var fan_face := false
@export var main_slot := false
## Degrees, clockwise: the Sticker's tilt, drawn only, so the picture, the seconds and the touch area
## stay upright.
@export var tilt := 0.0

## An empty slot drawn over a dark tile: its faint stripes and line are ivory.
@export var on_dark := false:
	set(value):
		on_dark = value
		_look = []

## Whether it shows the yellow ring: the Skill bar HUD sets it each frame. Where the button is drawn small
## the ring would cover its neighbours, so nothing else does.
var ringed := false:
	set(value):
		if value != ringed:
			ringed = value
			_redraw_ring()
## Whether the slot's controller button or key is down: the Skill bar HUD sets it each frame.
var button_held := false
## A paused assignment must leave the icon readable even if its Cooldown has just started.
var assignment := false
## A slot already holding the selected Skill, in the Skill bar view only.
var highlighted := false:
	set(value):
		if value != highlighted:
			highlighted = value
			_redraw_ring()

var _skill: Skill
var _finger := NO_FINGER # touch index that landed on the button
var _held_until := 0.0 # real seconds: Held shows at least until then
var _fresh_until := 0.0 # real seconds: Just came off cooldown shows until then
var _face_top := 0.0 # where the face sits when it neither sinks nor rises
var _look := [] # the state last drawn, so the Sticker is only restyled when it changes
var _cost_check_left := 0.0
var _unaffordable := false

@onready var _face: Control = $Face
@onready var _sticker: Sticker = $Face/Sticker
@onready var _picture: SkillPicture = $Face/Picture
@onready var _count: Label = $Face/Count
@onready var _sparks: Control = $Face/Sparks
@onready var _wax: Control = $Face/Wax
@onready var _cost_mark: Control = $Face/CostMark
@onready var _fan_ring: Control = $FanRing


func _ready() -> void:
	_picture.diamond = diamond
	_sticker.diamond = diamond
	_sticker.perforated = diamond
	_sticker.tilt = tilt
	_wax.draw.connect(_draw_wax)
	_cost_mark.draw.connect(_draw_cost_mark)
	_fan_ring.draw.connect(_draw_fan_ring)
	if diamond:
		_count.theme_type_variation = &"SkillSlotCountMain"


## Puts the button with its centre at `at`, `diameter` across: the round area a finger presses.
## The Sticker inside is `face` across, the same by default; the main slot's diamond is smaller
## than its touch area (Q29).
func place(at: Vector2, diameter: float, face := diameter) -> void:
	size = Vector2.ONE * diameter
	position = at - size / 2.0
	if fan_face:
		face = diameter - FAN_FACE_INSET
		_sticker.wobble = 1.0
		_sticker.hatched = false
		_count.theme_type_variation = &"SkillSlotCountMain" if main_slot else &"SkillSlotCount"
	_face.size = Vector2.ONE * face
	_face_top = (diameter - face) / 2.0
	_face.position = Vector2.ONE * _face_top
	_sticker.corner_radius = DIAMOND_CORNER if diamond else roundi(face / 2.0)
	_picture.size = _face.size * PICTURE * (sqrt(2.0) if diamond else 1.0) # a diamond is as wide as its diagonal
	_picture.position = (_face.size - _picture.size) / 2.0
	_picture.pivot_offset = _picture.size / 2.0
	var angles := DIAMOND_SPARKS if diamond else DISC_SPARKS
	var reach := face * (DIAMOND_SPARK_REACH if diamond else DISC_SPARK_REACH)
	for i in angles.size():
		var spark := _sparks.get_child(i) as Control
		spark.pivot_offset = spark.size / 2.0
		spark.rotation_degrees = angles[i]
		spark.position = _face.size / 2.0 + Vector2.UP.rotated(deg_to_rad(angles[i])) * reach - spark.pivot_offset
	_look = [] # restyle with the new sizes
	_redraw_ring()


## How far the base shows below the face when the slot is Ready: more under the diamond.
func _base() -> int:
	if fan_face:
		return 4
	return get_theme_constant(&"base_large" if diamond else &"base", &"Sticker")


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
		_skill.ready_again.disconnect(light_up)
	_skill = skill
	if skill:
		skill.ready_again.connect(light_up)
	_picture.texture = skill.icon if skill else null
	_cost_check_left = 0.0
	_unaffordable = false
	_look = []


## Shows the slot Held for at least PRESS_TIME, for an activation however short its press.
func show_held() -> void:
	_held_until = _now() + PRESS_TIME


## Lights up as Just came off cooldown does, and also for a Skill just learned.
func light_up() -> void:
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
	if not assignment and _skill.cooldown_left > 0.0:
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
	var base := _base()
	var drop := 0.0
	if fan_face:
		drop = 3.0 if held else 1.0 if cooling else 0.0
	elif held or empty:
		drop = base # sunk into its base; an empty slot sits as low
	elif cooling:
		drop = DIAMOND_COOLDOWN_SINK if diamond else COOLDOWN_SINK
	elif fresh:
		drop = -FRESH_RISE
	var still := DisplayServer.accessibility_should_reduce_animation() == 1
	if still:
		drop = 0.0
	_face.position.y = _face_top + drop
	_sticker.base = 0 if empty else base - roundi(drop)
	_sticker.edged = fan_face or not (held or empty)
	_sticker.hatched = not fan_face and not (held or empty)
	var held_scale := 1.0 if still else FAN_PRESS_SCALE if fan_face else HELD_SCALE
	_sticker.face_scale = held_scale if held else 1.0
	var faint := &"empty_on_dark" if on_dark else &"empty"
	_sticker.stripes = faint if empty else &"cooldown" if cooling else &""
	_sticker.line = StringName(faint + "_line") if empty else &"ink"
	_sticker.self_modulate = HELD_TINT if held or _unaffordable else Color.WHITE
	_sticker.paint_skill(_skill, "_dark" if held else "_light" if fresh else "")
	_picture.look = SkillPicture.Look.PRINTED if cooling else SkillPicture.Look.FULL
	_picture.self_modulate = _sticker.self_modulate
	_picture.scale = Vector2.ONE * (held_scale if held else FRESH_PICTURE if fresh and not fan_face and not still else 1.0)
	_sparks.visible = fresh and not fan_face and not still
	_cost_mark.visible = _unaffordable
	var wax := fan_face and main_slot and _skill is Attack
	_sticker.visible = not wax
	_picture.visible = not wax
	_wax.visible = wax
	_wax.queue_redraw()
	_redraw_ring()


# _input, so the button claims its finger before the Touch stick or the world sees it.
# A new finger only counts in play, on a button that shows (the Skill bar view holds hidden ones);
# one already held is followed to the end.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch:
		if touch.pressed and not touch.canceled and _finger == NO_FINGER and not get_tree().paused \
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
				cancel_touch()
		return
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger:
		get_viewport().set_input_as_handled()
		touch_moved.emit(drag.position)


func _notification(what: int) -> void:
	# The app losing focus can take the finger with no lift this button hears. A pause can't: the
	# button runs while paused (it inherits the HUD's process_mode ALWAYS, so it never gets
	# NOTIFICATION_PAUSED) and follows its finger to the end.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		cancel_touch()


## Ends a touch that no longer belongs to this slot, without delivering a lift.
func cancel_touch() -> void:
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


# Behind the face, which is a child: a yellow disc with an Ink line, or a diamond in the main slot.
func _draw() -> void:
	if fan_face or not ringed:
		return
	var middle := size / 2.0 + Vector2(0.0, _base() / 2.0) # between the face and its base
	for ring: Array in [[SUPER_RING + SUPER_LINE, &"ink"], [SUPER_RING, &"yellow"]]:
		var out: float = ring[0]
		var colour := get_theme_color(ring[1] as StringName, &"Sticker")
		if diamond:
			var tip := _face.size.x / 2.0 * sqrt(2.0) + out
			draw_colored_polygon([middle + Vector2.UP * tip, middle + Vector2.RIGHT * tip, middle + Vector2.DOWN * tip, middle + Vector2.LEFT * tip], colour)
		else:
			draw_circle(middle, _face.size.x / 2.0 + out, colour, true, -1.0, true)


func _redraw_ring() -> void:
	if is_node_ready():
		_fan_ring.queue_redraw()
		queue_redraw()


func _draw_fan_ring() -> void:
	if not fan_face or not (ringed or highlighted or &"just_came_off_cooldown" in _look):
		return
	var center := size / 2.0
	var radius := size.x / 2.0 + FAN_RING_OUTSET
	_fan_ring.draw_arc(center, radius, 0.0, TAU, 56, _fan_ring.get_theme_color(&"post_ink", &"Sticker"), 6.0, true)
	var gold := _fan_ring.get_theme_color(&"post_gold", &"Sticker")
	_fan_ring.draw_arc(center, radius, 0.0, TAU, 56, gold, 3.0, true)
	if ringed or highlighted:
		PostPaper.diamond(_fan_ring, center + Vector2.UP * radius, 8.0, gold)


func _process(delta: float) -> void:
	if fan_face and is_processing_input():
		_check_cost(delta)
	var states := state()
	if states != _look:
		_look = states
		_restyle(states)
	# The share of the Cooldown done: none as it starts, so the face is all dark, the whole face as it ends.
	var done := 1.0 - _skill.cooldown_fraction() if &"on_cooldown" in states else 0.0
	if _sticker.wedge != done:
		_sticker.wedge = done
		_picture.wedge = done
		_wax.queue_redraw()
	# The seconds left, rounded up so 2.1 reads 3; under one second the wedge alone.
	_count.text = str(ceili(_skill.cooldown_left)) if &"on_cooldown" in states and _skill.cooldown_left >= 1.0 else ""


func _check_cost(delta: float) -> void:
	_cost_check_left -= delta
	if _cost_check_left > 0.0:
		return
	_cost_check_left = COST_CHECK_SECONDS
	# Ask the Skill's existing rule without rebuilding its Snapshot for every rendered frame.
	var blocked := _skill != null and _skill.character != null and not _skill.character.is_underground \
			and _skill.cooldown_left == 0.0 and not _skill.can_activate()
	if blocked != _unaffordable:
		_unaffordable = blocked
		_look = []


func _draw_wax() -> void:
	var center := _face.size / 2.0
	var held := &"held" in _look
	var radius := _face.size.x / 2.0 * _sticker.face_scale
	var red := _wax.get_theme_color(&"post_red", &"Sticker")
	PostPaper.seal(_wax, center, radius, red.darkened(0.13) if held else red)
	_wax.draw_set_transform(center, deg_to_rad(-11.0))
	var half := Vector2(0.58, 0.37) * radius
	_wax.draw_rect(Rect2(-half, half * 2.0), _wax.get_theme_color(&"post_cream", &"Sticker"))
	_wax.draw_polyline([Vector2(-half.x, -half.y), Vector2(0.0, half.y * 0.32),
			Vector2(half.x, -half.y)], red, 3.0, true)
	_wax.draw_line(Vector2(-half.x, half.y), Vector2(-half.x * 0.25, 0.0), red, 2.0, true)
	_wax.draw_line(Vector2(half.x, half.y), Vector2(half.x * 0.25, 0.0), red, 2.0, true)
	_wax.draw_circle(Vector2(0.0, half.y * 0.32), 4.0, red, true, -1.0, true)
	_wax.draw_set_transform(Vector2.ZERO)
	if &"on_cooldown" in _look:
		var shade := Color(_wax.get_theme_color(&"post_ink", &"Sticker"), 0.66)
		var dark_radius := radius * 0.92
		if _sticker.wedge < 0.001:
			_wax.draw_circle(center, dark_radius, shade, true, -1.0, true)
			return
		if _sticker.wedge > 0.999:
			return
		var wedge := PackedVector2Array([center])
		var from := -PI / 2.0 + TAU * _sticker.wedge
		for i in range(49):
			var angle := lerpf(from, 3.0 * PI / 2.0, i / 48.0)
			wedge.append(center + Vector2.from_angle(angle) * dark_radius)
		_wax.draw_colored_polygon(wedge, shade)


func _draw_cost_mark() -> void:
	var at := Vector2(_face.size.x - 12.0, 12.0)
	_cost_mark.draw_circle(at, 13.0, _cost_mark.get_theme_color(&"post_ink", &"Sticker"), true, -1.0, true)
	var cream := _cost_mark.get_theme_color(&"post_cream", &"Sticker")
	_cost_mark.draw_arc(at, 12.0, 0.0, TAU, 28, cream, 2.0, true)
	_cost_mark.draw_line(at + Vector2(-6.0, 6.0), at + Vector2(6.0, -6.0), cream, 2.0, true)
