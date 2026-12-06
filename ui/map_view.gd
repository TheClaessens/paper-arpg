class_name MapView
extends Control
## One map of a Dungeon (see GLOSSARY.md), drawn from its layout around the player's Character,
## who is always at its centre. The Minimap is one; the Map overlay is another, with its own
## scale and the Explored cells instead of the cells within reach. On the Minimap the floor is one
## joined Surface-dark piece, the walls are the Cut edge along the floor's sides that meet a wall
## cell, each with the Ink shadow below, and the Character is an
## arrow along its Facing. All of it follows the camera, so up on the map is up on the screen.
## The floor and the walls are drawn by two children behind this control, each with a shader that
## fades it out into the Fog of war (the Enemies and the arrow stay as they are).

## How much the camera's tilt shortens the screen-down axis of the ground.
const SQUASH := 0.6

## Viewport units a metre of ground.
@export var units_a_metre := 8.8
## Draw the cells whose centre is within this many metres of the Character, in a straight line.
@export var reach := 12.0
## Where the floor fades out into the Fog of war, from and to, as fractions of reach.
@export var floor_fade := Vector2(0.85, 1.0)
## The same for the walls, which let go earlier so the last thing to dissolve is the dark floor.
@export var wall_fade := Vector2(0.79, 0.97)
## The arrow's length, in viewport units.
@export var arrow_length := 14.0

## Draw every Explored cell, not only those within reach: the Map overlay. Its floor is Ink at 14%
## under the strong cells only, and the walls of the other cells are half strength.
@export var all_explored := false

## An Enemy dot's width across, in viewport units, without its 2-unit Ink edge.
@export var dot_width := 8.0
## How far inside the box an Enemy dot's centre is kept, in viewport units.
@export var dot_inset := 7.0

## The Dungeon's layout, or null to draw nothing.
var layout: DungeonLayout
## The Dungeon, whose living Enemies it draws, or null for none.
var dungeon: Dungeon
var player: Player
var camera: Camera3D
## The Explored cells, and the ones among them at full strength: handed by the map HUD, for
## `all_explored`.
var explored: Dictionary[Vector2i, bool] = {}
var strong: Dictionary[Vector2i, bool] = {}

var _origin := Vector3.ZERO # the Character's ground position while drawing

@onready var _floor: Control = $Floor
@onready var _walls: Control = $Walls


func _ready() -> void:
	_floor.draw.connect(_draw_floor)
	_walls.draw.connect(_draw_walls)


func _process(_delta: float) -> void:
	if layout and is_visible_in_tree():
		queue_redraw()


## Where a ground offset from the Character lands on the map, from its centre: along the camera's
## flattened right and back axes (as Controls.ground_axes() reads them), the back axis squashed.
func to_map(offset: Vector3) -> Vector2:
	var view := camera.global_basis
	var right := Vector3(view.x.x, 0.0, view.x.z).normalized()
	var back := Vector3(view.z.x, 0.0, view.z.z).normalized()
	return Vector2(offset.dot(right), offset.dot(back) * SQUASH) * units_a_metre


func _draw() -> void:
	if layout == null or player == null or camera == null:
		return
	_origin = Vector3(player.global_position.x, 0.0, player.global_position.z)
	_fade(_floor, floor_fade)
	_fade(_walls, wall_fade)
	_floor.queue_redraw()
	_walls.queue_redraw()
	var ink := get_theme_color(&"ink", &"Paper")
	for enemy in enemies_in_reach():
		var at := (size / 2.0 + to_map(enemy.global_position - _origin)).clamp(
				Vector2.ONE * dot_inset, size - Vector2.ONE * dot_inset)
		draw_circle(at, dot_width / 2.0 + 2.0, ink)
		draw_circle(at, dot_width / 2.0, get_theme_color(&"red", &"Paper"))
	_draw_arrow(ink, get_theme_color(&"cut_edge", &"Paper"))


# Gives a child's shader the ellipse reach makes on the map, and where its fade runs.
func _fade(child: Control, fade: Vector2) -> void:
	var material := child.material as ShaderMaterial
	material.set_shader_parameter(&"centre", size / 2.0)
	material.set_shader_parameter(&"radii", Vector2(1.0, SQUASH) * reach * units_a_metre)
	material.set_shader_parameter(&"fade", fade)


# The floor: one joined piece, each cell's Ink shadow first.
func _draw_floor() -> void:
	if layout == null or player == null or camera == null:
		return
	var shadow := Vector2(0.0, get_theme_constant(&"shadow", &"Paper"))
	var floors: Array[PackedVector2Array] = []
	for cell in _cells():
		if _is_ground(cell) and (not all_explored or strong.has(cell)):
			floors.append(PackedVector2Array([_at(cell.x, cell.y), _at(cell.x + 1, cell.y),
					_at(cell.x + 1, cell.y + 1), _at(cell.x, cell.y + 1)]))
	if all_explored:
		var ink := get_theme_color(&"ink", &"Paper")
		for piece in floors:
			_floor.draw_colored_polygon(piece, Color(ink, 0.14))
		return
	for piece in floors:
		_floor.draw_colored_polygon(_moved(piece, shadow), get_theme_color(&"ink", &"Paper"))
	for piece in floors:
		_floor.draw_colored_polygon(piece, get_theme_color(&"surface_dark", &"Paper"))


# The walls: each side of a floor cell that meets a wall cell, every shadow first.
func _draw_walls() -> void:
	if layout == null or player == null or camera == null:
		return
	var shadow := Vector2(0.0, get_theme_constant(&"shadow", &"Paper"))
	var edge := float(get_theme_constant(&"cut_edge", &"Paper"))
	var walls: Array[PackedVector2Array] = []
	var strengths: Array[float] = []
	for cell in _cells():
		if not _is_ground(cell):
			continue
		for side: Vector2i in DungeonLayout.SIDES:
			if layout.wall_cells.has(cell + side):
				var a := cell + Vector2i(maxi(side.x, 0), maxi(side.y, 0)) # the side's first corner
				var along := Vector2i(absi(side.y), absi(side.x))
				var from := _at(a.x, a.y)
				var to := _at(a.x + along.x, a.y + along.y)
				var cap := (to - from).normalized() * edge / 2.0
				walls.append(PackedVector2Array([from - cap, to + cap])) # capped, so corners join
				strengths.append(1.0 if strong.has(cell) or not all_explored else 0.5)
	var ink := get_theme_color(&"ink", &"Paper")
	var white := get_theme_color(&"cut_edge", &"Paper")
	for i in walls.size():
		_walls.draw_line(walls[i][0] + shadow, walls[i][1] + shadow, Color(ink, strengths[i]), edge)
	for i in walls.size():
		_walls.draw_line(walls[i][0], walls[i][1], Color(white, strengths[i]), edge)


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


func _moved(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var moved := PackedVector2Array()
	for point in points:
		moved.append(point + by)
	return moved


## The player's arrowhead along its Facing, with a 2-unit Ink edge outside the white.
func _draw_arrow(ink: Color, white: Color) -> void:
	var forward := to_map(player.facing).normalized()
	if forward == Vector2.ZERO:
		forward = Vector2.RIGHT
	var side := forward.orthogonal()
	var half := arrow_length / 2.0
	var shape := PackedVector2Array([forward * half, -forward * half + side * half * 0.8,
			-forward * half * 0.4, -forward * half - side * half * 0.8])
	var centre := size / 2.0
	var outer := PackedVector2Array()
	for point in shape:
		outer.append(centre + point * (arrow_length + 4.0) / arrow_length)
	draw_colored_polygon(outer, ink)
	draw_colored_polygon(_moved(shape, centre), white)


# A ground point of the layout, on the map.
func _at(x: int, z: int) -> Vector2:
	return size / 2.0 + to_map(Vector3(x, 0.0, z) - _origin)


## The cells it draws: every Explored one, or the cells whose centre is within reach of the
## Character and the ring of cells around them, so the fade's shader is what cuts the map at
## reach, not a cell's edge.
func _cells() -> Array[Vector2i]:
	if all_explored:
		return explored.keys()
	var cells: Array[Vector2i] = []
	var middle := Vector2i(floori(_origin.x), floori(_origin.z))
	var span := ceili(reach) + 1
	for x in range(middle.x - span, middle.x + span + 1):
		for z in range(middle.y - span, middle.y + span + 1):
			var cell := Vector2i(x, z)
			if Vector2(x + 0.5, z + 0.5).distance_to(Vector2(_origin.x, _origin.z)) <= reach + 1.0:
				cells.append(cell)
	return cells


func _is_ground(cell: Vector2i) -> bool:
	return layout.floor_cells.has(cell) or cell == layout.stairs
