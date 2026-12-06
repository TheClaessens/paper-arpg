class_name MapView
extends Control
## One map of a Dungeon (see GLOSSARY.md), drawn from its layout around the player's Character,
## who is always at its centre. The Minimap is one; the Map overlay is another, with its own
## scale and the Explored cells instead of the cells within reach. On the Minimap the floor is one
## joined Surface-dark piece, the walls are the Cut edge along the floor's sides that meet a wall
## cell, each with the Ink shadow below, and the Character is an
## arrow along its Facing. All of it follows the camera, so up on the map is up on the screen.
## The floor and the walls are drawn by children behind this control, each a CanvasGroup (drawn
## whole, so overlapping lines don't add up) with a shader that fades it out into the Fog of war
## (the Enemies and the arrow stay as they are). The Minimap fades by distance from the Character;
## the overlay fades by distance from the exits, read from `fog`.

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
## The overlay's fade at an exit: how far from the exit the Explored ground fades out, in metres.
@export var exit_fade := 3.0
## Where no wall line is drawn, around the Character and its Health bar: a box in viewport units,
## from the map's centre. Empty for none.
@export var clear_zone := Rect2()
## The arrow's length, in viewport units.
@export var arrow_length := 14.0

## Draw every Explored cell, not only those within reach: the Map overlay. Its floor is Ink at 14%
## under the strong cells only, and the walls of the other cells are half strength.
@export var all_explored := false

## An Enemy dot's width across, in viewport units, including its 2-unit Ink edge.
@export var dot_width := 8.0
## How far inside the box an Enemy dot's centre is kept, in viewport units.
@export var dot_inset := 7.0

## The Dungeon whose layout and living Enemies it draws, or null to draw nothing.
var dungeon: Dungeon
var player: Player
var camera: Camera3D
## The Explored cells, and the ones among them at full strength: handed by the map HUD, for
## `all_explored`.
var explored: Dictionary[Vector2i, bool] = {}
var strong: Dictionary[Vector2i, bool] = {}

var _origin := Vector3.ZERO # the Character's ground position while drawing
var _axes: Array[Vector3] = [] # the camera's ground axes for this frame's drawing
var _frame_cells: Array[Vector2i] = [] # the cells drawn this frame
var _fog: ImageTexture # per cell, 0 at an exit rising to 1 `exit_fade` metres away
var _fog_cells := Rect2i() # the cells `_fog` covers, one texel each

@onready var _floor: CanvasGroup = $Floor
@onready var _walls: CanvasGroup = $Walls
@onready var _weak_walls: CanvasGroup = $WeakWalls # the walls at half strength, as a whole
# What each group holds to draw on (a CanvasGroup's own drawing doesn't show).
@onready var _floor_lines: Control = $Floor/Lines
@onready var _wall_lines: Control = $Walls/Lines
@onready var _weak_lines: Control = $WeakWalls/Lines


func _ready() -> void:
	_floor_lines.draw.connect(_draw_floor)
	_wall_lines.draw.connect(_draw_walls.bind(_wall_lines, false))
	_weak_lines.draw.connect(_draw_walls.bind(_weak_lines, true))
	resized.connect(_fit_lines)
	_fit_lines()


# A CanvasGroup is as big as its children's rects: the drawing Controls are as big as the map.
func _fit_lines() -> void:
	for lines: Control in [_floor_lines, _wall_lines, _weak_lines]:
		lines.size = size


func _process(_delta: float) -> void:
	if dungeon and is_visible_in_tree():
		queue_redraw()


## Where a ground offset from the Character lands on the map, from its centre: along the camera's
## flattened right and back axes (as Controls.ground_axes() reads them), the back axis squashed.
func to_map(offset: Vector3) -> Vector2:
	var axes := _axes if not _axes.is_empty() else ground_axes() # this frame's, while drawing
	return Vector2(offset.dot(axes[0]), offset.dot(axes[1]) * SQUASH) * units_a_metre


## The camera's right and back axes flattened onto the ground, as Controls.ground_axes() reads them.
func ground_axes() -> Array[Vector3]:
	return Controls.axes_of(camera)


func _draw() -> void:
	if not _ready_to_draw():
		return
	_origin = Vector3(player.global_position.x, 0.0, player.global_position.z)
	_axes = ground_axes()
	_frame_cells = _cells()
	_fade(_floor, floor_fade, Rect2(), 1.0)
	_fade(_walls, wall_fade, clear_zone, 1.0)
	_fade(_weak_walls, wall_fade, clear_zone, 0.5)
	_floor_lines.queue_redraw()
	_wall_lines.queue_redraw()
	_weak_lines.queue_redraw()
	var ink := get_theme_color(&"ink", &"Paper")
	for enemy in enemies_in_reach():
		var at := (size / 2.0 + to_map(enemy.global_position - _origin)).clamp(
				Vector2.ONE * dot_inset, size - Vector2.ONE * dot_inset)
		draw_circle(at, dot_width / 2.0, ink)
		draw_circle(at, dot_width / 2.0 - 2.0, get_theme_color(&"red", &"Paper"))
	_draw_arrow(ink, get_theme_color(&"cut_edge", &"Paper"))


# Gives a child's shader where its fade runs: the ellipse reach makes on the map, or, on the
# overlay, the ground-to-map projection to read `fog` with. `clear` is the box
# where it draws nothing; `strength` is how see-through it all is.
func _fade(child: CanvasGroup, fade: Vector2, clear: Rect2, strength: float) -> void:
	var material := child.material as ShaderMaterial
	var right := Vector2(_axes[0].x, _axes[0].z)
	var back := Vector2(_axes[1].x, _axes[1].z)
	material.set_shader_parameter(&"centre", size / 2.0)
	material.set_shader_parameter(&"radii", Vector2(1.0, SQUASH) * reach * units_a_metre)
	material.set_shader_parameter(&"fade", fade)
	material.set_shader_parameter(&"radial", not all_explored)
	var middle := size / 2.0 + clear.get_center()
	material.set_shader_parameter(&"clear", Vector4(middle.x, middle.y, clear.size.x / 2.0, clear.size.y / 2.0))
	material.set_shader_parameter(&"strength", strength)
	if all_explored and _fog:
		material.set_shader_parameter(&"fog", _fog)
		material.set_shader_parameter(&"fog_cells", Vector4(_fog_cells.position.x, _fog_cells.position.y, _fog_cells.size.x, _fog_cells.size.y))
		material.set_shader_parameter(&"right", right)
		material.set_shader_parameter(&"back", back)
		material.set_shader_parameter(&"per_unit", Vector2(1.0, 1.0 / SQUASH) / units_a_metre)
		material.set_shader_parameter(&"origin", Vector2(_origin.x, _origin.z))


## The exits of the Explored ground: the floor cells not Explored that touch Explored ground. A
## wall is no exit.
func exits() -> Array[Vector2i]:
	var found: Dictionary[Vector2i, bool] = {}
	for cell in explored:
		if dungeon.layout.is_ground(cell):
			for side: Vector2i in DungeonLayout.SIDES:
				if dungeon.layout.is_ground(cell + side) and not explored.has(cell + side):
					found[cell + side] = true
	return found.keys()


## Builds `fog`, the overlay's fade: one texel per cell, 0 at an exit and rising linearly to 1
## `exit_fade` metres away (from the Explored edge, half a cell nearer than the exit's centre), the
## texture's linear filter keeping it smooth. Called by the map HUD when the Explored cells change.
func build_fog() -> void:
	if explored.is_empty() or dungeon == null:
		return
	var reach_cells := ceili(exit_fade) + 1
	var low := Vector2i.MAX
	var high := Vector2i.MIN
	for cell in explored:
		low = low.min(cell)
		high = high.max(cell)
	var pad := reach_cells + 1 # an exit is one cell beyond the Explored ones, its fade `reach_cells` more
	_fog_cells = Rect2i(low - Vector2i.ONE * pad, high - low + Vector2i.ONE * (2 * pad + 1))
	var image := Image.create_empty(_fog_cells.size.x, _fog_cells.size.y, false, Image.FORMAT_R8)
	image.fill(Color.WHITE)
	for exit in exits():
		for x in range(-reach_cells, reach_cells + 1):
			for z in range(-reach_cells, reach_cells + 1):
				var at := exit + Vector2i(x, z) - _fog_cells.position
				var value := clampf((Vector2(x, z).length() - 0.5) / exit_fade, 0.0, 1.0)
				image.set_pixelv(at, Color(minf(value, image.get_pixelv(at).r), 0.0, 0.0))
	_fog = ImageTexture.create_from_image(image)


# The floor: one joined piece, each cell's Ink shadow first.
func _draw_floor() -> void:
	if not _ready_to_draw():
		return
	var shadow := Vector2(0.0, get_theme_constant(&"shadow", &"Paper"))
	var floors: Array[PackedVector2Array] = []
	for cell in _frame_cells:
		if dungeon.layout.is_ground(cell) and (not all_explored or strong.has(cell)):
			floors.append(PackedVector2Array([_at(cell.x, cell.y), _at(cell.x + 1, cell.y),
					_at(cell.x + 1, cell.y + 1), _at(cell.x, cell.y + 1)]))
	if all_explored:
		var ink := get_theme_color(&"ink", &"Paper")
		for piece in floors:
			_floor_lines.draw_colored_polygon(piece, Color(ink, 0.14))
		return
	for piece in floors:
		_floor_lines.draw_colored_polygon(_moved(piece, shadow), get_theme_color(&"ink", &"Paper"))
	for piece in floors:
		_floor_lines.draw_colored_polygon(piece, get_theme_color(&"surface_dark", &"Paper"))


# The walls: each side of a floor cell that meets a wall cell, every shadow first. The overlay's
# walls are Surface, the Minimap's the Cut edge; `weak` draws the ones at half strength, into the
# group that is half see-through as a whole.
func _draw_walls(target: Control, weak: bool) -> void:
	if not _ready_to_draw() or (weak and not all_explored): # the Minimap has no weak walls
		return
	var shadow := Vector2(0.0, get_theme_constant(&"shadow", &"Paper"))
	var edge := float(get_theme_constant(&"cut_edge", &"Paper"))
	var walls: Array[PackedVector2Array] = []
	for cell in _frame_cells:
		if not dungeon.layout.is_ground(cell) or (all_explored and strong.has(cell) == weak):
			continue
		for side: Vector2i in DungeonLayout.SIDES:
			if dungeon.layout.wall_cells.has(cell + side):
				var a := cell + Vector2i(maxi(side.x, 0), maxi(side.y, 0)) # the side's first corner
				var along := Vector2i(absi(side.y), absi(side.x))
				var from := _at(a.x, a.y)
				var to := _at(a.x + along.x, a.y + along.y)
				var cap := (to - from).normalized() * edge / 2.0
				walls.append(PackedVector2Array([from - cap, to + cap])) # capped, so corners join
	var ink := get_theme_color(&"ink", &"Paper")
	var line := get_theme_color(&"surface" if all_explored else &"cut_edge", &"Paper")
	for wall in walls:
		target.draw_line(wall[0] + shadow, wall[1] + shadow, ink, edge)
	for wall in walls:
		target.draw_line(wall[0], wall[1], line, edge)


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
	var edge := Geometry2D.offset_polygon(shape, 2.0, Geometry2D.JOIN_MITER)[0]
	draw_colored_polygon(_moved(edge, centre), ink)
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


# Whether there is a Dungeon, a player and a camera to draw from.
func _ready_to_draw() -> bool:
	return dungeon != null and player != null and camera != null
