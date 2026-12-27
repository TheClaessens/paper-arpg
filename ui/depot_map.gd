extends Control
## The two Tier 1 pins lead independently to the Floodgate.

@export var ferry: Button
@export var tower: Button
@export var floodgate: Button


func _draw() -> void:
	var rule := get_theme_color(&"ground_stripe", &"Sticker")
	draw_rect(Rect2(Vector2.ZERO, size), get_theme_color(&"ground", &"Sticker"))
	for x in range(0, roundi(size.x), 32):
		draw_line(Vector2(x, 0), Vector2(x, size.y), rule)
	for y in range(0, roundi(size.y), 32):
		draw_line(Vector2(0, y), Vector2(size.x, y), rule)
	var gate := floodgate.position + floodgate.size / 2.0
	var route := get_theme_color(&"brass_dark", &"Sticker")
	draw_dashed_line(ferry.position + ferry.size / 2.0, gate, route, 3.0, 9.0)
	draw_dashed_line(tower.position + tower.size / 2.0, gate, route, 3.0, 9.0)
	draw_rect(Rect2(Vector2.ZERO, size), get_theme_color(&"ink", &"Sticker"), false, 2.0)


func _ready() -> void:
	resized.connect(queue_redraw)
