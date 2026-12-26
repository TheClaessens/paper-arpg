extends GutTest
## Burrow's Nodes behind its two openings (.scratch/five-trees/spec.md): Harvest, Trapdoor and Second
## tunnel. On a floor of its own, 20 by 20 around the origin.

const Fixture := preload("res://tests/fixture.gd")
const Floor := preload("res://tests/floor.gd")
const Carrot := preload("res://skills/carrot_throw/left_behind_carrot.tscn")
const THERE := Vector3(5.0, 0.0, 0.0)
## Longer than a whole burrow, in physics frames.
const WHOLE := 60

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


func _carrot(at: Vector3) -> LeftBehindCarrot:
	var carrot: LeftBehindCarrot = Carrot.instantiate()
	carrot.position = at
	add_child(carrot)
	return carrot


func _dig(aim := THERE) -> void:
	await wait_physics_frames(2) # the physics world learns where everyone stands
	assert_true(burrow.try_activate(aim, player.activation_modifiers()))
	await wait_physics_frames(WHOLE)


func _speed_share(enemy: Enemy) -> float:
	var movement: Movement = enemy.get_node("Movement")
	return movement.top_speed() / movement.speed


func test_harvest_picks_up_the_carrots_near_its_path() -> void:
	assert_true(Fixture.take(burrow, "Plough"))
	assert_true(Fixture.take(burrow, "Harvest"))
	player.health.damage(50.0)
	var near := _carrot(Vector3(2.0, 0.0, 0.8))
	var far := _carrot(Vector3(2.0, 0.0, 2.0))
	await _dig()
	assert_true(near.used_up if is_instance_valid(near) else true)
	assert_false(far.used_up)
	assert_eq(player.health.current, player.health.max_health - 45.0)


func test_with_popping_carrot_harvest_sets_them_off() -> void:
	assert_true(Fixture.take(burrow, "Popping carrot"))
	assert_true(Fixture.take(burrow, "Harvest"))
	_carrot(Vector3(2.0, 0.0, 0.5))
	var zombie := Fixture.zombie_at(self, Vector3(1.5, 0.0, 1.5), true) # out of reach of where it pops up
	await _dig()
	assert_eq(zombie.health.current, zombie.health.max_health - 30.0)


func test_trapdoor_holds_the_first_enemy_on_it_and_closes() -> void:
	assert_true(Fixture.take(burrow, "Trapdoor"))
	await _dig()
	var traps := find_children("*", "Trapdoor", false, false)
	assert_eq(traps.size(), 1)
	var first := Fixture.zombie_at(self, Vector3(-0.4, 0.0, 0.0), true)
	await wait_physics_frames(3)
	var second := Fixture.zombie_at(self, Vector3(0.55, 0.0, 0.0), true) # on it too, beside the first
	await wait_physics_frames(3)
	assert_eq(_speed_share(first), 0.0)
	assert_eq(_speed_share(second), 1.0)
	await wait_seconds(2.4)
	assert_almost_eq(first.global_position, Vector3.ZERO, Vector3.ONE * 0.1, "it stood in the middle")
	assert_eq(_speed_share(first), 1.0)
	assert_eq(find_children("*", "Trapdoor", false, false).size(), 0)


func test_a_trapdoor_catches_a_free_enemy_though_one_held_by_another_is_nearer() -> void:
	assert_true(Fixture.take(burrow, "Trapdoor"))
	assert_true(Fixture.take(burrow, "Second tunnel"))
	await _dig()
	var first := Fixture.zombie_at(self, Vector3.ZERO, true)
	await wait_physics_frames(3)
	player.global_position = Vector3(0.4, 0.0, 0.0)
	await _dig() # the second Trapdoor, beside the first
	var second := Fixture.zombie_at(self, Vector3(0.95, 0.0, 0.0), true)
	await wait_physics_frames(3)
	assert_eq(_speed_share(first), 0.0, "still in the first")
	assert_eq(_speed_share(second), 0.0, "and this one in the second")


func test_an_enemy_that_dies_in_the_trapdoor_closes_it() -> void:
	assert_true(Fixture.take(burrow, "Trapdoor"))
	await _dig()
	var zombie := Fixture.zombie_at(self, Vector3.ZERO, true)
	await wait_physics_frames(3)
	zombie.health.damage(1000.0)
	await wait_seconds(0.5)
	assert_eq(find_children("*", "Trapdoor", false, false).size(), 0)


func test_a_trapdoor_nobody_steps_on_closes_after_four_seconds() -> void:
	assert_true(Fixture.take(burrow, "Trapdoor"))
	await _dig()
	assert_eq(find_children("*", "Trapdoor", false, false).size(), 1)
	await wait_seconds(3.8)
	assert_eq(find_children("*", "Trapdoor", false, false).size(), 0)


func test_second_tunnel_allows_one_more_before_the_cooldown() -> void:
	assert_true(Fixture.take(burrow, "Second tunnel"))
	await _dig()
	assert_true(burrow.is_ready(), "once more")
	await _dig(-THERE)
	assert_false(burrow.is_ready(), "and no third time")
	await wait_seconds(2.2)
	assert_false(burrow.is_ready(), "its Cooldown is running")


func test_without_a_second_burrow_the_cooldown_starts_after_two_seconds() -> void:
	assert_true(Fixture.take(burrow, "Second tunnel"))
	await _dig()
	await wait_seconds(2.0)
	assert_false(burrow.is_ready())
	assert_gt(burrow.cooldown_left, 3.0)
	burrow.cool_down(100.0)
	await _dig(-THERE)
	assert_true(burrow.is_ready(), "the next time it can go twice again")


func test_without_the_nodes_it_leaves_no_trapdoor_and_cools_down_at_once() -> void:
	await _dig()
	assert_eq(find_children("*", "Trapdoor", false, false).size(), 0)
	assert_false(burrow.is_ready())


func test_an_enemy_knocked_out_of_the_trapdoor_is_free_again() -> void:
	assert_true(Fixture.take(burrow, "Trapdoor"))
	await _dig()
	var zombie := Fixture.zombie_at(self, Vector3.ZERO, true)
	await wait_physics_frames(3)
	assert_eq(_speed_share(zombie), 0.0)
	zombie.global_position = Vector3(0.0, 0.0, 1.2)
	await wait_physics_frames(3)
	assert_eq(_speed_share(zombie), 1.0)


func test_two_trapdoors_never_hold_the_same_enemy() -> void:
	assert_true(Fixture.take(burrow, "Trapdoor"))
	assert_true(Fixture.take(burrow, "Second tunnel"))
	await _dig(Vector3(0.6, 0.0, 0.0))
	await _dig()
	var traps := find_children("*", "Trapdoor", false, false)
	assert_eq(traps.size(), 2)
	Fixture.zombie_at(self, Vector3(0.3, 0.0, 0.0), true)
	await wait_physics_frames(3)
	var holding := traps.filter(func(trap: Trapdoor) -> bool: return trap._caught != null)
	assert_eq(holding.size(), 1)
