@tool
class_name Sticker
extends Control
## A Sticker (see GLOSSARY.md): the plate behind a piece, drawn flat for now. Its face is a Theme
## colour with its light band on top and its dark band below, inside a 4-unit Ink line and a
## 3-unit white Cut edge, optionally on an Ink base, with the lower face Hatched. Text and icons
## are the Sticker's siblings drawn after it, never its children, so they stay crisp when the
## pencil comes (.scratch/ui-overhaul/spec.md, "The pencil technique"): this file is the one
## place a Sticker is drawn. The tilt is drawn only: the rect, and so input, stays upright.

## Hatching stripes: 2 wide, 6 apart, at -58° (the spec's CSS angle), Ink at 32%.
const HATCH_WIDTH := 2.0
const HATCH_STEP := 6.0
const HATCH_ACROSS := Vector2(-0.848, -0.530) # from one stripe to the next
const HATCH_ALPHA := 0.32
## The hatched part of the face lies below a line from 68% of its height on the left to 52% on
## the right.
const HATCH_LEFT := 0.68
const HATCH_RIGHT := 0.52
const CORNER_POINTS := 8 # points along each rounded corner of the hatching's outline

## The face's colour: a colour of the Theme's Sticker type. Its `_light` and `_dark` tones, when
## the Theme has them, make the bands.
@export var face := &"well":
	set(value):
		face = value
		queue_redraw()
@export var corner_radius := 18:
	set(value):
		corner_radius = value
		queue_redraw()
## How far the Ink base shows below the face: 0, 7 under a small slot, 10 under a menu button.
@export var base := 0:
	set(value):
		base = value
		queue_redraw()
@export var hatched := false:
	set(value):
		hatched = value
		queue_redraw()
## Degrees, clockwise, about the centre.
@export var tilt := 0.0:
	set(value):
		tilt = value
		queue_redraw()


func _draw() -> void:
	var centre := size / 2.0
	draw_set_transform_matrix(Transform2D(deg_to_rad(tilt), centre) * Transform2D(0.0, -centre))
	var ink := get_theme_color(&"ink", &"Sticker")
	var line := get_theme_constant(&"ink_line", &"Sticker")
	var edge := line + get_theme_constant(&"cut_edge", &"Sticker")
	var rect := Rect2(Vector2.ZERO, size)
	var with_base := rect.grow_side(SIDE_BOTTOM, base)
	_plate(with_base.grow(edge), corner_radius + edge, get_theme_color(&"cut_edge", &"Sticker"))
	_plate(with_base.grow(line), corner_radius + line, ink)
	var face_box := _box(get_theme_color(face, &"Sticker"), corner_radius)
	var dark := StringName(face + "_dark")
	if has_theme_color(dark, &"Sticker"):
		face_box.border_width_bottom = get_theme_constant(&"dark_band", &"Sticker")
		face_box.border_color = get_theme_color(dark, &"Sticker")
	draw_style_box(face_box, rect)
	var light := StringName(face + "_light")
	if has_theme_color(light, &"Sticker"):
		var band := _box(get_theme_color(light, &"Sticker"), corner_radius)
		band.draw_center = false
		band.border_width_top = get_theme_constant(&"light_band", &"Sticker")
		band.border_color = band.bg_color
		draw_style_box(band, rect)
	if hatched:
		_hatch(rect, Color(ink, HATCH_ALPHA))


func _plate(rect: Rect2, radius: int, colour: Color) -> void:
	draw_style_box(_box(colour, radius), rect)


func _box(colour: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(radius)
	box.corner_detail = 16
	return box


# Stripes over the face below the slanted line, clipped to the face's rounded outline.
func _hatch(rect: Rect2, colour: Color) -> void:
	var below := PackedVector2Array([Vector2(0.0, rect.size.y * HATCH_LEFT),
			Vector2(rect.size.x, rect.size.y * HATCH_RIGHT), rect.size, Vector2(0.0, rect.size.y)])
	for area in Geometry2D.intersect_polygons(_outline(rect, corner_radius), below):
		var along := HATCH_ACROSS.orthogonal()
		var reach := rect.size.length()
		var steps := int(reach / HATCH_STEP)
		for i in range(-steps, steps + 1):
			var at := rect.get_center() + HATCH_ACROSS * HATCH_STEP * i
			var stripe := PackedVector2Array([at - along * reach, at + along * reach])
			for piece in Geometry2D.intersect_polyline_with_polygon(stripe, area):
				draw_line(piece[0], piece[1], colour, HATCH_WIDTH)


# The face's outline as a polygon: `rect` with its corners rounded by `radius`.
func _outline(rect: Rect2, radius: float) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var points := PackedVector2Array()
	var corners: Array[Vector2] = [rect.end - Vector2(r, r), Vector2(rect.position.x + r, rect.end.y - r),
			rect.position + Vector2(r, r), Vector2(rect.end.x - r, rect.position.y + r)]
	for corner in corners.size():
		for i in CORNER_POINTS + 1:
			var angle := PI / 2.0 * (corner + float(i) / CORNER_POINTS)
			points.append(corners[corner] + Vector2.from_angle(angle) * r)
	return points
