class_name Garden
extends Node3D
## Printed scenery for the Dungeon and the sandbox. The prints have no collisions.
## The two sheets each draw as one MultiMesh. Each print carries its own crop and placement.

const WINDOW := Rect2(25, 34, 740, 640)
const ARCH := Rect2(790, 28, 744, 642)
const POSTBOX := Rect2(1620, 60, 420, 618)
const GARDEN_SIZE := Vector2(1536, 1024)
# The six square panels on garden.png. Vines hang over stone. Flowers grow on top.
const VINES: Array[int] = [0, 3, 5]
const FLOWERS: Array[int] = [1, 2, 4]
const ABBEY_SIZE := Vector2(2172, 724)
const VIEW := Vector3(0.707107, 0.0, 0.707107)

@export var tiles: GridMap

@onready var _canopy: MeshInstance3D = $Canopy
@onready var _plants: MultiMesh = ($Plants as MultiMeshInstance3D).multimesh
@onready var _abbey: MultiMesh = ($Abbey as MultiMeshInstance3D).multimesh


func _ready() -> void:
	# A Dungeon sets its tiles in its own _ready, after ours.
	_plant.call_deferred()


func _plant() -> void:
	if not is_inside_tree():
		return
	var cells := tiles.get_used_cells()
	if cells.is_empty():
		return
	var bounds := Rect2i(Vector2i(cells[0].x, cells[0].z), Vector2i.ONE)
	for cell in cells:
		bounds = bounds.expand(Vector2i(cell.x, cell.z))
	_canopy.position = Vector3(bounds.get_center().x, -1.2, bounds.get_center().y)
	_canopy.scale = Vector3(bounds.size.x + 40, 1.0, bounds.size.y + 40)

	var walls := tiles.get_used_cells_by_item(Dungeon.FULL_WALL)
	var stairs := tiles.get_used_cells_by_item(Dungeon.STAIRS)
	var cracks := tiles.get_used_cells_by_item(Dungeon.CRACKED_FLOOR)
	# Reserve space once. Only full walls can have windows. The stairs have two prints.
	_abbey.instance_count = walls.size() + stairs.size() * 2
	walls.append_array(tiles.get_used_cells_by_item(Dungeon.HALF_WALL))
	walls.append_array(tiles.get_used_cells_by_item(Dungeon.CORNER_HALF_WALL))
	_plants.instance_count = walls.size() * 2 + cracks.size()

	var plant_count := 0
	var ruin_count := 0
	var reserved: Array[Vector3i] = []
	for cell in stairs:
		var toward := -tiles.get_basis_with_orthogonal_index(tiles.get_cell_item_orientation(cell)).z
		_exit(ruin_count, tiles.map_to_local(cell), toward)
		ruin_count += 2
		# Keep flowers off the arch and the postbox to its left.
		var back := cell + Vector3i(toward)
		var left := Vector3i(Vector3.UP.cross(toward))
		reserved.append_array([back, back + left, back - left])
	for cell in walls:
		if cell in reserved:
			continue
		var centre := tiles.map_to_local(cell)
		var full := tiles.get_cell_item(cell) == Dungeon.FULL_WALL
		var front := _window_front(cell) if full else Vector3.ZERO
		if front != Vector3.ZERO:
			_print(_abbey, ruin_count, WINDOW, ABBEY_SIZE, centre + Vector3.UP * 0.53, front, 2.15)
			ruin_count += 1
		plant_count += _plants_on_wall(plant_count, cell, centre, full)
	for cell in cracks:
		if hash(cell) % 3 == 0:
			# A small fern grows from the seam beside a chipped tile.
			var sprig := tiles.map_to_local(cell) + Vector3(0.5, 0.0, 0.5)
			_print(_plants, plant_count, _crop(4), GARDEN_SIZE, sprig, VIEW, 0.18 + 0.02 * (hash(cell) % 5))
			plant_count += 1
	_plants.visible_instance_count = plant_count
	_abbey.visible_instance_count = ruin_count


## Flowers sit on the cap. A second, almost vertical print can hang over an exposed face.
## Use the cell coordinates so a garden always grows back the same without any random draws.
func _plants_on_wall(index: int, cell: Vector3i, centre: Vector3, full: bool) -> int:
	var sample := hash(cell)
	var planted := 0
	var top := 0.68 if full else 0.34
	var size := (1.35 if full else 0.8) * (0.8 + (sample % 9) * 0.055)
	if sample % 5 > 1:
		var patch := FLOWERS[(sample >> 8) % FLOWERS.size()]
		var offset := 0.18 + 0.05 * ((sample >> 4) % 8)
		var base := centre + Vector3.UP * (top - 0.095) + VIEW * offset
		_print(_plants, index, _crop(patch), GARDEN_SIZE, base, VIEW + Vector3.UP * 0.85, size)
		planted += 1
	if (sample >> 12) % 3 == 0:
		return planted
	for step: Vector3i in [Vector3i.RIGHT, Vector3i.BACK]:
		var neighbor := tiles.get_cell_item(cell + step)
		if neighbor not in [GridMap.INVALID_CELL_ITEM, Dungeon.FLOOR, Dungeon.CRACKED_FLOOR]:
			continue
		var front := Vector3(step)
		var patch := VINES[(sample >> 16) % VINES.size()]
		var foot := centre + front * 0.65 + Vector3.UP * (top * 0.03)
		_print(_plants, index + planted, _crop(patch), GARDEN_SIZE, foot, front + Vector3.UP * 0.11, size)
		planted += 1
		break
	return planted


static func _crop(panel: int) -> Rect2:
	return Rect2((panel % 3) * 512, (panel / 3) * 512, 512, 512)


## Only put a tall window along a straight run of back wall, clear of the Exit.
func _window_front(cell: Vector3i) -> Vector3:
	for step: Vector3i in [Vector3i.RIGHT, Vector3i.BACK]:
		if tiles.get_cell_item(cell + step) not in [Dungeon.FLOOR, Dungeon.CRACKED_FLOOR]:
			continue
		var along := Vector3i(step.z, 0, step.x)
		if posmod(cell.x * along.x + cell.z * along.z, 5) != 2:
			continue
		if tiles.get_cell_item(cell + along) != Dungeon.FULL_WALL:
			continue
		if tiles.get_cell_item(cell - along) != Dungeon.FULL_WALL:
			continue
		return Vector3(step)
	return Vector3.ZERO


func _exit(index: int, centre: Vector3, toward: Vector3) -> void:
	var left := Vector3.UP.cross(toward)
	_print(_abbey, index, ARCH, ABBEY_SIZE, centre + toward * 0.46 + Vector3.UP * 0.56, -toward, 2.2)
	# Flush with the back wall so the postbox never stands in front of a passing Character.
	var box := centre + left * 1.12 + toward * 0.36
	_print(_abbey, index + 1, POSTBOX, ABBEY_SIZE, box, VIEW * 0.6 - toward, 1.22)


## The texture coordinates run from 0 to 1. The bottom of the print sits at the given base.
static func _print(batch: MultiMesh, index: int, crop: Rect2, sheet: Vector2, base: Vector3,
		normal: Vector3, height: float) -> void:
	var size := Vector3(height * crop.size.aspect(), height, 1)
	var axes := Basis.looking_at(-normal) * Basis.from_scale(size)
	batch.set_instance_transform(index, Transform3D(axes, base + axes.y * 0.5))
	var uv := Rect2(crop.position / sheet, crop.size / sheet)
	batch.set_instance_custom_data(index, Color(uv.position.x, uv.position.y, uv.size.x, uv.size.y))
