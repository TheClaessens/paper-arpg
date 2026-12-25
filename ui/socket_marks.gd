class_name SocketMarks
extends Control
## The Gear Sockets of a piece at a glance, wherever the piece shows: a small stamp's outline for each,
## blue with a red postmark ring while it is empty, and its Stamp once one sits in it. A piece without a
## Socket shows none. It draws them itself, so they stay sharp at any size.

## How many teeth of the perforated edge one side has, besides its first.
const TEETH := 4

## How large one is, in HUD units.
@export var mark := 26.0:
	set(value):
		mark = value
		_fit()

var _held: Array[Stamp] = []


func _ready() -> void:
	_fit()


## Shows a mark for each Socket in `held`: the Stamp in it, or null for an empty one.
func show_sockets(held: Array[Stamp]) -> void:
	_held = held
	_fit()


## How many it shows.
func count() -> int:
	return _held.size()


func _draw() -> void:
	for index in _held.size():
		var place := Rect2(index * _step(), (size.y - mark) / 2.0, mark, mark)
		_draw_paper(place, mark * 0.07, get_theme_color(&"ink", &"Sticker"))
		_draw_paper(place, 0.0, get_theme_color(&"cut_edge", &"Sticker"))
		var stamp := _held[index]
		if stamp:
			draw_texture_rect(stamp.texture, place.grow(-mark * 0.04), false)
		else:
			draw_rect(place.grow(-mark * 0.16), get_theme_color(&"tray", &"Sticker"))
			draw_arc(place.get_center(), mark * 0.2, 0.0, TAU, 24, get_theme_color(&"red", &"Sticker"), mark * 0.11, true)


# A stamp's paper in `place`, its edge a row of round teeth, all of it `more` larger on every side.
func _draw_paper(place: Rect2, more: float, colour: Color) -> void:
	var tooth := mark / (TEETH * 2.0 + 1.0)
	draw_rect(place.grow(more - tooth), colour)
	for index in TEETH + 1:
		var along := tooth + index * (mark - 2.0 * tooth) / TEETH
		for at: Vector2 in [Vector2(along, tooth), Vector2(along, mark - tooth), Vector2(tooth, along), Vector2(mark - tooth, along)]:
			draw_circle(place.position + at, tooth * 0.8 + more, colour, true, -1.0, true)


func _step() -> float:
	return mark * 1.18


func _fit() -> void:
	custom_minimum_size = Vector2(maxf(0.0, _held.size() * _step() - (_step() - mark)), mark)
	visible = not _held.is_empty()
	queue_redraw()
