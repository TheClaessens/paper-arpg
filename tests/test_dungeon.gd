extends GutTest
## The Dungeon's scene (see .scratch/dungeon/spec.md, rules 14–18), built with Seed 1 in the tree and
## checked against the layout of the same Seed.

# Assertions compare Variant values.
@warning_ignore_start("unsafe_call_argument")

const DUNGEON := "res://scenes/dungeon.tscn"
const SEED := 1

var _dungeon: Dungeon
var _layout: DungeonLayout


func before_each() -> void:
	_dungeon = (load(DUNGEON) as PackedScene).instantiate()
	_dungeon.seed = SEED
	_layout = DungeonLayout.new(_dungeon.tuning)
	_layout.lay_out(SEED)
	add_child_autofree(_dungeon)


# The tile library's items (rule 15): floor, cracked floor, full wall, half wall, stairs and corner half
# wall, each with its orientation. A half wall whose east face alone is open is turned (rule 5).
func test_its_tiles_match_its_layout_cell_for_cell() -> void:
	var tiles: GridMap = _dungeon.get_node("NavigationRegion3D/Tiles")
	var turned := tiles.get_orthogonal_index_from_basis(Basis(Vector3.UP, PI / 2))
	var expected := {}
	for cell in _layout.floor_cells:
		expected[Vector3i(cell.x, 0, cell.y)] = [1 if _layout.floor_cells[cell] else 0, 0]
	for cell in _layout.wall_cells:
		var tile := [2, 0]
		if _layout.wall_cells[cell]:
			var walled_south := _layout.wall_cells.has(cell + Vector2i(0, 1))
			var walled_east := _layout.wall_cells.has(cell + Vector2i(1, 0))
			tile = [3, turned] if walled_south and not walled_east else [3, 0]
			if not walled_south and not walled_east:
				tile = [5, 0]
		expected[Vector3i(cell.x, 0, cell.y)] = tile
	var stairs := Vector3i(_layout.stairs.x, 0, _layout.stairs.y)
	expected[stairs] = [4, tiles.get_cell_item_orientation(stairs)] # its turn is checked below
	var found := {}
	for cell in tiles.get_used_cells():
		found[cell] = [tiles.get_cell_item(cell), tiles.get_cell_item_orientation(cell)]
	assert_eq(found, expected)
	# The stairs model climbs toward its own -z: turned, that points at the wall behind them.
	var climb := tiles.get_basis_with_orthogonal_index(tiles.get_cell_item_orientation(stairs)) * Vector3.FORWARD
	assert_almost_eq(climb, Vector3(_layout.stairs_toward.x, 0, _layout.stairs_toward.y), Vector3.ONE * 0.001)


# Rule 16: a warm light over the stairs marks the Exit from across the room.
func test_a_light_over_the_stairs_marks_the_exit() -> void:
	var light: OmniLight3D = _dungeon.get_node_or_null("Exit/Light")
	assert_not_null(light, "the Exit's light")
	if light == null:
		return
	var stairs := Vector2(_layout.stairs) + Vector2(0.5, 0.5)
	assert_almost_eq(Vector2(light.global_position.x, light.global_position.z), stairs, Vector2.ONE * 0.001)
	assert_gt(light.global_position.y, 0.9, "above the stairs' top step")


func test_its_entrance_marker_sits_at_the_layouts_entrance() -> void:
	var entrance: Marker3D = _dungeon.get_node("Entrance")
	assert_eq(entrance.global_position, Vector3(_layout.entrance.x, 0, _layout.entrance.y))


func test_it_has_one_enemy_per_spot_in_its_layout() -> void:
	var expected := {}
	for pack in _layout.packs:
		for spot in pack.spots:
			expected[Vector3(spot.x, 0, spot.y)] = true
	var found := {}
	for enemy: Enemy in _dungeon.get_node("Packs").get_children():
		found[enemy.global_position] = true
	assert_eq(found, expected)
	assert_eq(_dungeon.get_node("Packs").get_child_count(), expected.size(), "no two Enemies on one spot")


# Rules 17 and 18. The map takes a sync or two to pick up the bake: a path asked for before it
# comes back empty. So it asks once a physics frame, after the map has changed, for 10 frames.
func test_a_path_on_its_navmesh_reaches_the_stairs_at_the_sandboxs_height() -> void:
	var map := _dungeon.get_world_3d().navigation_map
	var before_stairs := Vector2(_layout.stairs - _layout.stairs_toward) + Vector2(0.5, 0.5)
	var from := Vector3(_layout.entrance.x, 0.2, _layout.entrance.y)
	var to := Vector3(before_stairs.x, 0.2, before_stairs.y)
	var iteration := NavigationServer3D.map_get_iteration_id(map)
	var path := PackedVector3Array()
	for frame in 10:
		await wait_physics_frames(1)
		if NavigationServer3D.map_get_iteration_id(map) != iteration:
			path = NavigationServer3D.map_get_path(map, from, to, true)
			if not path.is_empty():
				break
	assert_gt(path.size(), 1, "a path")
	if path.is_empty():
		return
	assert_almost_eq(path[0], from, Vector3.ONE * 0.01, "from the Entrance")
	assert_almost_eq(path[-1], to, Vector3.ONE * 0.01, "to the floor cell in front of the stairs")
	for point in path:
		assert_almost_eq(point.y, 0.2, 0.001, "on the navmesh at y 0.2")


# Rule 16: the Exit area masks the `player` layer (2), and the Dungeon signals the first time only.
func test_a_body_on_the_player_layer_entering_the_exit_signals_once() -> void:
	watch_signals(_dungeon)
	var body := CharacterBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	body.add_child(shape)
	var stairs := Vector3(_layout.stairs.x + 0.5, 0.5, _layout.stairs.y + 0.5)
	var away := stairs - Vector3(_layout.stairs_toward.x, 0, _layout.stairs_toward.y) * 3.0
	body.position = away
	_dungeon.add_child(body)
	await wait_physics_frames(2)
	assert_signal_emit_count(_dungeon, "exit_reached", 0, "not yet")
	body.position = stairs
	await wait_physics_frames(2)
	assert_signal_emit_count(_dungeon, "exit_reached", 1, "on entering")
	body.position = away
	await wait_physics_frames(2)
	body.position = stairs
	await wait_physics_frames(2)
	assert_signal_emit_count(_dungeon, "exit_reached", 1, "once only")


func test_a_body_on_another_layer_doesnt_set_off_the_exit() -> void:
	watch_signals(_dungeon)
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 4 # the world and Enemies
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	body.add_child(shape)
	body.position = Vector3(_layout.stairs.x + 0.5, 0.5, _layout.stairs.y + 0.5)
	_dungeon.add_child(body)
	await wait_physics_frames(2)
	assert_signal_emit_count(_dungeon, "exit_reached", 0)


# Rule 13: a layout that gives up builds nothing from what it left behind.
func test_a_layout_that_gives_up_builds_no_tiles_packs_or_navmesh() -> void:
	var dungeon: Dungeon = (load(DUNGEON) as PackedScene).instantiate()
	dungeon.seed = 5
	dungeon.tuning = dungeon.tuning.duplicate() # a copy: the scene's stays as it is
	dungeon.tuning.room_gap = 100 # no room fits this far from every other
	add_child_autofree(dungeon)
	assert_push_error("Seed 5")
	assert_eq((dungeon.get_node("NavigationRegion3D/Tiles") as GridMap).get_used_cells().size(), 0, "no tiles")
	assert_eq(dungeon.get_node("Packs").get_child_count(), 0, "no Packs")
	var navmesh := (dungeon.get_node("NavigationRegion3D") as NavigationRegion3D).navigation_mesh
	assert_eq(navmesh.get_polygon_count(), 0, "no bake")


# Rule 10: a new Dungeon never starts in a fight. Aggro notices the player's body, not their centre.
# Read from the scenes, so changing one alone fails.
func test_its_safe_radius_clears_aggro_radius_plus_the_players_body() -> void:
	var dungeon: Dungeon = autofree((load(DUNGEON) as PackedScene).instantiate())
	var enemy: Enemy = autofree(dungeon.enemy_kind.instantiate())
	var player: Node = autofree((load("res://characters/player/player.tscn") as PackedScene).instantiate())
	var body := (player.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	assert_eq(dungeon.enemy_kind.resource_path, "res://characters/enemy/zombie.tscn", "the zombie")
	assert_gte(dungeon.tuning.safe_radius, (enemy.get_node("Aggro") as Aggro).radius + body.radius)
