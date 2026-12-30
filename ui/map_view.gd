class_name MapView
extends Control
## One map of a Dungeon (see GLOSSARY.md), drawn from its layout around the player's Character,
## who is always at its centre. The Minimap is one; the Map overlay is another, with its own scale
## and the Explored cells instead of the cells within reach. Both are drawn alike: the floor is one joined
## blue piece, Hatched, with the room the Character is in lighter. The walls are Ink lines on
## ivory paper, or with a Cut edge and a thin Ink rim over play. The Character is an ivory arrow
## along its Facing. The Enemies within Map reach are Red dots, each with an Ink line, shown only
## on floor drawn at full strength. All of it follows the camera, so up on the map is up on the screen.
## The floor and the walls are drawn by children behind this control, each a CanvasGroup (drawn
## whole, so overlapping lines don't add up) with a shader that wobbles it in pencil and, on the
## Minimap, fades it out into the Fog of war by distance from the Character, sparing the room the
## Character is in. The Map overlay draws every Explored cell at `strength`, see-through over play,
## and nothing in its `clear_zone` around the Character.
## The floor and the walls are drawn once for the cells there are, on the Dungeon's ground, and then
## only moved as the Character walks: they are drawn anew when the cells change (see _cells_drawn).

## How much the camera's tilt shortens the screen-down axis of the ground.
const SQUASH := 0.6
## The corners of an Enemy dot's circle.
const DOT_CORNERS := 32
## How far the clear zone's edge fades in, in viewport units: CLEAR_FADE in ui/map_fade.gdshader.
const CLEAR_FADE := 8.0

## Viewport units a metre of ground.
@export var units_a_metre := 6.4
## Draw the cells whose centre is within this many metres of the Character, in a straight line.
@export var reach := 12.0
## Where the floor fades out into the Fog of war, from and to, as fractions of reach.
@export var floor_fade := Vector2(0.85, 1.0)
## The same for the walls, which let go earlier so the last thing to dissolve is the floor.
@export var wall_fade := Vector2(0.79, 0.97)
## How far outside the room the Character is in the Minimap's fade spares, from and to, in metres:
## the room's walls stay whole, and a corridor leaving it fades out over a metre.
@export var room_fade := Vector2(1.0, 2.0)
## How far the pencil's wobble moves the floor's and walls' edges, in viewport units.
@export var wobble := 1.2
## The arrow's length, in viewport units.
@export var arrow_length := 20.0
## The Sticker ink used for the player's arrowhead.
@export var player_mark := &"cut_edge"

## Draw every Explored cell, not only those within reach: the Map overlay.
@export var all_explored := false
## How strongly the floor and the walls are drawn, each as a whole, from 0 to 1: the Map overlay
## draws them see-through, so play shows under it. The marks are always at full strength.
@export_range(0.0, 1.0) var strength := 1.0
## Where neither floor nor wall is drawn, around the Character: a box in viewport units from the
## map's centre, fading in over CLEAR_FADE outside it. Empty for none.
@export var clear_zone := Rect2()

## An Enemy dot's width across, in viewport units, including its Ink line.
@export var dot_width := 13.0
## The Ink line around the arrow and the Enemy dots, in viewport units.
@export var mark_line := 3.0
## How far inside the box an Enemy dot's centre is kept, in viewport units.
@export var dot_inset := 7.0

## The Dungeon whose layout and living Enemies it draws, or null to draw nothing.
var dungeon: Dungeon
var player: Player
var camera: Camera3D
## The Explored cells, and the cells of the room the Character is in (or the corridor), drawn
## lighter: handed by the map HUD.
var explored: Dictionary[Vector2i, bool] = {}
var current: Dictionary[Vector2i, bool] = {}

var _origin := Vector3.ZERO # the Character's ground position this frame
var _axes: Array[Vector3] = [] # the camera's ground axes this frame
var _shown_cells: Array[Vector2i] = [] # the cells the floor and walls are drawn for
var _cells_drawn: Array = [] # what those were drawn from: when one of these changes, they are drawn anew
var _dots := PackedVector2Array() # where the Enemy dots are on the map
var _forward := Vector2.ZERO # where the Character faces on the map
static var _circle: ArrayMesh # a circle 1 across, for every dot of both maps

@onready var _floor: CanvasGroup = $Floor
@onready var _walls: CanvasGroup = $Walls
# What each group holds to draw on (a CanvasGroup's own drawing doesn't show).
@onready var _floor_lines: Node2D = $Floor/Lines
@onready var _wall_lines: Node2D = $Walls/Lines


func _ready() -> void:
	_floor_lines.draw.connect(_draw_floor)
	_wall_lines.draw.connect(_draw_walls)


# Follows the Character: moves what is drawn, and draws only what changed since the last frame.
func _process(_delta: float) -> void:
	if not _ready_to_draw() or not is_visible_in_tree():
		return
	_origin = Vector3(player.global_position.x, 0.0, player.global_position.z)
	_axes = Controls.axes_of(camera)
	for child: CanvasGroup in [_floor, _walls]:
		var material := child.material as ShaderMaterial
		material.set_shader_parameter(&"scroll", to_map(_origin))
		material.set_shader_parameter(&"origin", Vector2(_origin.x, _origin.z))
	_floor_lines.position = size / 2.0 - to_map(_origin)
	_wall_lines.position = _floor_lines.position
	# The room's cells are those of the cell the Character is in, so they need no place of their own here.
	var drawn_from := [dungeon.get_instance_id(), _cell(), explored.size(), size, _axes]
	if drawn_from != _cells_drawn:
		_cells_drawn = drawn_from
		_shown_cells = _cells()
		_pencil(_floor, floor_fade, true)
		_pencil(_walls, wall_fade, false)
		_floor_lines.queue_redraw()
		_wall_lines.queue_redraw()
	_mark()


# Where the marks are now. The map draws itself anew only when one of them moved.
func _mark() -> void:
	var dots := PackedVector2Array()
	for enemy in enemies_shown():
		dots.append((size / 2.0 + to_map(enemy.global_position - _origin)).clamp(
				Vector2.ONE * dot_inset, size - Vector2.ONE * dot_inset))
	var forward := to_map(player.facing)
	if dots != _dots or forward != _forward:
		_dots = dots
		_forward = forward
		queue_redraw()


## Where a ground offset from the Character lands on the map, from its centre: along the camera's
## flattened right and back axes (as Controls.ground_axes() reads them), the back axis squashed.
func to_map(offset: Vector3) -> Vector2:
	var axes := _axes if not _axes.is_empty() else Controls.axes_of(camera)
	return Vector2(offset.dot(axes[0]), offset.dot(axes[1]) * SQUASH) * units_a_metre


func _draw() -> void:
	if not _ready_to_draw():
		return
	var ink := get_theme_color(&"ink", &"Sticker")
	for at in _dots:
		_draw_dot(at, dot_width, ink)
		_draw_dot(at, dot_width - mark_line * 2.0, get_theme_color(&"red", &"Sticker"))
	_draw_arrow(_forward, ink)


# One mesh for every dot: draw_circle() would make the graphics card a new one for each, each frame.
func _draw_dot(at: Vector2, width: float, colour: Color) -> void:
	if _circle == null:
		var corners := PackedVector3Array()
		for i in DOT_CORNERS:
			var corner := Vector2.from_angle(i * TAU / DOT_CORNERS) / 2.0
			corners.append(Vector3(corner.x, corner.y, 0.0))
		var indices := PackedInt32Array()
		for i in range(1, DOT_CORNERS - 1):
			indices.append_array([0, i, i + 1])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = corners
		arrays[Mesh.ARRAY_INDEX] = indices
		_circle = ArrayMesh.new()
		_circle.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	draw_mesh(_circle, null, Transform2D(0.0, Vector2.ONE * width, 0.0, at), colour)


# Gives a child's shader what its wobble and Hatching need and, on the Minimap, where its fade runs:
# the ellipse reach makes on the map, and the room it spares, with the map-to-ground projection to
# find it. Where the map is on the Dungeon changes as the Character walks: _process() gives that.
func _pencil(child: CanvasGroup, fade: Vector2, hatched: bool) -> void:
	var material := child.material as ShaderMaterial
	material.set_shader_parameter(&"centre", size / 2.0)
	material.set_shader_parameter(&"wobble", wobble)
	material.set_shader_parameter(&"hatched", hatched)
	material.set_shader_parameter(&"ink", get_theme_color(&"ink", &"Sticker"))
	material.set_shader_parameter(&"radii", Vector2(1.0, SQUASH) * reach * units_a_metre)
	material.set_shader_parameter(&"fade", fade)
	material.set_shader_parameter(&"radial", not all_explored)
	material.set_shader_parameter(&"strength", strength)
	var middle := size / 2.0 + clear_zone.get_center()
	material.set_shader_parameter(&"clear", Vector4(middle.x, middle.y, clear_zone.size.x / 2.0, clear_zone.size.y / 2.0))
	if not all_explored:
		var room := _current_area()
		material.set_shader_parameter(&"room", Vector4(room.position.x, room.position.y, room.size.x, room.size.y))
		material.set_shader_parameter(&"room_fade", room_fade)
		material.set_shader_parameter(&"right", Vector2(_axes[0].x, _axes[0].z))
		material.set_shader_parameter(&"back", Vector2(_axes[1].x, _axes[1].z))
		material.set_shader_parameter(&"per_unit", Vector2(1.0, 1.0 / SQUASH) / units_a_metre)


# The floor: one joined piece, the current room's cells drawn after the rest in lighter blue.
# The shader Hatches it.
func _draw_floor() -> void:
	if not _ready_to_draw():
		return
	for lighter: bool in [false, true]:
		var corners := PackedVector2Array()
		for cell in _shown_cells:
			if dungeon.layout.is_ground(cell) and current.has(cell) == lighter:
				corners.append_array([_at(cell.x, cell.y), _at(cell.x + 1, cell.y),
						_at(cell.x + 1, cell.y + 1), _at(cell.x, cell.y + 1)])
		_draw_quads(_floor_lines, corners,
				get_theme_color(&"map_room_current" if lighter else &"map_room", &"Sticker"))


# Walls are the sides of each floor cell that meet a wall cell. They draw behind the floor,
# which covers the inner half of each line.
func _draw_walls() -> void:
	if not _ready_to_draw():
		return
	var ink_line := 2.0 * get_theme_constant(&"ink_line", &"Sticker")
	var edge_line := ink_line + get_theme_constant(&"cut_edge", &"Sticker")
	var rim_line := edge_line + ink_line / 2.0
	var walls: Array[PackedVector2Array] = []
	for cell in _shown_cells:
		if not dungeon.layout.is_ground(cell):
			continue
		for side: Vector2i in DungeonLayout.SIDES:
			if dungeon.layout.wall_cells.has(cell + side):
				var a := cell + Vector2i(maxi(side.x, 0), maxi(side.y, 0)) # the side's first corner
				var along := Vector2i(absi(side.y), absi(side.x))
				walls.append(PackedVector2Array([_at(a.x, a.y), _at(a.x + along.x, a.y + along.y)]))
	if all_explored: # The overlay needs a light rim against play. The Minimap already sits on ivory.
		_draw_lines(walls, rim_line, get_theme_color(&"ink", &"Sticker"))
		_draw_lines(walls, edge_line, get_theme_color(&"cut_edge", &"Sticker"))
	_draw_lines(walls, ink_line, get_theme_color(&"ink", &"Sticker"))


func _draw_lines(walls: Array[PackedVector2Array], width: float, colour: Color) -> void:
	var corners := PackedVector2Array()
	for wall in walls:
		var cap := (wall[1] - wall[0]).normalized() * width / 2.0 # capped, so corners join
		var side := cap.orthogonal()
		corners.append_array([wall[0] - cap + side, wall[1] + cap + side, wall[1] + cap - side, wall[0] - cap - side])
	_draw_quads(_wall_lines, corners, colour)


# Draws every four of `corners` as a quad, all in one piece: the graphics card takes a hundred cells as
# easily as one, but not a hundred pieces.
static func _draw_quads(on: CanvasItem, corners: PackedVector2Array, colour: Color) -> void:
	if corners.is_empty():
		return
	var indices := PackedInt32Array()
	for first in range(0, corners.size(), 4):
		indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), indices, corners, [colour])


## The living Enemies whose centre is within reach of the Character, in a straight line: the ones
## it draws.
func enemies_in_reach() -> Array[Enemy]:
	var found: Array[Enemy] = []
	if dungeon == null or player == null:
		return found
	var at := Vector2(player.global_position.x, player.global_position.z)
	for enemy in dungeon.enemies():
		if Vector2(enemy.global_position.x, enemy.global_position.z).distance_to(at) <= reach:
			found.append(enemy)
	return found


## The Enemies it draws a dot for: those within reach that stand on floor drawn at full strength,
## so a dot never shows off the floor, nor on floor fading out.
func enemies_shown() -> Array[Enemy]:
	var shown: Array[Enemy] = []
	var room := _current_area()
	for enemy in enemies_in_reach():
		if floor_strength(Vector2(enemy.global_position.x, enemy.global_position.z), room) == 1.0:
			shown.append(enemy)
	return shown


## How strongly the floor is drawn at a ground point, from 0 to 1, as a share of `strength`: nothing
## off a floor cell, nor in the clear zone or its fade; on the Map overlay, nothing off an Explored
## cell; on the Minimap, the fade of ui/map_fade.gdshader, copied by hand (the larger of the fade at
## reach and the room's). The shader measures reach as an ellipse on the map, which is the same as
## ground distance over reach while `_pencil` hands it `radii` and `per_unit` as they are. Keep the
## two in step. `room` is the ground the current cells cover, for whoever asks for many points.
func floor_strength(point: Vector2, room := _current_area()) -> float:
	var cell := Vector2i(floori(point.x), floori(point.y))
	var from := Vector2(player.global_position.x, player.global_position.z)
	var on_map := to_map(Vector3(point.x - from.x, 0.0, point.y - from.y))
	if not dungeon.layout.is_ground(cell) \
			or (clear_zone.has_area() and clear_zone.grow(CLEAR_FADE).has_point(on_map)):
		return 0.0
	if all_explored:
		return 1.0 if explored.has(cell) else 0.0
	var outside := ((point - room.get_center()).abs() - room.size / 2.0).max(Vector2.ZERO)
	return maxf(1.0 - smoothstep(floor_fade.x, floor_fade.y, point.distance_to(from) / reach),
			1.0 - smoothstep(room_fade.x, room_fade.y, outside.length()))


# The player's arrowhead at the map's centre, pointing along `forward` (right if none), with
# an Ink mark_line outside it.
func _draw_arrow(forward: Vector2, ink: Color) -> void:
	var ahead := forward.normalized() if forward != Vector2.ZERO else Vector2.RIGHT
	var side := ahead.orthogonal()
	var half := arrow_length / 2.0
	var shape := PackedVector2Array([ahead * half, -ahead * half + side * half * 0.8,
			-ahead * half * 0.4, -ahead * half - side * half * 0.8])
	draw_set_transform(size / 2.0)
	draw_colored_polygon(Geometry2D.offset_polygon(shape, mark_line, Geometry2D.JOIN_MITER)[0], ink)
	draw_colored_polygon(shape, get_theme_color(player_mark, &"Sticker"))
	draw_set_transform(Vector2.ZERO)


# A ground point of the layout, on the floor's and the walls' drawing: the Dungeon's own zero is its zero.
func _at(x: int, z: int) -> Vector2:
	return to_map(Vector3(x, 0.0, z))


# The cell the Character is in.
func _cell() -> Vector2i:
	return Vector2i(floori(player.global_position.x), floori(player.global_position.z))


## The cells it draws: every Explored one, or, on the Minimap, the Explored cells and the room the
## Character is in (which the fade spares) within a ring two cells beyond reach of the Character's
## cell, so they hold until the Character enters another. A cell just beyond reach isn't Explored, but
## the fade has all but taken the floor there, so leaving it out shows no step.
## shortcut: a corridor leaving the room beyond reach is cut at its cell's edge, half faded; only
## when the room's far corner is beyond reach (rooms reach 9 by 9). Draw its cells if it shows.
func _cells() -> Array[Vector2i]:
	if all_explored:
		return explored.keys()
	var cells: Array[Vector2i] = []
	var middle := _cell()
	var span := ceili(reach) + 2
	for x in range(middle.x - span, middle.x + span + 1):
		for z in range(middle.y - span, middle.y + span + 1):
			var cell := Vector2i(x, z)
			if (explored.has(cell) or current.has(cell)) \
					and Vector2(cell).distance_to(Vector2(middle)) <= reach + 2.0:
				cells.append(cell)
	return cells


# The ground the current cells cover, in metres: the room or corridor the Character is in. With
# none, an empty rect far off, so it spares nothing.
func _current_area() -> Rect2:
	if current.is_empty():
		return Rect2(Vector2.ONE * 1e9, Vector2.ZERO)
	var low := Vector2i.MAX
	var high := Vector2i.MIN
	for cell in current:
		low = low.min(cell)
		high = high.max(cell)
	return Rect2(Vector2(low), Vector2(high - low + Vector2i.ONE))


# Whether there is a Dungeon, a player and a camera to draw from.
func _ready_to_draw() -> bool:
	return dungeon != null and player != null and camera != null
