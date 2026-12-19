@tool
class_name Sticker
extends Control
## A Sticker (see GLOSSARY.md): the plate behind a piece. Its face is a Theme colour with its light
## band on top and its dark band below, inside a fine Ink line and an ivory Cut edge,
## optionally on a Hatched Ink base, with the lower face Hatched. The pencil shader its scene
## carries (ui/theme/pencil.gdshader) paints all of it and wobbles its edge; this script only hands
## the shader the Theme's colours and sizes. Text and icons are the Sticker's siblings drawn after
## it, never its children, so they stay crisp. The tilt and the wobble are drawn only: the rect,
## and so input, stays upright and unmoved.

## The face's colour: a colour of the Theme type `face_type`. Its `_light` and `_dark` tones, when
## the Theme has them, make the bands.
@export var face := &"well":
	set(value):
		face = value
		queue_redraw()
## The Theme type `face` is read from: Sticker, or SkillColour for a Skill's colour.
@export var face_type := &"Sticker":
	set(value):
		face_type = value
		queue_redraw()
@export var corner_radius := 18:
	set(value):
		corner_radius = value
		queue_redraw()
## How far the Ink base shows below the face.
@export var base := 0:
	set(value):
		base = value
		queue_redraw()
@export var hatched := false:
	set(value):
		hatched = value
		queue_redraw()
## Punch a row of half circles out of the Cut edge, as on a postage stamp.
@export var perforated := false:
	set(value):
		perforated = value
		queue_redraw()
## How far the wobble moves the edge, in units.
@export var wobble := 0.8:
	set(value):
		wobble = value
		queue_redraw()
## Degrees, clockwise, about the centre.
@export var tilt := 0.0:
	set(value):
		tilt = value
		queue_redraw()
## The face turned 45° into a diamond, its base still straight below it: the main Skill slot.
@export var diamond := false:
	set(value):
		diamond = value
		queue_redraw()
## The face drawn at this share of its size, on its full-size base: a Held Skill slot.
@export var face_scale := 1.0:
	set(value):
		face_scale = value
		queue_redraw()
## With a name, the face is striped all over in the Sticker colours `<stripes>_stripe` on
## `<stripes>`, with no bands or Hatching, and `face` shows only in the wedge.
@export var stripes := &"":
	set(value):
		stripes = value
		queue_redraw()
## The share of the face, from 12 o'clock clockwise, drawn in `face`: the share of a Skill slot's
## Cooldown done.
@export_range(0.0, 1.0) var wedge := 0.0:
	set(value):
		wedge = value
		queue_redraw()
## The Sticker colour of the line around the face and base: Ink, or fainter on an empty slot.
@export var line := &"ink":
	set(value):
		line = value
		queue_redraw()
## Whether the ivory Cut edge is drawn outside the line.
@export var edged := true:
	set(value):
		edged = value
		queue_redraw()
## Degrees the upright sides lean, the top to the right: 12 on the HUD's Health and Experience plates.
@export var slant := 0.0:
	set(value):
		slant = value
		queue_redraw()
## How far in, in units, the left end comes to a point, its two left corners cut off: a Postal tag.
@export var point := 0.0:
	set(value):
		point = value
		queue_redraw()
## How wide an Ink line runs outside the Cut edge, in units: on stationery, where the ivory edge
## alone would vanish.
@export var rim := 0:
	set(value):
		rim = value
		queue_redraw()


func _draw() -> void:
	assert(material is ShaderMaterial, "a Sticker is painted by its scene's pencil: instance ui/sticker.tscn")
	var ink_line := get_theme_constant(&"ink_line", &"Sticker")
	var cut_edge := get_theme_constant(&"cut_edge", &"Sticker") if edged else 0
	var colour := get_theme_color(face, face_type)
	var light := StringName(face + "_light")
	var dark := StringName(face + "_dark")
	# Named as the shader's instance uniforms; some go in pairs (see ui/theme/pencil.gdshader).
	var values := {
		&"face_size": size, &"plate_sizes": Vector3(corner_radius, base, point),
		&"hatched": hatched, &"line_widths": Vector3(ink_line, cut_edge, rim),
		&"band_heights": Vector2(get_theme_constant(&"light_band", &"Sticker"), get_theme_constant(&"dark_band", &"Sticker")),
		&"face_colour": colour, &"ink": get_theme_color(line, &"Sticker"),
		&"cut_edge_colour": get_theme_color(&"cut_edge", &"Sticker"),
		# A face without a light or dark tone gets bands in its own colour, which don't show.
		&"light_colour": get_theme_color(light, face_type) if has_theme_color(light, face_type) else colour,
		&"dark_colour": get_theme_color(dark, face_type) if has_theme_color(dark, face_type) else colour,
		&"diamond": diamond, &"slot": Vector2(face_scale, wedge), &"perforated": perforated,
		# No stripes is a transparent stripe colour.
		&"stripe_colour": get_theme_color(StringName(stripes + "_stripe"), &"Sticker") if stripes else Color.TRANSPARENT,
		&"stripe_ground": get_theme_color(stripes, &"Sticker") if stripes else Color.TRANSPARENT,
		# From the Sticker's place in the scene tree, so it reads the same noise every time it is drawn.
		&"wobbling": Vector3(hash(get_path()) % 512, hash(get_path()) / 512 % 512, wobble),
	}
	# Through the renderer rather than the material, so nothing lands in the shared material or a file.
	# Colours go as plain Vector4s: the renderer would turn a Color into linear light first.
	for value: StringName in values:
		var given: Variant = values[value]
		if given is Color:
			var colour_given := given as Color
			given = Vector4(colour_given.r, colour_given.g, colour_given.b, colour_given.a)
		RenderingServer.canvas_item_set_instance_shader_parameter(get_canvas_item(), value, given)
	# One quad over the face, its base and its edges, with room for the wobble to spill out. Its UVs
	# are its own corners, so the shader reads each pixel's place in the Sticker in units.
	# A diamond's corners reach past the rect: half its side times (√2 - 1).
	var turned := size.x * (sqrt(2.0) - 1.0) / 2.0 if diamond else 0.0
	var area := Rect2(Vector2.ZERO, size).grow_side(SIDE_BOTTOM, base).grow(ink_line + cut_edge + rim + wobble + turned)
	var corners := PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end,
			Vector2(area.position.x, area.end.y)])
	draw_set_transform_matrix(drawn_at())
	draw_polygon(corners, [Color.WHITE], corners)


## Paints the face in `skill`'s Skill colour, in its `tone` ("", "_light" or "_dark"): the
## SkillColour colour named after the Skill's scene, or Indigo for a Skill without one or for null.
func paint_skill(skill: Skill, tone := "") -> void:
	var colour := StringName(skill.scene_file_path.get_file().get_basename()) if skill else &""
	face_type = &"SkillColour" if has_theme_color(colour, &"SkillColour") else &"Sticker"
	face = StringName((colour if face_type == &"SkillColour" else &"indigo") + tone)


## Paints it as the place of `held`, a Support, on a dark ground: `skill`'s Skill colour in its
## `tone`, inked and hatched, or for null an empty place, a faint face and line, unhatched.
func paint_support_place(skill: Skill, held: Modifier, tone := "") -> void:
	if held:
		paint_skill(skill, tone)
		line = &"ink"
		hatched = true
		return
	face_type = &"Sticker"
	face = &"empty_on_dark"
	line = &"empty_on_dark_line"
	hatched = false


## Where the Sticker is drawn in its own rect: tilted and slanted about its centre. A piece drawn
## on it from elsewhere (the HUD's Health fill) uses the same.
func drawn_at() -> Transform2D:
	var centre := size / 2.0
	return Transform2D(deg_to_rad(tilt), Vector2.ONE, deg_to_rad(slant), centre) * Transform2D(0.0, -centre)
