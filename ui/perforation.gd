class_name Perforation
extends Control
## A dashed line across the middle of its rect, as torn paper is perforated: on the pause menu, it
## sets Resume apart from the Postal tags above it.


func _draw() -> void:
	draw_dashed_line(Vector2(0, size.y / 2.0), Vector2(size.x, size.y / 2.0),
			Color(get_theme_color(&"brass_dark", &"Sticker"), 0.6), 2.2, 6.0)
