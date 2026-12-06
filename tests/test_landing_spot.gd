extends GutTest
## The Landing spot (.scratch/teleport/spec.md, rule 4): a line from the origin along +x, 6 long,
## in a small world built here: a navmesh strip of floor, and a wall or an Enemy's body near the end.

# Assertions compare Variant values.
@warning_ignore_start("unsafe_call_argument")

const FROM := Vector3.ZERO
const TO := Vector3(6.0, 0.0, 0.0)
## How near the expected spot a found one must be: the line measures in LandingSpot.STEP steps.
const NEAR := 0.1


# A navmesh of floor from x -1 to `floor_end`, z -2 to 2, ready once the navigation map has it.
func _floor(floor_end: float) -> void:
	var navmesh := NavigationMesh.new()
	navmesh.vertices = PackedVector3Array([Vector3(-1, 0, -2), Vector3(floor_end, 0, -2),
			Vector3(floor_end, 0, 2), Vector3(-1, 0, 2)])
	navmesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	var region := NavigationRegion3D.new()
	region.navigation_mesh = navmesh
	add_child_autofree(region)
	var map := get_tree().root.world_3d.navigation_map
	var iteration := NavigationServer3D.map_get_iteration_id(map)
	while NavigationServer3D.map_get_iteration_id(map) == iteration:
		await wait_physics_frames(1)


# A wall on the `world` layer from x `enters` to `leaves` along the line, 1 high and 2 wide.
func _wall(enters: float, leaves: float) -> void:
	_body(1, BoxShape3D.new(), Vector3((enters + leaves) / 2.0, 0.5, 0.0), Vector3(leaves - enters, 1.0, 2.0))


# A body on `layer` with `shape` scaled to `size`, centred on `at`.
func _body(layer: int, shape: Shape3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	var collision := CollisionShape3D.new()
	if shape is BoxShape3D:
		(shape as BoxShape3D).size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = at
	add_child_autofree(body)


func _find() -> Vector3:
	await wait_physics_frames(2) # the physics world learns where the bodies are
	return LandingSpot.find(FROM, TO, get_tree().root.world_3d)


func test_on_open_floor_it_lands_at_the_end_of_the_line() -> void:
	await _floor(10.0)
	assert_almost_eq(await _find(), TO, Vector3.ONE * NEAR)


func test_an_end_short_of_a_walls_middle_lands_before_the_wall() -> void:
	await _floor(10.0)
	_wall(5.5, 7.5) # middle 6.5
	assert_almost_eq(await _find(), Vector3(5.5 - LandingSpot.CLEARANCE, 0, 0), Vector3.ONE * NEAR)


func test_an_end_at_or_past_a_walls_middle_lands_past_the_wall() -> void:
	await _floor(10.0)
	_wall(5.0, 6.5) # middle 5.75
	assert_almost_eq(await _find(), Vector3(6.5 + LandingSpot.CLEARANCE, 0, 0), Vector3.ONE * NEAR)


func test_past_a_walls_middle_with_no_floor_beyond_lands_before_the_wall() -> void:
	await _floor(5.0 - LandingSpot.CLEARANCE) # the floor ends at the wall, as at the Dungeon's edge
	_wall(5.0, 6.5)
	assert_almost_eq(await _find(), Vector3(5.0 - LandingSpot.CLEARANCE, 0, 0), Vector3.ONE * NEAR)


func test_an_end_in_the_void_past_a_wall_lands_on_the_floor_before_the_wall() -> void:
	await _floor(4.0 - LandingSpot.CLEARANCE) # the Dungeon's edge: a wall, then nothing
	_wall(4.0, 4.5)
	assert_almost_eq(await _find(), Vector3(4.0 - LandingSpot.CLEARANCE, 0, 0), Vector3.ONE * NEAR)


func test_an_end_in_the_void_lands_where_the_floor_ends() -> void:
	await _floor(3.0)
	assert_almost_eq(await _find(), Vector3(3.0, 0, 0), Vector3.ONE * NEAR)


func test_an_end_overlapping_an_enemy_lands_at_the_nearest_free_spot_short_of_it() -> void:
	await _floor(10.0)
	var enemy := CapsuleShape3D.new() # the Enemy base's body
	enemy.radius = 0.25
	enemy.height = 1.0
	_body(4, enemy, Vector3(6.0, 0.5, 0.0), Vector3.ONE)
	var spot := await _find()
	assert_almost_eq(spot, Vector3(6.0 - 0.25 - LandingSpot.CLEARANCE, 0, 0), Vector3.ONE * NEAR)
