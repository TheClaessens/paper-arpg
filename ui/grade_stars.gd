class_name GradeStars
extends Control
## The grade of a Stamp as that many small stars in a row, so it can't be taken for a number of Sockets.
## It draws them itself: the fonts have no star.

## How large one star is, and how far the next one stands, in HUD units.
@export var star := 14.0:
	set(value):
		star = value
		_fit()

## How many stars show: a Stamp's grade, or 0 for none.
var grade := 0:
	set(value):
		grade = value
		_fit()


func _ready() -> void:
	_fit()


func _draw() -> void:
	for index in grade:
		var middle := Vector2(star * (index + 0.5), size.y / 2.0)
		draw_colored_polygon(_points(middle, star * 0.56), get_theme_color(&"line", &"GradeStars"))
		draw_colored_polygon(_points(middle, star * 0.4), get_theme_color(&"star", &"GradeStars"))


func _fit() -> void:
	custom_minimum_size = Vector2(star * grade, star)
	visible = grade > 0
	queue_redraw()


# The ten corners of a star of `radius` around `middle`.
static func _points(middle: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for corner in 10:
		points.append(middle + Vector2.UP.rotated(TAU * corner / 10.0) * (radius if corner % 2 == 0 else radius * 0.5))
	return points
