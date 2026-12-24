extends GutTest
## Carrot Rain (.scratch/carrot-rain/spec.md): carrots fall on a spot, each a Hit of its own. A Super
## carrot makes the zone wider, once a Node lets it use them. On a floor of its own, 20 by 20 around the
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
	_floor = await Floor.add(self, [Rect2(-10, -10, 20, 20)])
	player = Fixture.player(self)
	player.facing = Vector3.RIGHT
	skill = player.get_node("Skills/CarrotRain")


func after_each() -> void:
	for rain in find_children("*", "Rain", false, false):
		rain.free()
	await Floor.remove(self, _floor)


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


## Gives the Skill a tree of one Node that lets it use Super carrots, without its point.
func _node_for_super_carrots() -> TreeNode:
	var lets := Modifier.new()
	lets.switches_on_super_carrot = true
	var node := TreeNode.new()
	node.connections = [Connection.new()] # from the Skill
	node.modifiers = [lets]
	skill.tree = SkillTree.new([node])
	return node


func test_with_a_node_for_it_a_super_carrot_makes_the_zone_wider_with_more_carrots() -> void:
	var node := _node_for_super_carrots()
	skill.hit_radius = 6.0
	player.super_carrots.gain(3)
	var zombie := _target(HERE)
	assert_false(skill.uses_super_carrot(), "the Node holds no point yet")
	assert_true(skill.invest(node))
	assert_almost_eq(skill.spot_radius(), 2.25, 0.001, "the aim marker shows it before")
	await _let_it_rain()
	assert_eq(player.super_carrots.held, 2, "one spent")
	assert_eq(_hits(zombie), 12)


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
