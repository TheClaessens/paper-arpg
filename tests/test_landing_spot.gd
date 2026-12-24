extends GutTest
## The Landing spot (.scratch/teleport/spec.md, rule 4): a line from the origin along +x, 6 long
## unless a test says otherwise, in a small world built here: strips of floor (a navmesh, which
## keeps a body's width from every wall, as a baked one does) and a wall or an Enemy's body.

# Assertions compare Variant values.
@warning_ignore_start("unsafe_call_argument")

const Floor := preload("res://tests/floor.gd")

const FROM := Vector3.ZERO
const TO := Vector3(6.0, 0.0, 0.0)
## How near the expected spot a found one must be: the line measures in LandingSpot.STEP steps.
const NEAR := 0.1
## The navmesh's gap on each side of a wall.
const GAP := LandingSpot.CLEARANCE

var _floor: NavigationRegion3D


func after_each() -> void:
	if _floor:
		await Floor.remove(self, _floor)
		_floor = null


# Floor from x `from_x` to `to_x`, `half_width` either side of the line.
func _strip(from_x: float, to_x: float, half_width := 2.0) -> Rect2:
	return Rect2(from_x, -half_width, to_x - from_x, 2.0 * half_width)


func _floors(rects: Array[Rect2]) -> void:
	_floor = await Floor.add(self, rects)


# A wall on the `world` layer from x `enters` to `leaves`, 1 high and `width` wide in z.
func _wall(enters: float, leaves: float, width := 2.0) -> void:
	_body(1, BoxShape3D.new(), Vector3((enters + leaves) / 2.0, 0.5, 0.0), Vector3(leaves - enters, 1.0, width))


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


func _find(to := TO) -> Vector3:
	await wait_physics_frames(2) # the physics world learns where the bodies are
	return LandingSpot.find(FROM, to, get_tree().root.world_3d)


func test_on_open_floor_it_lands_at_the_end_of_the_line() -> void:
	await _floors([_strip(-1, 10)])
	assert_almost_eq(await _find(), TO, Vector3.ONE * NEAR)


func test_an_end_short_of_a_walls_middle_lands_before_the_wall() -> void:
	await _floors([_strip(-1, 5.5 - GAP), _strip(7.5 + GAP, 10)])
	_wall(5.5, 7.5) # middle 6.5
	assert_almost_eq(await _find(), Vector3(5.5 - GAP, 0, 0), Vector3.ONE * NEAR)


func test_an_end_at_or_past_a_walls_middle_lands_past_the_wall() -> void:
	await _floors([_strip(-1, 5.0 - GAP), _strip(6.5 + GAP, 10)])
	_wall(5.0, 6.5) # middle 5.75
	assert_almost_eq(await _find(), Vector3(6.5 + GAP, 0, 0), Vector3.ONE * NEAR)


func test_a_line_meeting_a_wall_at_a_shallow_angle_lands_on_the_floor_past_it() -> void:
	await _floors([_strip(-1, 5.0 - GAP, 12.0), _strip(5.5 + GAP, 10, 12.0)])
	_wall(5.0, 5.5, 24.0)
	# 30° off the wall's face: the end, at x 5.3, is past the wall's middle.
	var spot := await _find(Vector3(5.3, 0, 5.3 * sqrt(3.0)))
	assert_almost_eq(spot, Vector3(5.5 + GAP, 0, (5.5 + GAP) * sqrt(3.0)), Vector3.ONE * NEAR * 1.5)


func test_an_end_beside_a_walls_far_face_lands_on_the_floor_past_it() -> void:
	await _floors([_strip(-1, 5.5 - GAP), _strip(5.85 + GAP, 10)])
	_wall(5.5, 5.85) # the end, at 6, is off the floor but nearer the floor past the wall
	assert_almost_eq(await _find(), Vector3(5.85 + GAP, 0, 0), Vector3.ONE * NEAR)


func test_past_a_walls_middle_with_no_floor_just_past_it_lands_before_the_wall() -> void:
	# The Dungeon's edge: past the wall, nothing for longer than the line looks.
	var floor_again := 6.5 + LandingSpot.LOOK_PAST + 0.5
	await _floors([_strip(-1, 5.0 - GAP), _strip(floor_again, floor_again + 5)])
	_wall(5.0, 6.5)
	assert_almost_eq(await _find(), Vector3(5.0 - GAP, 0, 0), Vector3.ONE * NEAR)


func test_past_a_walls_middle_with_another_wall_straight_behind_lands_before_the_first() -> void:
	await _floors([_strip(-1, 5.0 - GAP), _strip(7.5 + GAP, 10)])
	_wall(5.0, 6.5)
	_wall(6.7, 7.5)
	assert_almost_eq(await _find(), Vector3(5.0 - GAP, 0, 0), Vector3.ONE * NEAR)


func test_an_end_in_the_void_past_a_wall_lands_on_the_floor_before_the_wall() -> void:
	await _floors([_strip(-1, 4.0 - GAP)]) # the Dungeon's edge: a wall, then nothing
	_wall(4.0, 4.5)
	assert_almost_eq(await _find(), Vector3(4.0 - GAP, 0, 0), Vector3.ONE * NEAR)


func test_a_line_along_a_wall_the_character_touches_goes_its_whole_length() -> void:
	await _floors([_strip(-1, 10, 2.0)])
	var from := Vector3(0, 0, 2.03) # a body's radius from the wall, which the navmesh ends 0.3 from
	await wait_physics_frames(2)
	var spot := LandingSpot.find(from, from + TO, get_tree().root.world_3d)
	assert_almost_eq(spot, Vector3(6.0, 0, 2.0), Vector3.ONE * NEAR)


func test_an_end_in_the_void_lands_where_the_floor_ends() -> void:
	await _floors([_strip(-1, 3.0)])
	assert_almost_eq(await _find(), Vector3(3.0, 0, 0), Vector3.ONE * NEAR)


func _enemy(at: Vector3) -> void:
	var body := CapsuleShape3D.new() # the Enemy base's body
	body.radius = 0.25
	body.height = 1.0
	_body(4, body, at + Vector3.UP * 0.5, Vector3.ONE)


func test_an_end_overlapping_an_enemy_lands_at_the_nearest_free_spot_short_of_it() -> void:
	await _floors([_strip(-1, 10)])
	_enemy(Vector3(6.0, 0, 0))
	assert_almost_eq(await _find(), Vector3(6.0 - 0.25 - LandingSpot.CLEARANCE, 0, 0), Vector3.ONE * NEAR)


func test_backing_off_an_enemy_lands_only_on_floor() -> void:
	await _floors([_strip(-1, 5.0 - GAP), _strip(5.5 + GAP, 10)])
	_wall(5.0, 5.5)
	_enemy(Vector3(6.3, 0, 0)) # the nearest spot clear of it, 5.75, is flush against the wall
	assert_almost_eq(await _find(), Vector3(5.0 - GAP, 0, 0), Vector3.ONE * NEAR)
