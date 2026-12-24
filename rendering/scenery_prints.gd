class_name SceneryPrints
extends MultiMeshInstance3D
## A batch of paper cutouts from one sheet. Each stands on its bottom edge.

const VIEW := Vector3(0.707107, 0.0, 0.707107)
const POSTBOX := Rect2(1620, 60, 420, 618)

var _size: Vector2


func reserve(count: int) -> void:
	var material := material_override as ShaderMaterial
	var sheet := material.get_shader_parameter(&"sheet") as Texture2D
	_size = sheet.get_size()
	multimesh.instance_count = count
	multimesh.visible_instance_count = 0


func place(crop: Rect2, base: Vector3, normal: Vector3, height: float) -> void:
	var index := multimesh.visible_instance_count
	assert(index < multimesh.instance_count)
	assert(Rect2(Vector2.ZERO, _size).encloses(crop))
	var size := Vector3(height * crop.size.aspect(), height, 1)
	var axes := Basis.looking_at(-normal) * Basis.from_scale(size)
	multimesh.set_instance_transform(index, Transform3D(axes, base + axes.y * 0.5))
	var uv := Rect2(crop.position / _size, crop.size / _size)
	multimesh.set_instance_custom_data(index, Color(uv.position.x, uv.position.y, uv.size.x, uv.size.y))
	multimesh.visible_instance_count = index + 1


## Stand the postbox flush with the wall, clear of passing Characters. Reserve the three cells behind it
## and the gate. The postbox always comes from the abbey sheet, even when the gate is on another sheet;
## without `abbey` there is none.
func frame_exit(tiles: GridMap, cell: Vector3i, gate: Rect2, abbey: SceneryPrints) -> Array[Vector3i]:
	var centre := tiles.map_to_local(cell)
	var toward := -tiles.get_basis_with_orthogonal_index(tiles.get_cell_item_orientation(cell)).z
	var left := Vector3.UP.cross(toward)
	place(gate, centre + toward * 0.46 + Vector3.UP * 0.56, -toward, 2.2)
	if abbey:
		abbey.place(POSTBOX, centre + left * 1.12 + toward * 0.36, VIEW * 0.6 - toward, 1.22)
	var back := cell + Vector3i(toward)
	return [back, back + Vector3i(left), back - Vector3i(left)]


## The first face visible from the camera can carry a hanging print.
static func exposed_side(tiles: GridMap, cell: Vector3i) -> Vector3i:
	for step: Vector3i in [Vector3i.RIGHT, Vector3i.BACK]:
		if tiles.get_cell_item(cell + step) in [GridMap.INVALID_CELL_ITEM, Dungeon.FLOOR, Dungeon.CRACKED_FLOOR]:
			return step
	return Vector3i.ZERO


## Only straight runs of full back wall carry tall scenery.
static func wall_front(tiles: GridMap, cell: Vector3i, spacing: int) -> Vector3:
	for step: Vector3i in [Vector3i.RIGHT, Vector3i.BACK]:
		if tiles.get_cell_item(cell + step) not in [Dungeon.FLOOR, Dungeon.CRACKED_FLOOR]:
			continue
		var along := Vector3i(step.z, 0, step.x)
		if posmod(cell.x * along.x + cell.z * along.z, spacing) != 2:
			continue
		if tiles.get_cell_item(cell + along) != Dungeon.FULL_WALL:
			continue
		if tiles.get_cell_item(cell - along) != Dungeon.FULL_WALL:
			continue
		return Vector3(step)
	return Vector3.ZERO
