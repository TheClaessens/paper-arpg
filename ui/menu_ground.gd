class_name MenuGround
extends Control
## The ground of a Menu screen (see GLOSSARY.md): the Theme's Sticker `ground` colour, striped with
## `ground_stripe` bands `ground_stripe_width` wide and as far apart, at the CSS angle
## `ground_stripe_angle` (135: the stripes run from the lower left to the upper right). Opaque, so
## the game is hidden, not dimmed (Q11).


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), get_theme_color(&"ground", &"Sticker"))
	var width := float(get_theme_constant(&"ground_stripe_width", &"Sticker"))
	var reach := size.length() / 2.0 # from the centre to a corner, so the turned stripes cover it all
	# A CSS angle points across the stripes, 0 being up; upright stripes turned by it less 90 run square to it.
	var angle := deg_to_rad(get_theme_constant(&"ground_stripe_angle", &"Sticker") - 90.0)
	draw_set_transform(size / 2.0, angle)
	var x := -reach
	while x < reach:
		draw_rect(Rect2(x, -reach, width, reach * 2.0), get_theme_color(&"ground_stripe", &"Sticker"))
		x += width * 2.0
