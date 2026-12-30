class_name PostalTag
extends Button
## An illustration and the caption below it belong to one Button. Only those
## two regions take a touch, with one focus stop, one signal and one sound.

var subject := Rect2()


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point) or subject.has_point(point + position)


func _draw() -> void:
	var middle := size * 0.5
	if theme_type_variation == &"PostPrimary":
		var p := middle - Vector2(75, 0)
		var triangle := PackedVector2Array([p + Vector2(-7, -11), p + Vector2(10, 0), p + Vector2(-7, 11)])
		draw_colored_polygon(triangle, get_theme_color(&"post_cream", &"Sticker"))
	else:
		PostPaper.sprigs(self, middle, 57, get_theme_color(&"post_green", &"Sticker"))
