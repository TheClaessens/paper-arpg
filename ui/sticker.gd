@tool
class_name Sticker
extends Control
## A Sticker (see GLOSSARY.md): the plate behind a piece. Its face is a Theme colour with its light
## band on top and its dark band below, inside a 4-unit Ink line and a 3-unit white Cut edge,
## optionally on a Hatched Ink base, with the lower face Hatched. The pencil shader its scene
## carries (ui/theme/pencil.gdshader) paints all of it and wobbles its edge; this script only hands
## the shader the Theme's colours and sizes. Text and icons are the Sticker's siblings drawn after
## it, never its children, so they stay crisp. The tilt and the wobble are drawn only: the rect,
## and so input, stays upright and unmoved.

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
## How far the wobble moves the edge, in units: 3 on panels, text plates and the Health bar, 7 on
## slots and the Pause and Map buttons (the spec's rule 3).
@export var wobble := 3.0:
	set(value):
		wobble = value
		queue_redraw()
## Degrees, clockwise, about the centre.
@export var tilt := 0.0:
	set(value):
		tilt = value
		queue_redraw()




func _draw() -> void:
	var pencil := material as ShaderMaterial
	assert(pencil != null, "a Sticker is painted by its scene's pencil material: instance ui/sticker.tscn")
	var line := get_theme_constant(&"ink_line", &"Sticker")
	var cut := get_theme_constant(&"cut_edge", &"Sticker")
	var colour := get_theme_color(face, &"Sticker")
	var light := StringName(face + "_light")
	var dark := StringName(face + "_dark")
	var parameters := {
		&"face_size": size, &"corner_radius": corner_radius, &"base": base, &"hatched": hatched,
		&"ink_line": line, &"cut_edge": cut, &"wobble": wobble,
		&"light_band": get_theme_constant(&"light_band", &"Sticker"),
		&"dark_band": get_theme_constant(&"dark_band", &"Sticker"),
		&"face_colour": colour, &"ink": get_theme_color(&"ink", &"Sticker"),
		&"cut_edge_colour": get_theme_color(&"cut_edge", &"Sticker"),
		# A face without a light or dark tone gets bands in its own colour, which don't show.
		&"light_colour": get_theme_color(light, &"Sticker") if has_theme_color(light, &"Sticker") else colour,
		&"dark_colour": get_theme_color(dark, &"Sticker") if has_theme_color(dark, &"Sticker") else colour,
	}
	for parameter: StringName in parameters:
		pencil.set_shader_parameter(parameter, parameters[parameter])
	# One quad over the face, its base and its edges, with room for the wobble to spill out. Its UVs
	# are its own corners, so the shader reads each pixel's place in the Sticker in units.
	var area := Rect2(Vector2.ZERO, size).grow_side(SIDE_BOTTOM, base).grow(line + cut + wobble)
	var corners := PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end,
			Vector2(area.position.x, area.end.y)])
	var centre := size / 2.0
	draw_set_transform_matrix(Transform2D(deg_to_rad(tilt), centre) * Transform2D(0.0, -centre))
	draw_polygon(corners, [Color.WHITE], corners)
