extends GutTest
## Carrot Patch (.scratch/carrot-patch/spec.md): its Patch slows the Enemies on it. Its Nodes
## (.scratch/five-trees/spec.md) grow carrots on it, hold who steps on it and let it use a Super carrot.
## On a floor of its own, 20 by 20 around the origin.

const Fixture := preload("res://tests/fixture.gd")
const Floor := preload("res://tests/floor.gd")
const HERE := Vector3(4.0, 0.0, 0.0)

var player: Player
var skill: CarrotPatch
var _floor: NavigationRegion3D


func before_each() -> void:
	_floor = await Floor.add(self, [Rect2(-10, -10, 20, 20)])
	player = Fixture.player(self)
	player.facing = Vector3.RIGHT
	skill = player.get_node("Skills/CarrotPatch")


func after_each() -> void:
	await Floor.remove(self, _floor) # first: a Skill still under way leaves things while this waits
	for patch in _patches():
		patch.free()
	Fixture.free_thrown(self)


func _patches() -> Array[Patch]:
	var found: Array[Patch] = []
	found.assign(find_children("*", "Patch", false, false))
	return found


## The Patches that haven't ended.
func _lying() -> Array[Patch]:
	return _patches().filter(func(patch: Patch) -> bool: return patch.is_physics_processing())


func _plant(aim := HERE) -> void:
	await wait_physics_frames(2) # the physics world learns where everyone stands
	skill.cool_down(100.0)
	assert_true(skill.try_activate(aim, player.activation_modifiers()))
	await wait_physics_frames(3)


func _movement(enemy: Enemy) -> Movement:
	return enemy.get_node("Movement")


func _speed_share(enemy: Enemy) -> float:
	return _movement(enemy).top_speed() / _movement(enemy).speed


func test_it_slows_who_is_on_it_and_deals_no_damage() -> void:
	var on := Fixture.zombie_at(self, HERE + Vector3(1.5, 0.0, 0.0), true)
	var off := Fixture.zombie_at(self, HERE + Vector3(0.0, 0.0, 3.0), true)
	await _plant()
	assert_almost_eq(_speed_share(on), 0.5, 0.001)
	assert_eq(_speed_share(off), 1.0)
	assert_eq(_speed_share_of_player(), 1.0)
	assert_eq(on.health.current, on.health.max_health)


func _speed_share_of_player() -> float:
	var movement: Movement = player.get_node("Movement")
	return movement.top_speed() / movement.speed


func test_only_with_golden_bed_a_super_carrot_makes_the_slow_stronger() -> void:
	var zombie := Fixture.zombie_at(self, HERE, true)
	player.super_carrots.gain(2)
	await _plant()
	assert_eq(player.super_carrots.held, 2)
	assert_almost_eq(_speed_share(zombie), 0.5, 0.001)
	assert_true(Fixture.take(skill, "Golden bed"))
	await _plant()
	assert_eq(player.super_carrots.held, 1)
	assert_almost_eq(_speed_share(zombie), 0.25, 0.001)


func test_with_garden_three_carrots_grow_one_by_one_and_outlive_it() -> void:
	assert_true(Fixture.take(skill, "Garden"))
	await _plant()
	var grown := func() -> Array[Node]: return find_children("*", "LeftBehindCarrot", false, false)
	assert_eq((grown.call() as Array).size(), 0)
	await wait_seconds(1.1)
	assert_eq((grown.call() as Array).size(), 1)
	await wait_seconds(3.1)
	assert_eq((grown.call() as Array).size(), 3)
	for carrot: Node3D in grown.call():
		assert_almost_eq(carrot.global_position.distance_to(HERE), 1.8 * 0.6, 0.01)
	_lying()[0].end()
	await wait_seconds(0.5)
	assert_eq((grown.call() as Array).size(), 3)


func test_grabbing_roots_holds_an_enemy_once_then_slows_it() -> void:
	assert_true(Fixture.take(skill, "Grabbing roots"))
	var zombie := Fixture.zombie_at(self, HERE, true)
	await _plant()
	assert_eq(_speed_share(zombie), 0.0)
	assert_eq(_lying()[0].find_children("Roots*", "", false, false).size(), 1)
	await wait_seconds(1.55)
	assert_almost_eq(_speed_share(zombie), 0.5, 0.001)
	assert_eq(_lying()[0].find_children("Roots*", "", false, false).size(), 0)
	zombie.global_position = HERE + Vector3(0.0, 0.0, 4.0)
	await wait_physics_frames(3)
	assert_eq(_speed_share(zombie), 1.0)
	zombie.global_position = HERE
	await wait_physics_frames(3)
	assert_almost_eq(_speed_share(zombie), 0.5, 0.001, "not held again")


func test_it_leaves_no_carrots() -> void:
	skill.patch_duration = 0.3
	await _plant()
	await wait_physics_frames(30)
	assert_eq(find_children("*", "LeftBehindCarrot", false, false).size(), 0)


func test_who_leaves_it_walks_at_full_speed_again() -> void:
	var zombie := Fixture.zombie_at(self, HERE, true)
	await _plant()
	zombie.global_position = HERE + Vector3(0.0, 0.0, 4.0)
	await wait_physics_frames(3)
	assert_eq(_speed_share(zombie), 1.0)


func test_its_end_lets_go_of_everyone_and_so_does_a_level_change() -> void:
	var zombie := Fixture.zombie_at(self, HERE, true)
	skill.patch_duration = 0.2
	await _plant()
	assert_almost_eq(_speed_share(zombie), 0.5, 0.001)
	await wait_physics_frames(15)
	assert_eq(_speed_share(zombie), 1.0)
	assert_eq(_lying().size(), 0)
	skill.patch_duration = 8.0
	await _plant()
	assert_almost_eq(_speed_share(zombie), 0.5, 0.001)
	for patch in _patches():
		patch.free()
	assert_eq(_speed_share(zombie), 1.0)


func test_an_enemy_freed_on_it_is_forgotten() -> void:
	var zombie := Fixture.zombie_at(self, HERE, true)
	await _plant()
	zombie.free()
	await wait_physics_frames(3)
	assert_eq(_lying().size(), 1)


func test_a_new_one_replaces_the_one_before() -> void:
	await _plant()
	await _plant(Vector3(-4.0, 0.0, 0.0))
	assert_eq(_lying().size(), 1)
	assert_almost_eq(_lying()[0].global_position, Vector3(-4.0, 0.0, 0.0), Vector3.ONE * 0.01)


func test_an_aim_in_a_wall_goes_to_the_nearest_floor() -> void:
	await wait_physics_frames(2)
	assert_almost_eq(skill.spot_for(HERE, 6.0), HERE, Vector3.ONE * 0.01)
	player.global_position = Vector3(8.0, 0.0, 0.0)
	assert_almost_eq(skill.spot_for(Vector3(5.0, 0.0, 0.0), 6.0), Vector3(2.0, 0.0, 0.0), Vector3.ONE * 0.05)


func test_the_aim_marker_ring_is_as_big_as_the_patch() -> void:
	await wait_physics_frames(2)
	var ring: TorusMesh = (player.get_node("AimMarker/Spot") as MeshInstance3D).mesh
	player.show_aim(skill, HERE, false)
	assert_almost_eq(ring.outer_radius, 1.8, 0.001)
	player.show_aim(player.get_node("Skills/Burrow") as Skill, HERE, false)
	assert_almost_eq(ring.outer_radius, 0.42, 0.001)


func test_an_enemy_pushed_off_while_held_is_not_held_for_the_rest_later() -> void:
	assert_true(Fixture.take(skill, "Grabbing roots"))
	var zombie := Fixture.zombie_at(self, HERE, true)
	await _plant()
	zombie.global_position = HERE + Vector3(0.0, 0.0, 4.0)
	await wait_seconds(1.6)
	zombie.global_position = HERE
	await wait_physics_frames(3)
	assert_almost_eq(_speed_share(zombie), 0.5, 0.001)


func test_ripe_carrots_burst_one_by_one_as_the_bed_ends_and_a_picked_one_does_not() -> void:
	assert_true(Fixture.take(skill, "Ripe"))
	await _plant()
	await wait_seconds(4.2)
	var carrots := find_children("*", "LeftBehindCarrot", false, false)
	assert_eq(carrots.size(), 3)
	(carrots[0] as LeftBehindCarrot).collect(player)
	player.health.damage(50.0)
	var zombie := Fixture.zombie_at(self, HERE, true)
	await wait_physics_frames(2)
	_lying()[0].end()
	await wait_seconds(0.6)
	assert_eq(zombie.health.current, zombie.health.max_health - 40.0)
	assert_eq(player.health.current, player.health.max_health - 40.0, "each heals")
	for smash in find_children("*", "CarrotSmash", false, false):
		smash.free()


func test_nettles_sting_who_is_on_the_bed_every_second_and_push_nobody() -> void:
	assert_true(Fixture.take(skill, "Nettles"))
	var on := Fixture.zombie_at(self, HERE, true)
	var off := Fixture.zombie_at(self, HERE + Vector3(0.0, 0.0, 4.0), true)
	await _plant()
	await wait_seconds(1.7)
	assert_eq(on.health.current, on.health.max_health - 16.0)
	assert_eq(off.health.current, off.health.max_health)
	assert_almost_eq(on.global_position, HERE, Vector3.ONE * 0.01)


func test_nettles_do_not_sting_through_a_wall() -> void:
	assert_true(Fixture.take(skill, "Nettles"))
	var behind := Fixture.zombie_at(self, HERE + Vector3(1.5, 0.0, 0.0), true)
	Fixture.wall_at(self, HERE + Vector3(1.0, 0.5, 0.0), Vector3(0.2, 1.0, 4.0))
	await _plant()
	await wait_seconds(0.7)
	assert_eq(behind.health.current, behind.health.max_health)
