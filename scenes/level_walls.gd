@tool
class_name LevelWalls
extends RefCounted
## The walls a hand-built Level's floor asks for (.scratch/level-panel/spec.md, rules 2 to 4). A tool script,
## so the Level panel can call it in the editor.

const _FLOORS: Array[int] = [Dungeon.FLOOR, Dungeon.CRACKED_FLOOR, Dungeon.STAIRS]


## Every change that gives the floor of `tiles` its walls: per cell the item, or GridMap.INVALID_CELL_ITEM,
## and its orientation. Cells (x, z) in `water` get none.
static func changes(tiles: GridMap, water: Array[Vector2i]) -> Dictionary[Vector3i, Vector2i]:
	var walls := _around_floor(tiles, water)
	var made: Dictionary[Vector3i, Vector2i] = {}
	for cell in tiles.get_used_cells():
		if not _is_floor(tiles, cell) and not walls.has(cell):
			made[cell] = Vector2i(GridMap.INVALID_CELL_ITEM, 0)
	for cell in walls:
		if walls[cell] != Vector2i(tiles.get_cell_item(cell), tiles.get_cell_item_orientation(cell)):
			made[cell] = walls[cell]
	return made


static func _around_floor(tiles: GridMap, water: Array[Vector2i]) -> Dictionary[Vector3i, Vector2i]:
	var walls: Dictionary[Vector3i, Vector2i] = {}
	for floor_cell in tiles.get_used_cells():
		if not _is_floor(tiles, floor_cell):
			continue
		for x in range(-1, 2):
			for z in range(-1, 2):
				var cell := floor_cell + Vector3i(x, 0, z)
				if not _is_floor(tiles, cell) and Vector2i(cell.x, cell.z) not in water:
					walls[cell] = _wall(tiles, cell)
	return walls


# The camera looks from the south-east: a wall with floor to its north or west would hide it, so it is low.
static func _wall(tiles: GridMap, cell: Vector3i) -> Vector2i:
	var north := _is_floor(tiles, cell + Vector3i.FORWARD)
	var south := _is_floor(tiles, cell + Vector3i.BACK)
	var west := _is_floor(tiles, cell + Vector3i.LEFT)
	var east := _is_floor(tiles, cell + Vector3i.RIGHT)
	var painted := tiles.get_cell_item(cell)
	if painted != GridMap.INVALID_CELL_ITEM and ((north and south) or (west and east)):
		return Vector2i(painted, tiles.get_cell_item_orientation(cell))
	var turned := tiles.get_orthogonal_index_from_basis(Basis(Vector3.UP, PI / 2))
	if north:
		return Vector2i(Dungeon.HALF_WALL, turned if east else 0)
	if west:
		return Vector2i(Dungeon.HALF_WALL, 0 if south else turned)
	var only_north_west := not (east or south)
	for corner: Vector3i in [Vector3i(1, 0, -1), Vector3i(1, 0, 1), Vector3i(-1, 0, 1)]:
		only_north_west = only_north_west and not _is_floor(tiles, cell + corner)
	return Vector2i(Dungeon.CORNER_HALF_WALL if only_north_west else Dungeon.FULL_WALL, 0)


static func _is_floor(tiles: GridMap, cell: Vector3i) -> bool:
	return tiles.get_cell_item(cell) in _FLOORS
