class_name PostalTag
extends Button
## A Postal tag (see GLOSSARY.md) on the pause menu. Its Sticker, pointed at the left, is the paper;
## this script adds what the Sticker doesn't draw: the brass eyelet punched near the point, the
## short cord from it to the binding on the left, the dotted rule after the icon, the chevron, and
## on the Gear tag a faint postmark. The eyelet and cord hang with the Sticker's tilt; the rule and
## chevron stay upright with the text, as a Sticker's text does. Opening the menu settles the tag
## onto its tilt with a little swing (settle()).

## How far left of the tag the cord reaches: the binding it is tied to.
@export var cord := 32.0
## The Sticker colour of the rule and the chevron, the word's own colour.
@export var marks := &"ink"
## Whether the faint postmark of the design shows on the face: on the Gear tag.
@export var postmarked := false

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


## Swings the tag onto its tilt after `delay` seconds, as if just hung on its cord.
func settle(delay: float) -> void:
	_hang(_tilt + SWING)
	create_tween().tween_method(_hang, _tilt + SWING, _tilt, SETTLE_TIME).set_delay(delay) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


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
	draw_set_transform_matrix(_sticker.drawn_at())
	_draw_eyelet(Vector2(EYELET_X, middle))
	draw_set_transform_matrix(Transform2D.IDENTITY)


# The cord runs from the eyelet to a brass stud on the binding, `cord` left of the tag, with a
# dark edge, a brass body and a light glint; then the eyelet goes on top of its end.
func _draw_eyelet(at: Vector2) -> void:
	var brass := get_theme_color(&"brass", &"Sticker")
	var dark := get_theme_color(&"brass_dark", &"Sticker")
	var light := get_theme_color(&"brass_light", &"Sticker")
	var ink := get_theme_color(&"ink", &"Sticker")
	var stud := Vector2(-cord, at.y + 2.0)
	var curve := Curve2D.new()
	curve.add_point(at, Vector2.ZERO, Vector2(-14, 8))
	curve.add_point(stud, Vector2(16, -10))
	var points := curve.tessellate()
	draw_polyline(points, dark, 9.0, true)
	draw_polyline(points, brass, 6.5, true)
	draw_polyline(points, Color(light, 0.8), 2.4, true)
	draw_circle(stud, 8.0, ink)
	draw_circle(stud, 6.4, brass)
	draw_circle(stud, 2.8, ink)
	draw_circle(at + Vector2(0, 2), 13.0, ink)
	draw_circle(at, 12.0, brass)
	draw_circle(at, 9.0, light, false, 2.2, true)
	draw_circle(at, 6.7, dark)
