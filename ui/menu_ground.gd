class_name MenuGround
extends Control
## Opaque stationery behind every Menu. The binding follows the safe area of the header controls.

## The corners of a dot: as many as draw_circle() gives a circle of any size, so the dots look just like its.
const DOT_CORNERS := 64

@export var header_height := 90.0
## Off on the pause menu, whose Character card holds the header.
@export var header := true
## How far in from the bottom right corner the postmark's centre sits.
@export var postmark_inset := Vector2(132, 108)


func _draw() -> void:
	var ink := get_theme_color(&"ink", &"Sticker")
	var paper := get_theme_color(&"ground", &"Sticker")
	var rule := get_theme_color(&"ground_stripe", &"Sticker")
	var bottom := SafeArea.within_margin(self).position.y + header_height if header else -12.0
	draw_rect(Rect2(Vector2.ZERO, size), paper)
	_draw_dots(int(bottom) + 22, Color(rule, 0.6))
	postmark(self, size - postmark_inset, Color(rule, 0.6))
	if header:
		draw_rect(Rect2(0, 0, size.x, bottom), ink)
		airmail(self, Rect2(0, bottom, size.x, 10.0))
		draw_line(Vector2(0, bottom + 10.0), Vector2(size.x, bottom + 10.0), ink, 2.0)


# The rows of dots from `top` down, each row in one piece: draw_circle() would make the graphics card a piece
# for each dot, about 1400 of them each time a Menu opens.
func _draw_dots(top: int, colour: Color) -> void:
	var row := _row_of_dots(size.x)
	if row.is_empty():
		return
	var indices := PackedInt32Array() # which corners make a triangle: each dot is a fan from its first corner
	for first in range(0, row.size(), DOT_CORNERS):
		for corner in range(first + 1, first + DOT_CORNERS - 1):
			indices.append(first)
			indices.append(corner)
			indices.append(corner + 1)
	for y in range(top, ceili(size.y), 24):
		var corners := Transform2D(0.0, Vector2(0.0, y)) * row # the same row, moved down to `y`
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, corners, [colour])


# The corners of a row of dots across `width`, dot after dot, with the dots' centres at a height of 0.
static func _row_of_dots(width: float) -> PackedVector2Array:
	var dot := PackedVector2Array()
	for corner in DOT_CORNERS:
		dot.append(Vector2.from_angle(corner * TAU / DOT_CORNERS) * 1.2)
	var row := PackedVector2Array()
	for x in range(12, ceili(width), 24):
		row.append_array(Transform2D(0.0, Vector2(x, 0.0)) * dot)
	return row


## An impression on the paper, rings and the three wavy lines of a cancelled stamp, drawn on `on`
## at `size_share` of the Menus' size. Shared with the Gear Postal tag.
static func postmark(on: CanvasItem, centre: Vector2, colour: Color, size_share := 1.0) -> void:
	on.draw_set_transform(centre, -0.22, Vector2.ONE * size_share)
	for radius: float in [86.0, 76.0, 52.0]:
		on.draw_circle(Vector2.ZERO, radius, colour, false, 3.0, true)
	for y: int in [-16, 0, 16]:
		var points := PackedVector2Array()
		for x in range(-288, -96, 4):
			points.append(Vector2(x, y + sin(x / 14.0) * 5.0))
		on.draw_polyline(points, colour, 3.0, true)
	on.draw_set_transform(Vector2.ZERO)


## Red and blue ink printed diagonally on ivory tape. Shared by the Menus and the HUD.
static func airmail(on: Control, rect: Rect2) -> void:
	on.draw_rect(rect, on.get_theme_color(&"cut_edge", &"Sticker"))
	var step := rect.size.y * 3.0
	for i in floori(rect.size.x / step):
		var at := rect.position + Vector2(i * step, 0.0)
		var slant := Vector2(rect.size.y, 0.0)
		var down := Vector2(0.0, rect.size.y)
		var points := PackedVector2Array([at + slant, at + slant * 2.5, at + down + slant * 1.5, at + down])
		on.draw_colored_polygon(points, on.get_theme_color(&"indigo" if i % 2 else &"red", &"Sticker"))
