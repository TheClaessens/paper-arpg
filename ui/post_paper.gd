class_name PostPaper
extends RefCounted
## Drawing shared by the courier's stationery. Rectangles are local to the control
## doing the drawing. The artwork has no say over hit areas or input.

const PAPER := preload("res://standin_art/post/menu/paper.png")
const ARCH := preload("res://standin_art/post/menu/arch.png")
const NIGHT := preload("res://standin_art/post/menu/night.png")


static func header(canvas: Control, bottom: float) -> void:
	var w := canvas.size.x
	var cream := canvas.get_theme_color(&"post_cream", &"Sticker")
	var blue := canvas.get_theme_color(&"post_blue", &"Sticker")
	var red := canvas.get_theme_color(&"post_red", &"Sticker")
	canvas.draw_rect(Rect2(0, 0, w, bottom), canvas.get_theme_color(&"post_navy", &"Sticker"))
	canvas.draw_line(Vector2(0, 4), Vector2(w, 4), canvas.get_theme_color(&"post_header_rule", &"Sticker"), 4)
	canvas.draw_dashed_line(Vector2(0, 10), Vector2(w, 10), Color(cream, 0.4), 1.6, 8)
	canvas.draw_rect(Rect2(0, bottom - 8, w, 8), cream)
	for i in range(-1, ceili(w / 28.0)):
		var p := Vector2(i * 28, bottom)
		var stripe := PackedVector2Array([p, p + Vector2(8, -8), p + Vector2(25, -8), p + Vector2(17, 0)])
		canvas.draw_colored_polygon(stripe, blue if i % 2 == 0 else red)


static func sheet(canvas: Control, rect: Rect2) -> void:
	var dark := canvas.get_theme_color(&"post_dark", &"Sticker")
	var brown := canvas.get_theme_color(&"post_brown", &"Sticker")
	var ink := canvas.get_theme_color(&"post_ink", &"Sticker")
	canvas.draw_rect(Rect2(rect.position - Vector2(6, 0), Vector2(6, rect.size.y)), Color(dark, 0.55))
	canvas.draw_texture_rect(PAPER, rect, false)
	canvas.draw_line(rect.position + Vector2(10, 0), rect.end - Vector2(rect.size.x - 10, 0), Color(brown, 0.24), 2)
	for j in range(12, int(rect.size.y), 24):
		canvas.draw_circle(rect.position + Vector2(0, j), 4.5, ink, true, -1, true)


static func garden(canvas: Control, rect: Rect2) -> void:
	var crop := NIGHT.get_size()
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	var ratio := rect.size / crop
	crop = rect.size / maxf(ratio.x, ratio.y)
	var source := Rect2((NIGHT.get_size() - crop) * 0.5, crop)
	canvas.draw_texture_rect_region(NIGHT, rect, source, Color(1.38, 1.34, 1.28))


static func arch(canvas: Control, rect: Rect2) -> void:
	canvas.draw_texture_rect(ARCH, rect, false)


static func ticket(canvas: Control, rect: Rect2, fill: Color, edge: Color, width: float = 2.0, cut: float = 10.0) -> void:
	var corner := minf(cut, minf(rect.size.x, rect.size.y) * 0.45)
	var x := Vector2(corner, 0)
	var y := Vector2(0, corner)
	var a := rect.position
	var b := rect.end
	var c := Vector2(b.x, a.y)
	var d := Vector2(a.x, b.y)
	var path := PackedVector2Array([a + x, c - x, c + y, b - y, b - x, d + x, d - y, a + y])
	if fill.a > 0.0:
		canvas.draw_colored_polygon(path, fill)
	if edge.a > 0.0 and width > 0.0:
		path.append(path[0])
		canvas.draw_polyline(path, edge, width, true)


static func seal(canvas: Control, center: Vector2, radius: float, color: Color) -> void:
	var rim := PackedVector2Array()
	var base := PackedVector2Array()
	for i in 96:
		var angle := i * TAU / 96.0
		var r := radius * (1.0 + 0.033 * sin(angle * 7) + 0.025 * cos(angle * 11 + 0.4))
		var p := center + Vector2.from_angle(angle) * r
		rim.append(p)
		base.append(p + Vector2(0, 4))
	canvas.draw_colored_polygon(base, color.darkened(0.52))
	canvas.draw_colored_polygon(rim, color)
	rim.append(rim[0])
	var cream := canvas.get_theme_color(&"post_cream", &"Sticker")
	canvas.draw_polyline(rim, cream, 2.5, true)
	canvas.draw_arc(center, radius * 0.83, 0, TAU, 56, color.darkened(0.4), 3, true)
	canvas.draw_arc(center + Vector2(0, 2), radius * 0.83, 0, TAU, 56, Color(cream, 0.65), 2, true)


static func diamond(canvas: Control, center: Vector2, r: float, color: Color) -> void:
	var x := Vector2(r * 0.78, 0)
	var y := Vector2(0, r)
	canvas.draw_colored_polygon(PackedVector2Array([center - x, center - y, center + x, center + y]), color)


static func _word(canvas: Control, center: Vector2, text: String, size: int, color: Color, limit: float) -> void:
	var font := canvas.get_theme_font(&"font", &"Button")
	while size > 14 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > limit:
		size -= 1
	var baseline := center + Vector2(-limit / 2.0, (font.get_ascent(size) - font.get_descent(size)) / 2.0)
	canvas.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, limit, size, color)


static func progress(canvas: Control, center: Vector2, level: int, fraction: float) -> void:
	ticket(canvas, Rect2(center - Vector2(74, 21), Vector2(166, 42)),
			canvas.get_theme_color(&"post_dark", &"Sticker"), canvas.get_theme_color(&"post_progress_edge", &"Sticker"))
	var gold := canvas.get_theme_color(&"post_gold", &"Sticker")
	var empty := canvas.get_theme_color(&"post_progress_empty", &"Sticker")
	for i in 5:
		var full := (i + 1) <= floori(fraction * 5.0)
		diamond(canvas, center + Vector2(-15 + i * 22, 0), 9, gold if full else empty)
	var at := center - Vector2(62, 0)
	seal(canvas, at, 33, canvas.get_theme_color(&"post_blue", &"Sticker"))
	_word(canvas, at, "Lv %d" % level, 22, canvas.get_theme_color(&"post_cream", &"Sticker"), 55)


static func points(canvas: Control, center: Vector2, count: int) -> void:
	ticket(canvas, Rect2(center - Vector2(98, 27), Vector2(196, 54)),
			canvas.get_theme_color(&"post_dark", &"Sticker"), canvas.get_theme_color(&"post_points_edge", &"Sticker"))
	var gold := canvas.get_theme_color(&"post_gold", &"Sticker")
	diamond(canvas, center - Vector2(69, 0), 11, gold)
	var words := "1 point" if count == 1 else "%d points" % count
	_word(canvas, center + Vector2(15, 0), words, 27, gold, 142)


static func action(button: Button, primary: bool = false) -> void:
	button.theme_type_variation = &"PostPrimary" if primary else &"PostAction"


static func back(button: Button) -> void:
	button.theme_type_variation = &"PostBack"


static func title(label: Label, font_size: int = 34, color_role: StringName = &"post_ink") -> void:
	var settings := LabelSettings.new()
	settings.font = label.get_theme_font(&"lilita", &"Sticker")
	settings.font_color = label.get_theme_color(color_role, &"Sticker")
	settings.font_size = font_size
	label.label_settings = settings


static func sprigs(canvas: Control, middle: Vector2, gap: float, color: Color) -> void:
	for side: int in [-1, 1]:
		var p := middle + Vector2(side * gap, 0)
		canvas.draw_line(p, p + Vector2(side * 24, -2), color, 2, true)
		for i in 3:
			var at := p + Vector2(side * (6 + i * 7), -i)
			var up := -1 if i % 2 == 0 else 1
			var leaf := PackedVector2Array([at, at + Vector2(side, 6 * up),
					at + Vector2(side * 8, 9 * up), at + Vector2(side * 7, 3 * up)])
			canvas.draw_colored_polygon(leaf, color)
