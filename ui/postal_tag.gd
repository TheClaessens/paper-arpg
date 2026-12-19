class_name PostalTag
extends Button
## A Postal tag (see GLOSSARY.md) on the pause menu. Its Sticker, pointed at the left, is the paper;
## this script adds what the Sticker doesn't draw: the brass eyelet punched near the point, the
## short cord looped through it from the binding on the left, the dotted rule after the icon, the
## chevron, and on the Gear tag a faint postmark. The eyelet and cord hang with the Sticker's tilt;
## the rule and chevron stay upright with the text, as a Sticker's text does. Opening the menu
## settles the tag onto its tilt with a little swing (settle()); a press sinks it onto its base.

## The Sticker colour of the rule and the chevron, the word's own colour.
@export var marks := &"ink"
## Whether the faint postmark of the design shows on the face: on the Gear tag.
@export var postmarked := false

## How far left of the tag the cord reaches: must match the Tags column's left inset in
## pause_menu.tscn (40) less the binding seam's (CharacterCard, 8).
const CORD := 32.0
## How far the cord sags at its middle.
const DROOP := 7.0
## How far a press sinks the tag, its base shrinking as much.
const PRESS := 3.0
## Where the eyelet's centre sits in from the point.
const EYELET_X := 36.0
const RULE_X := 176.0
## How far the chevron's tip sits in from the right end, and how big it is.
const CHEVRON := Vector2(34.0, 12.0)
## How far past its tilt a tag swings as it settles, in degrees, and how long it takes.
const SWING := 2.6
const SETTLE_TIME := 0.55

@onready var _sticker: Sticker = $Sticker
@onready var _tilt := _sticker.tilt
var _settling: Tween


func _ready() -> void:
	button_down.connect(_sink.bind(PRESS))
	button_up.connect(_sink.bind(-PRESS))


## Swings the tag onto its tilt after `delay` seconds, as if just hung on its cord.
func settle(delay: float) -> void:
	if _settling:
		_settling.kill() # reopened mid-swing
	_hang(_tilt + SWING)
	_settling = create_tween()
	_settling.tween_method(_hang, _tilt + SWING, _tilt, SETTLE_TIME).set_delay(delay) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# Everything on the tag moves down by `by`, and the Sticker's base shrinks by as much: its foot stays.
func _sink(by: float) -> void:
	for child: Control in get_children():
		child.position.y += by
	_sticker.base -= roundi(by)
	queue_redraw()


func _hang(tilt: float) -> void:
	_sticker.tilt = tilt
	queue_redraw()


func _draw() -> void:
	var middle := size.y / 2.0
	var colour := get_theme_color(marks, &"Sticker")
	if postmarked:
		MenuGround.postmark(self, Vector2(size.x - 232.0, middle + 4.0),
				Color(get_theme_color(&"ground_stripe", &"Sticker"), 0.45), 0.5)
	for y in range(18, int(size.y) - 18, 8): # the dotted rule after the icon
		draw_line(Vector2(RULE_X, y), Vector2(RULE_X, y + 3.0), Color(colour, 0.5), 2.0)
	var tip := Vector2(size.x - CHEVRON.x, middle)
	draw_polyline([tip + Vector2(-CHEVRON.y, -CHEVRON.y), tip, tip + Vector2(-CHEVRON.y, CHEVRON.y)],
			colour, 5.5, true)
	draw_set_transform_matrix(Transform2D(0.0, _sticker.position) * _sticker.drawn_at())
	_draw_eyelet(Vector2(EYELET_X, middle))
	draw_set_transform_matrix(Transform2D.IDENTITY)


# The brass eyelet with the cord through it: from a curled end at the binding, `CORD` left of the
# tag, the cord sags a little, passes under the eyelet's ring into its hole, and its tail comes back
# out over the lower rim. Each length has a dark edge, a brass body and a light glint.
func _draw_eyelet(at: Vector2) -> void:
	var brass := get_theme_color(&"brass", &"Sticker")
	var light := get_theme_color(&"brass_light", &"Sticker")
	draw_circle(at + Vector2(0, 2), 13.0, get_theme_color(&"ink", &"Sticker"))
	draw_circle(at, 8.0, get_theme_color(&"ground", &"Sticker")) # the hole
	var end := Vector2(-CORD, at.y)
	var cord := Curve2D.new()
	cord.add_point(end + Vector2(5, 9), Vector2.ZERO, Vector2(-7, -2)) # the curl at the binding
	cord.add_point(end, Vector2(-2, 4), Vector2(CORD * 0.3, DROOP * 1.4))
	cord.add_point(at, Vector2(-CORD * 0.3, DROOP * 1.2))
	_draw_cord(cord)
	draw_circle(at, 10.0, brass, false, 4.4, true)
	draw_circle(at, 9.0, light, false, 1.6, true)
	var tail := Curve2D.new()
	tail.add_point(at, Vector2.ZERO, Vector2(5, 2))
	tail.add_point(at + Vector2(7, 12), Vector2(1, -5))
	_draw_cord(tail)


func _draw_cord(length: Curve2D) -> void:
	var points := length.tessellate()
	draw_polyline(points, get_theme_color(&"brass_dark", &"Sticker"), 9.5, true)
	draw_polyline(points, get_theme_color(&"brass", &"Sticker"), 6.5, true)
	draw_polyline(points, Color(get_theme_color(&"brass_light", &"Sticker"), 0.8), 2.4, true)
