extends GutTest
## Carrot Rain (.scratch/carrot-rain/spec.md): carrots fall on a spot, each a Hit of its own. A Super
## carrot makes the zone wider, once a Node lets it use them. Its other Nodes (.scratch/five-trees/spec.md)
## leave carrots or let one giant one fall. On a floor of its own, 20 by 20 around the
## origin.

const Fixture := preload("res://tests/fixture.gd")
const Floor := preload("res://tests/floor.gd")
const HERE := Vector3(4.0, 0.0, 0.0)
## Longer than a whole rain, in physics frames.
const WHOLE := 100

var player: Player
var skill: CarrotRain
var _floor: NavigationRegion3D


func before_each() -> void:
	seed(1) # where carrots land is luck, and a Storm cloud can miss by it: about 1 run in 30 did
	_floor = await Floor.add(self, [Rect2(-10, -10, 20, 20)])
	player = Fixture.player(self)
	player.facing = Vector3.RIGHT
	skill = player.get_node("Skills/CarrotRain")


func after_each() -> void:
	await Floor.remove(self, _floor) # first: a Skill still under way leaves things while this waits
	for rain in find_children("*", "Rain", false, false):
		rain.free()
	for crater in find_children("*", "Patch", false, false):
		crater.free()
	for smash in find_children("*", "CarrotSmash", false, false):
		smash.free()
	Fixture.free_thrown(self)


func _let_it_rain(aim := HERE) -> void:
	await wait_physics_frames(2) # the physics world learns where everyone stands
	assert_true(skill.try_activate(aim, player.activation_modifiers()))
	await wait_physics_frames(WHOLE)


## A zombie standing at `at` that no rain here kills.
func _target(at: Vector3) -> Enemy:
	var zombie := Fixture.zombie_at(self, at, true)
	zombie.health.max_health = 10000.0
	zombie.health.heal(10000.0)
	return zombie


func _hits(zombie: Enemy) -> int:
	return roundi((zombie.health.max_health - zombie.health.current) / 25.0)


func test_each_carrot_near_enough_hits_and_none_far_off() -> void:
	skill.hit_radius = 4.0 # every carrot reaches the middle
	var near := _target(HERE)
	var far := _target(HERE + Vector3(0.0, 0.0, 6.5))
	await _let_it_rain()
	assert_eq(_hits(near), 6)
	assert_eq(_hits(far), 0)
	assert_eq(find_children("*", "Rain", false, false).size(), 0, "gone once it has fallen")


func test_it_leaves_no_carrots() -> void:
	await _let_it_rain()
	assert_eq(find_children("*", "LeftBehindCarrot", false, false).size(), 0)


func test_it_spends_no_super_carrot_by_itself() -> void:
	skill.hit_radius = 6.0
	player.super_carrots.gain(3)
	var zombie := _target(HERE)
	assert_false(skill.uses_super_carrot())
	assert_almost_eq(skill.spot_radius(), 1.5, 0.001)
	await _let_it_rain()
	assert_eq(player.super_carrots.held, 3)
	assert_eq(_hits(zombie), 6)


func test_with_golden_rain_a_super_carrot_makes_the_zone_wider_with_more_carrots() -> void:
	skill.hit_radius = 6.0
	player.super_carrots.gain(3)
	var zombie := _target(HERE)
	assert_true(Fixture.take(skill, "Golden rain"))
	assert_almost_eq(skill.spot_radius(), 2.25, 0.001, "the aim marker shows it before")
	await _let_it_rain()
	assert_eq(player.super_carrots.held, 2, "one spent")
	assert_eq(_hits(zombie), 12)


func test_with_planted_rain_two_carrots_stay_where_they_landed() -> void:
	assert_true(Fixture.take(skill, "Planted rain"))
	await _let_it_rain()
	var left := find_children("*", "LeftBehindCarrot", false, false)
	assert_eq(left.size(), 2)
	for carrot: Node3D in left:
		assert_lt(carrot.global_position.distance_to(HERE), 1.51)


func test_the_big_one_hits_the_whole_zone_once_and_leaves_what_stays_around_it() -> void:
	assert_true(Fixture.take(skill, "The big one"))
	assert_true(Fixture.take(skill, "Planted rain"))
	var edge := _target(HERE + Vector3(1.4, 0.0, 0.0))
	var out := _target(HERE + Vector3(0.0, 0.0, 2.2))
	await _let_it_rain()
	assert_eq(edge.health.max_health - edge.health.current, 120.0)
	assert_eq(out.health.current, out.health.max_health)
	assert_eq(find_children("*", "LeftBehindCarrot", false, false).size(), 2)


func test_with_the_big_one_a_super_carrot_lets_two_giant_ones_fall() -> void:
	assert_true(Fixture.take(skill, "The big one"))
	assert_true(Fixture.take(skill, "Golden rain"))
	player.super_carrots.gain(1)
	var zombie := _target(HERE + Vector3(0.0, 0.0, 2.2))
	await _let_it_rain()
	await wait_seconds(0.5)
	assert_eq(zombie.health.max_health - zombie.health.current, 240.0)


func test_every_carrot_lands_in_the_zone_on_open_ground() -> void:
	player.global_position = Vector3(6.0, 0.0, 0.0) # half the zone is off the floor
	skill.carrots = 20.0
	await wait_physics_frames(2)
	assert_true(skill.try_activate(HERE, player.activation_modifiers()))
	await wait_physics_frames(3)
	var rain: Rain = find_children("*", "Rain", false, false)[0]
	assert_eq(rain.landing_spots().size(), 20)
	for spot in rain.landing_spots():
		assert_lt(spot.distance_to(Vector3(10.0, 0.0, 0.0)), 1.51)
		assert_true(LandingSpot.on_open_ground(player.get_world_3d(), spot))


func test_a_carrot_never_lands_in_or_past_a_thick_wall_at_the_zones_edge() -> void:
	Fixture.wall_at(self, Vector3(5.5, 0.5, 0.0), Vector3(2.0, 1.0, 6.0)) # from 4.5 to 6.5
	skill.carrots = 20.0
	await wait_physics_frames(2)
	assert_true(skill.try_activate(HERE, player.activation_modifiers()))
	await wait_physics_frames(3)
	var rain: Rain = find_children("*", "Rain", false, false)[0]
	assert_eq(rain.landing_spots().size(), 20)
	for spot in rain.landing_spots():
		assert_lt(spot.x, 4.51)


func test_nobody_behind_a_wall_is_hit() -> void:
	skill.rain_radius = 0.0
	skill.hit_radius = 3.0
	Fixture.wall_at(self, HERE + Vector3(1.0, 0.5, 0.0), Vector3(0.2, 1.0, 6.0))
	var behind := _target(HERE + Vector3(2.0, 0.0, 0.0))
	var before := _target(HERE + Vector3(0.0, 0.0, 1.0))
	await _let_it_rain()
	assert_eq(_hits(behind), 0)
	assert_eq(_hits(before), 6)


func test_it_falls_on_when_its_character_is_gone() -> void:
	skill.hit_radius = 4.0
	var zombie := _target(HERE)
	await wait_physics_frames(2)
	assert_true(skill.try_activate(HERE, player.activation_modifiers()))
	await wait_physics_frames(2)
	player.free()
	await wait_physics_frames(WHOLE)
	assert_eq(_hits(zombie), 6)


func test_storm_cloud_follows_the_nearest_enemy() -> void:
	assert_true(Fixture.take(skill, "Storm cloud"))
	var zombie := _target(HERE + Vector3(0.0, 0.0, 4.0)) # out of the zone
	await _let_it_rain()
	assert_gt(_hits(zombie), 0)


func test_storm_cloud_stays_with_nobody_near() -> void:
	assert_true(Fixture.take(skill, "Storm cloud"))
	assert_true(skill.try_activate(HERE, player.activation_modifiers()))
	await wait_physics_frames(20)
	var rain: Rain = find_children("*", "Rain", false, false)[0]
	assert_almost_eq(rain.global_position, HERE, Vector3.ONE * 0.01)


func test_crater_slows_who_is_where_a_carrot_landed_for_three_seconds() -> void:
	assert_true(Fixture.take(skill, "Crater"))
	var zombie := _target(HERE + Vector3(0.5, 0.0, 0.0))
	await _let_it_rain()
	var movement: Movement = zombie.get_node("Movement")
	assert_almost_eq(movement.top_speed() / movement.speed, 0.6, 0.001)
	await wait_seconds(3.2)
	assert_eq(movement.top_speed() / movement.speed, 1.0)


func test_storm_cloud_goes_for_the_enemy_in_sight_and_not_the_nearer_one_behind_a_wall() -> void:
	assert_true(Fixture.take(skill, "Storm cloud"))
	_target(HERE + Vector3(2.0, 0.0, 0.0))
	Fixture.wall_at(self, HERE + Vector3(1.0, 0.5, 0.0), Vector3(0.2, 1.0, 4.0))
	var seen := _target(HERE + Vector3(0.0, 0.0, 4.0))
	await _let_it_rain()
	assert_gt(_hits(seen), 0)


func test_storm_cloud_passes_over_a_barrel() -> void:
	assert_true(Fixture.take(skill, "Storm cloud"))
	var zombie := _target(HERE + Vector3(0.0, 0.0, 4.0))
	Fixture.wall_at(self, HERE + Vector3(0.0, 0.24, 2.0), Vector3(0.52, 0.48, 0.52))
	await _let_it_rain()
	assert_gt(_hits(zombie), 0)
