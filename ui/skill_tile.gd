class_name SkillTile
extends Button
## One tile in the Skill drawer (see GLOSSARY.md): a hexagon with a Skill's icon above its name,
## or the dark Empty tile, which empties the slot. The Skill already in the slot being changed
## has a check badge. A StyleBox can't be a hexagon, so the tile draws its face, Cut edge, shadow,
## badge and focus outline itself, in the Theme's colours. The Skill page's tiles are flat
## rectangles instead (see `hexagon`).

const EMPTY_ICON := preload("res://assets/kenney/kenney_mobile-controls/Sprites/Icons/Large (2×)/icon_cross.png")
const CHECK_ICON := preload("res://assets/kenney/kenney_mobile-controls/Sprites/Icons/Large (2×)/icon_checkmark.png")
## The check badge's radius, inside its Cut edge.
const BADGE_RADIUS := 12.0
## How much further a hexagon's corner is than its sides, for a band of even width around it.
const CORNER := 2.0 / sqrt(3.0)

## Off for the Skill page's flat tile (`skill_page_tile.tscn`): the Theme's Button styles draw it,
## and its Theme's `chosen` style marks it current instead of the check badge.
@export var hexagon := true

## Whether this tile is the Skill already in the slot being changed.
var current := false
var _empty := false
var _drop := 0.0 # how far the face has dropped onto its shadow while pressed

@onready var _face: Control = $Face
@onready var _icon: TextureRect = $Face/Icon
@onready var _name: Label = $Face/Name


func _ready() -> void:
	button_down.connect(_press.bind(true))
	button_up.connect(_press.bind(false))


## Shows `skill`, or the Empty tile when it is null; `is_current` gives it the check badge.
func show_skill(skill: Skill, is_current: bool) -> void:
	current = is_current
	_empty = skill == null
	_icon.texture = skill.icon if skill else EMPTY_ICON
	_icon.self_modulate = get_theme_color(&"surface" if _empty else &"ink", &"Paper") # icons are white
	_name.text = skill.title if skill else "Empty"
	_name.theme_type_variation = &"CaptionOnDark" if _empty else &"CaptionLabel"
	queue_redraw()


## Shows `support` by its title alone, on a new tile, as the Skill page does; `is_current` marks it
## as the Support in the listed Socket.
func show_support(support: Modifier, is_current: bool) -> void:
	current = is_current
	_name.text = support.title
	queue_redraw()


## Shows `branch` by its title alone, on a new tile, as the Skill page does; `is_current` marks it
## as the Branch chosen in its Fork.
func show_branch(branch: Branch, is_current: bool) -> void:
	current = is_current
	_name.text = branch.title
	queue_redraw()


func _press(down: bool) -> void:
	_drop = get_theme_constant(&"shadow", &"Paper") if down and hexagon else 0.0
	_face.position.y = _drop
	queue_redraw()


func _draw() -> void:
	if not hexagon:
		if current:
			draw_style_box(get_theme_stylebox(&"chosen"), Rect2(Vector2.ZERO, size))
		return
	var white := get_theme_color(&"cut_edge", &"Paper")
	var ink := get_theme_color(&"ink", &"Paper")
	var shadow := get_theme_constant(&"shadow", &"Paper")
	# A pointy-topped hexagon as tall as the tile, less the shadow that hangs below it.
	var radius := (size.y - shadow) / 2.0
	var centre := Vector2(size.x / 2.0, radius + _drop)
	if _drop == 0.0:
		_hexagon(centre + Vector2(0.0, shadow), radius, ink)
	_hexagon(centre, radius, white)
	var fill := get_theme_color(&"surface_dark" if _empty else &"surface", &"Paper")
	_hexagon(centre, radius - get_theme_constant(&"cut_edge", &"Paper") * CORNER, fill)
	if current:
		var at := centre + radius * Vector2.from_angle(-PI / 6.0) # the top-right corner
		draw_circle(at, BADGE_RADIUS + get_theme_constant(&"cut_edge", &"Paper"), white, true, -1.0, true)
		draw_circle(at, BADGE_RADIUS, ink, true, -1.0, true)
		draw_texture_rect(CHECK_ICON, Rect2(at - Vector2.ONE * BADGE_RADIUS * 0.7, Vector2.ONE * BADGE_RADIUS * 1.4), false)
	if has_focus(true):
		# Every focus outline's look, from the Theme's focus style: its rings, bottom first, each
		# as a hexagon. Under Paper: the tile's own focus is empty.
		var focus := get_theme_stylebox(&"focus", &"Paper") as StyleBoxLayers
		for layer in focus.layers:
			var ring := layer as StyleBoxFlat
			var width := ring.border_width_left
			_outline(centre, radius + (ring.expand_margin_left - width / 2.0) * CORNER, ring.border_color, width)


func _corners(centre: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6:
		points.append(centre + radius * Vector2.from_angle(-PI / 2.0 + i * PI / 3.0))
	return points


func _hexagon(centre: Vector2, radius: float, colour: Color) -> void:
	var points := _corners(centre, radius)
	draw_colored_polygon(points, colour)
	points.append(points[0])
	draw_polyline(points, colour, 1.0, true) # a polygon has no antialiasing of its own


func _outline(centre: Vector2, radius: float, colour: Color, width: float) -> void:
	var points := _corners(centre, radius)
	points.append(points[0])
	draw_polyline(points, colour, width, true)
