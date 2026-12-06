extends GutTest
## Which tile, and which turn, each wall gets (.scratch/dungeon/spec.md, rule 5;
## .scratch/wall-corners/spec.md). The camera sees a wall's south and east faces, and the half
## wall's piece has bricks on its south face only.

# Assertions compare Variant values.
@warning_ignore_start("unsafe_call_argument")

const SANDBOX := "res://scenes/sandbox.tscn"

var _tiles: GridMap
var _turned: int


func before_each() -> void:
	_tiles = autofree(GridMap.new())
	_turned = _tiles.get_orthogonal_index_from_basis(Basis(Vector3.UP, PI / 2))


# The tile set_wall() gives, as [item, orientation].
func _wall(half: bool, walled_south: bool, walled_east: bool) -> Array:
	Dungeon.set_wall(_tiles, Vector3i.ZERO, half, walled_south, walled_east)
	return [_tiles.get_cell_item(Vector3i.ZERO), _tiles.get_cell_item_orientation(Vector3i.ZERO)]


func test_a_full_wall_is_never_turned() -> void:
	for walled_south: bool in [false, true]:
		for walled_east: bool in [false, true]:
			assert_eq(_wall(false, walled_south, walled_east), [Dungeon.FULL_WALL, 0])


func test_a_half_wall_whose_east_face_alone_is_open_turns_its_bricks_east() -> void:
	assert_eq(_wall(true, true, false), [Dungeon.HALF_WALL, _turned])
	# The piece's bricks face its own +z; turned, they face +x.
	assert_almost_eq(_tiles.get_basis_with_orthogonal_index(_turned) * Vector3.BACK, Vector3.RIGHT, Vector3.ONE * 0.001)


func test_a_half_wall_whose_south_and_east_faces_are_open_is_a_corner_half_wall() -> void:
	assert_eq(_wall(true, false, false), [Dungeon.CORNER_HALF_WALL, 0])


func test_a_half_wall_whose_east_face_is_hidden_stays_as_it_is() -> void:
	assert_eq(_wall(true, false, true), [Dungeon.HALF_WALL, 0])
	assert_eq(_wall(true, true, true), [Dungeon.HALF_WALL, 0])


func test_the_tile_library_holds_the_corner_half_wall() -> void:
	var library: MeshLibrary = load("res://scenes/dungeon_tiles.tres")
	assert_eq(library.get_item_name(Dungeon.CORNER_HALF_WALL), "paper-wall-half-corner")
	assert_eq(library.get_item_shapes(Dungeon.CORNER_HALF_WALL), library.get_item_shapes(Dungeon.HALF_WALL))


# The sandbox is hand-built, so its tiles were set once by the rule; an edit in the editor must keep it.
func test_the_sandboxs_half_walls_follow_the_rule() -> void:
	var sandbox: Node3D = autofree((load(SANDBOX) as PackedScene).instantiate())
	var tiles: GridMap = sandbox.get_node("NavigationRegion3D/Tiles")
	var walls := [Dungeon.FULL_WALL, Dungeon.HALF_WALL, Dungeon.CORNER_HALF_WALL]
	var checked := 0
	for cell in tiles.get_used_cells():
		var found := [tiles.get_cell_item(cell), tiles.get_cell_item_orientation(cell)]
		if found[0] != Dungeon.HALF_WALL and found[0] != Dungeon.CORNER_HALF_WALL:
			continue
		var expected := _wall(true, walls.has(tiles.get_cell_item(cell + Vector3i(0, 0, 1))),
				walls.has(tiles.get_cell_item(cell + Vector3i(1, 0, 0))))
		assert_eq(found, expected, "the half wall at %s" % cell)
		checked += 1
	assert_gt(checked, 0, "the sandbox has half walls")
