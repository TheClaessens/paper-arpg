extends GutTest
## Leap: puts its Character on the Landing spot of the spot it is aimed at, within its Range of 6,
## at once, and bursts there (25 Damage, radius 2, in red) as its Standee comes down. It never
## lands in a wall or off the floor. Once at one place: a Support that bursts on landing adds no
## second Burst. The aim marker shows where it will really land, as wide as its Burst. Kick off
## bursts where it left too; Long leap goes twice as far with half the Burst. War cry, Melee,
## shortens its Cooldown. A tap with no drag leaps at the nearest Enemy ahead in Range, or its whole
## Range along Facing; the Console aims it at an offset.

const PlayerScene := preload("res://characters/player/player.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")
const Floor := preload("res://tests/floor.gd")

var player: Player
var leap: Leap
var floor: NavigationRegion3D
var rings: Array[Burst] = [] # every ring a Burst put in the test's node, as each enters


func before_all() -> void:
	child_entered_tree.connect(func(node: Node) -> void:
		if node is Burst:
			rings.append(node as Burst))


func before_each() -> void:
	rings.clear()
	floor = await Floor.add(self, [Rect2(-20, -20, 40, 40)]) # a Landing spot is always on floor
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on
	leap = player.get_node("Skills/Leap")


func after_each() -> void:
	Engine.time_scale = 1.0 # a Burst's impact freezes the world
	for node: Node in find_children("*", "Burst", false, false) + find_children("*", "LeapAnimation", false, false):
		node.free()
	await Floor.remove(self, floor)


func _zombie_at(x: float, z := 0.0) -> Enemy:
	var zombie: Enemy = ZombieScene.instantiate()
	add_child_autofree(zombie)
	zombie.global_position = Vector3(x, 0.0, z)
	return zombie


func _wall_at(x: float, z := 0.0) -> void:
	var wall := StaticBody3D.new() # on the world layer, as walls are
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	add_child_autofree(wall)
	wall.global_position = Vector3(x, 0.5, z)


func _choose(index: int) -> void:
	player.build.points += 1
	assert_eq(player.build.raise_skill_level(leap).refusal, "")
	player.build.choose_branch(leap, 0, leap.forks[0].branches[index])


func _leap(aim: Vector3, modifiers: Array[Modifier] = []) -> void:
	assert_true(leap.try_activate(aim, player.activation_modifiers() + modifiers))


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func test_it_lands_at_once_and_bursts_as_the_standee_comes_down() -> void:
	var zombie := _zombie_at(4.0, 1.2)
	await wait_physics_frames(2)
	_leap(Vector3(4.0, 0.0, 0.0))
	assert_almost_eq(_flat(player.global_position), Vector2(4.0, 0.0), Vector2.ONE * 0.06, "on the spot at once")
	assert_gt(player.standee.card_offset.y, 0.5, "the Standee is still in the air")
	assert_eq(rings.size(), 0, "no Burst before the coming down")
	await wait_seconds(0.3)
	assert_eq(player.standee.card_offset, Vector3.ZERO, "down")
	assert_eq(rings.size(), 1)
	assert_almost_eq(rings[0].scale.x, 2.0, 0.001, "its Burst radius")
	assert_eq((rings[0].material_override as ShaderMaterial).get_shader_parameter("color") as Color,
			ThemeDB.get_project_theme().get_color(&"leap", &"SkillColour"), "in Leap's red")
	assert_eq(zombie.health.current, zombie.health.max_health - 25.0)


# A Level change takes what the player's Skills left in the world out of the tree (see
# Game.change_level()), a leap's animation mid-fall included.
func test_an_animation_taken_out_mid_fall_puts_the_card_down() -> void:
	await wait_physics_frames(2)
	_leap(Vector3(4.0, 0.0, 0.0))
	assert_gt(player.standee.card_offset.y, 0.5, "the Standee is still in the air")
	var animation: Node = find_children("*", "LeapAnimation", false, false)[0]
	remove_child(animation)
	animation.queue_free()
	assert_eq(player.standee.card_offset, Vector3.ZERO, "down")
	await wait_seconds(0.3)
	assert_eq(rings.size(), 0, "a leap that never came down doesn't burst")


func test_it_bursts_on_its_landing_spot_even_if_the_character_walked_on() -> void:
	_leap(Vector3(4.0, 0.0, 0.0))
	player.global_position = Vector3(4.0, 0.0, 3.0) # walked on during the fall
	await wait_seconds(0.3)
	assert_almost_eq(_flat(rings[0].global_position), Vector2(4.0, 0.0), Vector2.ONE * 0.06)


func test_leaping_again_mid_fall_lands_the_first_burst_where_it_landed() -> void:
	_leap(Vector3(4.0, 0.0, 0.0))
	leap.cooldown_left = 0.0
	_leap(Vector3(0.0, 0.0, 4.0))
	assert_eq(rings.size(), 1, "the first came down at once")
	assert_almost_eq(_flat(rings[0].global_position), Vector2(4.0, 0.0), Vector2.ONE * 0.06)


func test_leaping_again_mid_fall_keeps_the_card_on_the_new_arc() -> void:
	_leap(Vector3(4.0, 0.0, 0.0))
	var first: Node = find_children("*", "LeapAnimation", false, false)[0]
	leap.cooldown_left = 0.0
	_leap(Vector3(0.0, 0.0, 4.0))
	await first.tree_exited
	assert_gt(player.standee.card_offset.y, 0.5, "still in the air once the first has gone")


func test_it_goes_no_farther_than_its_range() -> void:
	_leap(Vector3(10.0, 0.0, 0.0))
	assert_almost_eq(_flat(player.global_position), Vector2(6.0, 0.0), Vector2.ONE * 0.06)


func test_it_never_lands_in_a_wall_or_off_the_floor() -> void:
	_wall_at(3.0)
	await wait_physics_frames(2)
	_leap(Vector3(3.0, 0.0, 0.0))
	var x := player.global_position.x
	assert_false(x > 2.5 and x < 3.5, "not inside the wall, a unit wide at 3: %.2f" % x)
	player.global_position = Vector3(17.0, 0.0, 0.0)
	leap.cooldown_left = 0.0
	_leap(Vector3(6.0, 0.0, 0.0))
	assert_true(LandingSpot.on_floor(get_tree().root.world_3d, player.global_position), "on the floor")
	assert_lt(player.global_position.x, 20.01, "not past its edge at 20")


func test_a_support_that_bursts_on_landing_adds_no_second_burst() -> void:
	var zombie := _zombie_at(4.0, 1.2)
	var landing_burst := Modifier.new()
	var trigger := Trigger.new()
	trigger.when = Trigger.When.LANDING
	trigger.burst = true
	landing_burst.triggers = [trigger]
	await wait_physics_frames(2)
	_leap(Vector3(4.0, 0.0, 0.0), [landing_burst])
	await wait_seconds(0.3)
	assert_eq(rings.size(), 1, "a Skill bursts once at one place")
	assert_eq(zombie.health.current, zombie.health.max_health - 25.0, "hit once")


func test_the_aim_marker_shows_where_it_lands_as_wide_as_its_burst() -> void:
	_wall_at(3.0)
	await wait_physics_frames(2)
	player.show_aim(leap, Vector3(10.0, 0.0, 0.0), false)
	var spot: Node3D = player.get_node("AimMarker/Spot")
	assert_almost_eq(_flat(spot.position), Vector2(6.0, 0.0), Vector2.ONE * 0.06, "brought within its Range")
	assert_almost_eq(spot.scale.x, 2.0 / (player.get_node("AimMarker") as AimMarker).spot_size, 0.001, "its Burst radius")
	player.show_aim(leap, Vector3(2.9, 0.0, 0.0), false) # into the wall, short of its middle
	assert_lt(spot.position.x, 2.6, "where it really lands: before the wall")


func test_kick_off_bursts_where_it_left_too() -> void:
	_choose(0)
	var by_start := _zombie_at(-1.2)
	await wait_physics_frames(2)
	_leap(Vector3(5.0, 0.0, 0.0))
	assert_eq(by_start.health.current, by_start.health.max_health - 25.0, "hit as it leaves")
	await wait_seconds(0.3)
	assert_eq(rings.size(), 2, "where it left and where it landed")


func test_long_leap_goes_twice_as_far_with_half_the_burst() -> void:
	_choose(1)
	_leap(Vector3(20.0, 0.0, 0.0))
	assert_almost_eq(_flat(player.global_position), Vector2(12.0, 0.0), Vector2.ONE * 0.06)
	await wait_seconds(0.3)
	assert_almost_eq(rings[0].scale.x, 1.0, 0.001)


func test_war_cry_shortens_its_cooldown() -> void:
	var war_cry: WarCry = player.get_node("Skills/WarCry")
	assert_almost_eq(leap.snapshot([war_cry.gives]).number(Skill.COOLDOWN), 2.5, 0.001, "Melee: 50% reduced")


func test_a_tap_leaps_at_the_nearest_enemy_ahead_or_along_facing() -> void:
	player.skill_bar.set_skill(1, leap)
	player.facing = Vector3.RIGHT
	player.skill_bar.press(1) # no aim: the player aims it
	await wait_physics_frames(2)
	assert_almost_eq(_flat(player.global_position), Vector2(6.0, 0.0), Vector2.ONE * 0.06, "its whole Range along Facing")
	player.global_position = Vector3.ZERO
	leap.cooldown_left = 0.0
	var zombie := _zombie_at(3.5)
	await wait_physics_frames(2)
	player.skill_bar.press(1)
	await wait_physics_frames(2)
	assert_between(player.global_position.x, 2.0, 3.3, "beside the Enemy, not on it")
	assert_almost_eq(player.global_position.z, 0.0, 0.06)
	assert_true(is_instance_valid(zombie))


func test_the_console_aims_it_at_an_offset() -> void:
	assert_eq(Console.execute("bar 2 Leap"), "bar 2 Leap")
	Console.execute("activate 2 0 3")
	await wait_physics_frames(2)
	assert_almost_eq(_flat(player.global_position), Vector2(0.0, 3.0), Vector2.ONE * 0.06)
