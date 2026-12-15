class_name Quay
extends Node3D
## The harbour is scenery. The Dungeon keeps its tile shapes and builds its own navigation.

const COTTAGE := Rect2(10, 8, 742, 680)
const GATE := Rect2(764, 44, 710, 639)
const SHED := Rect2(1502, 24, 670, 667)

const BOAT := Rect2(40, 62, 471, 400)
const CRATE := Rect2(562, 143, 438, 324)
const GULL := Rect2(1110, 36, 366, 451)
const NET := Rect2(56, 541, 431, 446)
const GRASS := Rect2(512, 522, 501, 457)
const RING := Rect2(1072, 519, 403, 464)

const LIGHTHOUSE := Rect2(36, 3, 472, 552)
const BLUE_HOUSE := Rect2(556, 24, 437, 524)
const POTS := Rect2(1025, 116, 474, 413)
const SKIFF := Rect2(19, 618, 516, 344)
const CABBAGE := Rect2(538, 565, 467, 432)
const FISH := Rect2(1027, 575, 464, 423)

const VIEW := SceneryPrints.VIEW

@export var tiles: GridMap
@export var deck: ShaderMaterial
@export var rail: ShaderMaterial
@export var low_rail: ShaderMaterial

@onready var _water: MeshInstance3D = $Harbour
@onready var _buildings: SceneryPrints = $Buildings
@onready var _postbox: SceneryPrints = $Postbox
@onready var _wharf: SceneryPrints = $Wharf
@onready var _tackle: SceneryPrints = $Tackle


func _ready() -> void:
	# Leave the garden's MeshLibrary and materials untouched, even after changing Levels.
	var library := tiles.mesh_library.duplicate() as MeshLibrary
	for item in library.get_item_list():
		var mesh := library.get_item_mesh(item).duplicate() as Mesh
		var material := deck
		if item == Dungeon.FULL_WALL:
			material = rail
		elif item in [Dungeon.HALF_WALL, Dungeon.CORNER_HALF_WALL]:
			material = low_rail
		mesh.surface_set_material(0, material)
		library.set_item_mesh(item, mesh)
	tiles.mesh_library = library
	# Wait for the Dungeon to lay its tiles.
	_dress.call_deferred()


func _dress() -> void:
	if not is_inside_tree():
		return
	var stairs := tiles.get_used_cells_by_item(Dungeon.STAIRS)
	if stairs.is_empty():
		return
	var centre := tiles.map_to_local(stairs[0])
	_water.position = centre + Vector3.DOWN * 0.38
	var walls := tiles.get_used_cells_by_item(Dungeon.FULL_WALL)
	_buildings.reserve(walls.size() + 1)
	_postbox.reserve(1)
	var reserved := _buildings.frame_exit(tiles, stairs[0], GATE, _postbox)
	walls.append_array(tiles.get_used_cells_by_item(Dungeon.HALF_WALL))
	walls.append_array(tiles.get_used_cells_by_item(Dungeon.CORNER_HALF_WALL))
	# One house or prop and one hanging print per wall, plus three prints on the water.
	_tackle.reserve(walls.size() * 2 + 1)
	_wharf.reserve(walls.size() * 2 + 2)
	for cell in walls:
		if cell not in reserved:
			_dress_rail(cell)
	_harbour(walls)


## Anchor the boats and the light outside the walls. The two nearest corners of this pier
## are the ends of the narrow approach and of the wider quay.
func _harbour(walls: Array[Vector3i]) -> void:
	var south := walls[0]
	var east := walls[0]
	var west := walls[0].x
	for cell in walls:
		west = mini(west, cell.x)
		if cell.z > south.z or (cell.z == south.z and cell.x > south.x):
			south = cell
		if cell.x > east.x or (cell.x == east.x and cell.z > east.z):
			east = cell
	var tower := Vector3(west - 1.35, -0.4, south.z - 0.08)
	var boat := tiles.map_to_local(south) + Vector3(-1.75, -0.4, 1.71)
	var skiff := tiles.map_to_local(east) + Vector3(1.53, -0.4, -3.2)
	_wharf.place(LIGHTHOUSE, tower, VIEW + Vector3.UP * 0.3, 1.97)
	_tackle.place(BOAT, boat, VIEW + Vector3.UP * 0.6, 1.63)
	_wharf.place(SKIFF, skiff, VIEW + Vector3.UP * 0.6, 1.21)
	_water.set_instance_shader_parameter(&"tower", tower)
	_water.set_instance_shader_parameter(&"boat", boat)
	_water.set_instance_shader_parameter(&"skiff", skiff)


## Along a straight rail x + z advances by one per cell. A house every third cell lets
## three different facades alternate over nine cells. The smaller props have their own spacing.
func _dress_rail(cell: Vector3i) -> void:
	var full := tiles.get_cell_item(cell) == Dungeon.FULL_WALL
	var centre := tiles.map_to_local(cell)
	var along := cell.x + cell.z
	var front := SceneryPrints.wall_front(tiles, cell, 3) if full else Vector3.ZERO
	if front != Vector3.ZERO:
		var base := centre + Vector3.UP * 0.61
		match posmod(along, 9) / 3:
			0:
				_wharf.place(BLUE_HOUSE, base, front + VIEW * 0.19, 2.52)
			1:
				_buildings.place(COTTAGE, base, front + VIEW * 0.17, 2.36)
			2:
				_buildings.place(SHED, base, front + VIEW * 0.18, 1.94)
	else:
		var cap := centre + Vector3.UP * (0.65 if full else 0.32) + VIEW * 0.28
		_on_cap(cap, along, full)
	_hang(cell, centre, along)


func _on_cap(cap: Vector3, along: int, full: bool) -> void:
	var size := 1.0 if full else 0.66
	match posmod(along, 10):
		0:
			_tackle.place(GULL, cap, VIEW, size)
		1, 8:
			_tackle.place(GRASS, cap, VIEW + Vector3.UP * 0.55, size)
		3:
			_tackle.place(CRATE, cap, VIEW + Vector3.UP * 0.35, size * 0.71)
		4, 9:
			_wharf.place(CABBAGE, cap, VIEW + Vector3.UP * 0.55, size * 0.89)
		6:
			_wharf.place(POTS, cap, VIEW + Vector3.UP * 0.4, size * 0.84)


func _hang(cell: Vector3i, centre: Vector3, along: int) -> void:
	var step := SceneryPrints.exposed_side(tiles, cell)
	if step == Vector3i.ZERO:
		return
	var outside := tiles.get_cell_item(cell + step) == GridMap.INVALID_CELL_ITEM
	var foot := centre + Vector3(step) * 0.61 + Vector3.UP * (-0.23 if outside else 0.02)
	var normal := Vector3(step) + Vector3.UP * 0.12
	match posmod(along + step.z * 3, 9):
		1, 5:
			_tackle.place(NET, foot, normal, 0.61 if outside else 0.72)
		7:
			_wharf.place(FISH, foot, normal, 0.59 if outside else 0.67)
		3:
			_tackle.place(RING, foot, normal, 0.60 if outside else 0.69)
