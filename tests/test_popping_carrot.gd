extends GutTest
## Popping carrot, one of Burrow's opening Nodes (.scratch/burrow/popping-carrot.md): popping up bursts,
## and sets off the left-behind carrots its Burst reaches. On a floor of its own, 20 by 20 around the
## origin.

const Fixture := preload("res://tests/fixture.gd")
const Floor := preload("res://tests/floor.gd")
const Carrot := preload("res://skills/carrot_throw/left_behind_carrot.tscn")
## Longer than a whole burrow and a chain of carrots, in physics frames.
const WHOLE := 90

var player: Player
var burrow: Burrow
var _floor: NavigationRegion3D


func before_each() -> void:
	_floor = await Floor.add(self, [Rect2(-10, -10, 20, 20)])
	player = Fixture.player(self)
	player.facing = Vector3.RIGHT
	burrow = player.get_node("Skills/Burrow")


func after_each() -> void:
	await Floor.remove(self, _floor) # first: a Skill still under way leaves things while this waits
	for left in find_children("*", "DugEarth", false, false) + find_children("*", "CarrotSmash", false, false):
		left.free()
	Fixture.free_thrown(self)


func _take_node() -> void:
	assert_true(Fixture.take(burrow, "Popping carrot"))


func _carrot(at: Vector3) -> LeftBehindCarrot:
	var carrot: LeftBehindCarrot = Carrot.instantiate()
	carrot.position = at
	add_child(carrot)
	return carrot


## Burrows along `aim` and waits until it is up and every carrot has burst.
func _dig(aim: Vector3) -> void:
	await wait_physics_frames(2) # the physics world learns where everyone stands
	assert_true(burrow.try_activate(aim, player.activation_modifiers()))
	await wait_physics_frames(WHOLE)


## Lets Carrot Throw spend Super carrots, so a pickup gives one.
func _let_pickups_give_super_carrots() -> void:
	assert_true(Fixture.take(player.get_node("Skills/CarrotThrow") as Skill, "Super throw"))


func test_popping_up_bursts_without_a_carrot() -> void:
	_take_node()
	player.health.damage(50.0)
	var near := Fixture.zombie_at(self, Vector3(5.2, 0.0, 0.0), true)
	var far := Fixture.zombie_at(self, Vector3(4.0, 0.0, 4.0), true)
	await _dig(Vector3(4.0, 0.0, 0.0))
	assert_eq(near.health.current, near.health.max_health - 30.0)
	assert_eq(far.health.current, far.health.max_health)
	assert_eq(player.health.current, 50.0, "nothing to heal from")


## An Enemy that stands at `at` whatever hits it, with 200 Health.
func _sturdy(at: Vector3) -> Enemy:
	var enemy := Fixture.zombie_at(self, at, true)
	enemy.health.max_health = 200.0
	enemy.health.restore()
	enemy.get_node("Stagger").process_mode = Node.PROCESS_MODE_DISABLED
	return enemy


func test_a_carrot_it_pops_up_at_bursts_too_heals_and_gives_no_super_carrot() -> void:
	_take_node()
	_let_pickups_give_super_carrots()
	player.health.damage(50.0)
	var carrot := _carrot(Vector3(4.0, 0.0, 0.0))
	var near := _sturdy(Vector3(5.2, 0.0, 0.0))
	var far := Fixture.zombie_at(self, Vector3(4.0, 0.0, 4.0), true)
	await _dig(Vector3(4.0, 0.0, 0.0))
	assert_eq(near.health.current, 200.0 - 60.0, "by the pop and by the carrot")
	assert_eq(far.health.current, far.health.max_health)
	assert_eq(player.health.current, 55.0, "healed once")
	assert_eq(player.super_carrots.held, 0)
	assert_true(carrot == null or carrot.used_up)


func test_without_the_node_it_is_picked_up_as_ever_and_the_aim_doesnt_snap() -> void:
	_let_pickups_give_super_carrots()
	_carrot(Vector3(4.0, 0.0, 0.0))
	var near := Fixture.zombie_at(self, Vector3(5.2, 0.0, 0.0), true)
	await wait_physics_frames(2)
	assert_almost_eq(burrow.spot_for(Vector3(4.0, 0.0, 1.0), 6.0), Vector3(4.0, 0.0, 1.0), Vector3.ONE * 0.01)
	assert_null(burrow.target_for(Vector3(4.0, 0.0, 0.0)))
	await _dig(Vector3(4.0, 0.0, 0.0))
	assert_eq(near.health.current, near.health.max_health)
	assert_eq(player.super_carrots.held, 1)


func test_with_the_node_walking_over_a_carrot_still_picks_it_up() -> void:
	_take_node()
	_let_pickups_give_super_carrots()
	_carrot(Vector3.ZERO)
	await wait_physics_frames(4)
	assert_eq(player.super_carrots.held, 1)


func test_an_aim_near_a_carrot_snaps_to_it_and_the_marker_turns_golden() -> void:
	_take_node()
	var carrot := _carrot(Vector3(4.0, 0.0, 1.0))
	await wait_physics_frames(2)
	assert_almost_eq(burrow.spot_for(Vector3(4.0, 0.0, 0.0), 6.0), Vector3(4.0, 0.0, 1.0), Vector3.ONE * 0.06)
	var spot := player.get_node("AimMarker/Spot") as MeshInstance3D
	player.show_aim(burrow, Vector3(4.0, 0.0, 0.0), false)
	assert_true(spot.get_instance_shader_parameter(&"golden") as bool)
	assert_almost_eq(-spot.basis.z.normalized(), Vector3(4.0, 0.0, 1.0).normalized(), Vector3.ONE * 0.02,
			"the notch points to the snapped Landing spot")
	assert_true((player.get_node("AimMarker/Target") as Node3D).visible)
	assert_eq(burrow.target_for(Vector3(4.0, 0.0, 0.0)), carrot)
	player.show_aim(burrow, Vector3(-4.0, 0.0, 0.0), false)
	assert_false(spot.get_instance_shader_parameter(&"golden") as bool)
	assert_almost_eq(burrow.spot_for(Vector3(-4.0, 0.0, 0.0), 6.0), Vector3(-4.0, 0.0, 0.0), Vector3.ONE * 0.01)


func test_a_carrot_past_its_range_is_reached_for_but_never_past_the_range() -> void:
	_take_node()
	_carrot(Vector3(7.0, 0.0, 0.0))
	await _dig(Vector3(6.0, 0.0, 0.0))
	assert_almost_eq(player.global_position.x, 6.0, 0.06)
	assert_eq(_waiting(), 0, "it went off all the same")


func test_an_enemy_standing_on_the_carrot_doesnt_keep_it_from_going_off() -> void:
	_take_node()
	_carrot(Vector3(4.0, 0.0, 0.0))
	var zombie := _sturdy(Vector3(4.0, 0.0, 0.0))
	await _dig(Vector3(4.0, 0.0, 0.0))
	assert_eq(zombie.health.current, 200.0 - 60.0)


## How many carrots lie there still.
func _waiting() -> int:
	return find_children("*", "LeftBehindCarrot", false, false).filter(func(carrot: LeftBehindCarrot) -> bool: return not carrot.used_up).size()


func test_carrots_go_off_in_a_chain_each_hitting_what_it_reaches() -> void:
	_take_node()
	player.health.damage(50.0)
	_carrot(Vector3(3.0, 0.0, 0.0))
	_carrot(Vector3(4.8, 0.0, 0.0)) # in reach of the first
	_carrot(Vector3(6.6, 0.0, 0.0)) # only of the second
	var out_of_reach := _carrot(Vector3(3.0, 0.0, 5.0))
	var between := _sturdy(Vector3(3.9, 0.0, 0.6))
	await _dig(Vector3(3.0, 0.0, 0.0))
	assert_eq(_waiting(), 1)
	assert_false(out_of_reach.used_up)
	assert_eq(player.health.current, 65.0, "each heals")
	assert_lte(between.health.current, 200.0 - 90.0, "by the pop, the first and the second")


func test_a_wall_keeps_a_burst_from_setting_off_the_carrot_behind_it() -> void:
	_take_node()
	Fixture.wall_at(self, Vector3(4.0, 0.5, 0.0), Vector3(0.4, 1.0, 6.0))
	_carrot(Vector3(3.2, 0.0, 0.0))
	var behind := _carrot(Vector3(4.8, 0.0, 0.0))
	await _dig(Vector3(3.2, 0.0, 0.0))
	assert_false(behind.used_up)


func test_an_aim_in_front_of_a_wall_doesnt_snap_to_a_carrot_behind_it() -> void:
	_take_node()
	Fixture.wall_at(self, Vector3(4.0, 0.5, 0.0), Vector3(0.2, 1.0, 6.0))
	var behind := _carrot(Vector3(4.6, 0.0, 0.0))
	await _dig(Vector3(3.4, 0.0, 0.0))
	assert_lt(player.global_position.x, 4.0)
	assert_false(behind.used_up)


func test_it_faces_the_carrot_it_snaps_to() -> void:
	_take_node()
	_carrot(Vector3(-1.1, 0.0, 0.0)) # nearer, it would be picked up
	await wait_physics_frames(2)
	player.skill_bar.press(2, Vector3(0.3, 0.0, 0.0))
	await wait_physics_frames(2)
	assert_true(player.is_underground)
	assert_lt(player.facing.x, 0.0)


func test_a_carrot_that_bursts_shows_the_true_reach() -> void:
	_take_node()
	_carrot(Vector3(3.0, 0.0, 0.0))
	assert_true(burrow.try_activate(Vector3(3.0, 0.0, 0.0), player.activation_modifiers()))
	var smash: CarrotSmash = null
	for frame in WHOLE:
		await wait_physics_frames(1)
		var smashes := find_children("*", "CarrotSmash", false, false)
		if smashes:
			smash = smashes[0]
			break
	assert_not_null(smash)
	if smash == null:
		return
	assert_almost_eq(smash.global_position, Vector3(3.0, 0.0, 0.0), Vector3.ONE * 0.01)
	var ground: Sprite3D = smash.get_node("Ground")
	var rim := 0.96 * ground.texture.get_width() * ground.pixel_size / 2.0 * smash.scale.x
	assert_almost_eq(rim, 2.0, 0.01, "the Burst radius")
	await wait_seconds(1.5)
	assert_false(is_instance_valid(smash), "it frees itself")
