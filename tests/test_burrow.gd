extends GutTest
## Burrow (.scratch/burrow/spec.md): it takes the player's Character underground, to the Landing spot of
## its Aim, and up again. Underground nothing hits it, it does nothing else and an Enemy that chased it
## has lost it. On a floor of its own, 20 by 20 around the origin.

const Fixture := preload("res://tests/fixture.gd")
const Floor := preload("res://tests/floor.gd")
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
	player.skill_bar.set_skill(2, burrow)
	await wait_physics_frames(2) # the physics world learns where everyone stands


func after_each() -> void:
	await Floor.remove(self, _floor) # first: a Skill still under way leaves things while this waits
	for earth in find_children("*", "DugEarth", false, false):
		earth.free()
	Fixture.free_thrown(self)


func _dig(aim: Vector3) -> void:
	assert_true(burrow.try_activate(aim, player.activation_modifiers()))


func test_it_pops_up_at_the_spot_it_is_aimed_at() -> void:
	_dig(Vector3(2.0, 0.0, 3.0))
	assert_true(player.is_underground)
	assert_almost_eq(player.global_position, Vector3.ZERO, Vector3.ONE * 0.001, "digging in where it stood")
	await wait_physics_frames(WHOLE)
	assert_false(player.is_underground)
	assert_almost_eq(player.global_position, Vector3(2.0, 0.0, 3.0), Vector3.ONE * 0.01)
	assert_false((burrow.get_node("Head") as Node3D).visible)


func test_a_spot_past_its_range_is_cut_to_it() -> void:
	_dig(Vector3(9.0, 0.0, 0.0))
	await wait_physics_frames(WHOLE)
	assert_almost_eq(player.global_position, Vector3(6.0, 0.0, 0.0), Vector3.ONE * 0.01)


## How many physics frames a burrow along `aim` takes.
func _frames(aim: Vector3) -> int:
	burrow.cool_down(10.0)
	_dig(aim)
	var began := Engine.get_physics_frames()
	var up: Array[int] = []
	player.came_up.connect(func() -> void: up.append(Engine.get_physics_frames()), CONNECT_ONE_SHOT)
	await wait_physics_frames(WHOLE)
	return up[0] - began


func test_a_shorter_way_takes_less_time_underground() -> void:
	var whole: int = await _frames(Vector3(6.0, 0.0, 0.0))
	var half: int = await _frames(Vector3(-3.0, 0.0, 0.0))
	assert_almost_eq(whole, 48, 3, "0.2 + 0.3 + 0.3 s")
	assert_almost_eq(whole - half, 9, 3, "0.15 s less")


func test_a_tap_goes_its_whole_range_along_facing_and_not_to_an_enemy() -> void:
	Fixture.zombie_at(self, Vector3(3.0, 0.0, 1.0), true) # where auto-aim would point
	await wait_physics_frames(2)
	player.skill_bar.press(2)
	await wait_physics_frames(WHOLE)
	assert_almost_eq(player.global_position, Vector3(6.0, 0.0, 0.0), Vector3.ONE * 0.01)


func test_it_goes_under_a_wall_and_the_marker_shows_where_it_pops_up() -> void:
	Fixture.wall_at(self, Vector3(3.0, 0.5, 0.0), Vector3(1.0, 1.0, 6.0))
	await wait_physics_frames(2)
	player.show_aim(burrow, Vector3(3.4, 0.0, 0.0), false) # in the wall, nearer its far side
	var shown := (player.get_node("AimMarker/Spot") as Node3D).position
	assert_gt(shown.x, 3.5, "past the wall")
	_dig(Vector3(3.4, 0.0, 0.0))
	await wait_physics_frames(WHOLE)
	assert_almost_eq(player.global_position, shown, Vector3.ONE * 0.01)


func test_the_marker_follows_the_spot_while_the_player_walks_and_the_thumb_holds_still() -> void:
	Fixture.wall_at(self, Vector3(3.0, 0.5, 0.0), Vector3(1.0, 1.0, 6.0))
	await wait_physics_frames(2)
	player.show_aim(burrow, Vector3(1.5, 0.0, 0.0), false)
	player.set_physics_process(true)
	player.global_position = Vector3(1.4, 0.0, 0.0) # as if it walked there: the aim is in the wall now
	await wait_physics_frames(2)
	var shown := (player.get_node("AimMarker/Spot") as Node3D).position
	assert_almost_eq(shown, burrow.spot_for(Vector3(1.5, 0.0, 0.0), 6.0), Vector3.ONE * 0.01)
	assert_lt(shown.x, 1.4, "before the wall")


func test_it_dives_turned_the_way_it_goes() -> void:
	var camera: Camera3D = add_child_autofree(Camera3D.new()) # it looks along -z, so +x is to its right
	camera.make_current()
	player.face_toward(Vector3.RIGHT)
	assert_gt(player.standee._facing, 0.0)
	player.skill_bar.press(2, Vector3(-4.0, 0.0, 0.0))
	await wait_physics_frames(2)
	assert_true(player.is_underground)
	assert_lt(player.standee._facing, 0.0)


func test_over_the_void_the_character_does_not_show() -> void:
	var far: NavigationRegion3D = await Floor.add(self, [Rect2(13.0, -10, 10, 20)])
	player.global_position = Vector3(9.0, 0.0, 0.0)
	_dig(Vector3(5.0, 0.0, 0.0))
	var hidden_over: Array[bool] = []
	while player.is_underground:
		await wait_physics_frames(1)
		if player.global_position.x > 10.5 and player.global_position.x < 12.5:
			hidden_over.append(not player.standee.visible)
	assert_gt(hidden_over.size(), 0)
	assert_does_not_have(hidden_over, false)
	assert_true(player.standee.visible)
	assert_almost_eq(player.global_position.x, 14.0, 0.01)
	await Floor.remove(self, far)


func test_nothing_hits_it_underground() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(0.8, 0.0, 0.0), true)
	var swing: Skill = zombie.skills[0]
	await wait_physics_frames(2)
	_dig(Vector3(-5.0, 0.0, 0.0))
	await wait_physics_frames(3) # still digging in, within reach
	assert_lt(player.global_position.length(), 0.01)
	swing.try_activate(Vector3.LEFT, [])
	assert_eq(player.health.current, 100.0)
	await wait_physics_frames(WHOLE)
	player.global_position = Vector3.ZERO
	await wait_physics_frames(2)
	swing.cool_down(10.0)
	swing.try_activate(Vector3.LEFT, [])
	assert_lt(player.health.current, 100.0, "up again, the same swing hits")


func test_it_activates_nothing_else_until_it_is_up() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	_dig(Vector3.RIGHT)
	assert_false(attack.can_activate())
	assert_false(attack.try_activate(Vector3.RIGHT, []))
	await wait_physics_frames(WHOLE)
	assert_true(attack.can_activate())


func test_it_picks_up_no_carrot_on_the_way() -> void:
	player.health.damage(50.0)
	for x: float in [3.0, 6.0]:
		var carrot := (load("res://skills/carrot_throw/left_behind_carrot.tscn") as PackedScene).instantiate() as Node3D
		carrot.position = Vector3(x, 0.0, 0.0)
		add_child(carrot)
	await wait_physics_frames(2)
	_dig(Vector3(6.0, 0.0, 0.0))
	await wait_physics_frames(WHOLE)
	assert_eq(player.health.current, 55.0, "only the one where it popped up")


func test_an_enemy_that_chased_it_stands_with_a_mark_until_shortly_after_it_is_up() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0))
	(zombie.get_node("Chase") as Chase).path_height_offset = 0.0 # this floor lies at 0, a baked one at 0.2
	var mark: Node3D = zombie.get_node("LostMark")
	await wait_physics_frames(20)
	assert_lt(zombie.global_position.x, 3.95, "it chases")
	assert_false(mark.visible)
	_dig(Vector3(-5.0, 0.0, 0.0))
	await wait_physics_frames(2)
	var stood := zombie.global_position
	assert_true(mark.visible)
	while player.is_underground:
		await wait_physics_frames(1)
	assert_true(mark.visible, "not at once")
	assert_almost_eq(zombie.global_position, stood, Vector3.ONE * 0.05)
	await wait_physics_frames(45)
	assert_false(mark.visible)
	assert_lt(zombie.global_position.x, stood.x - 0.1, "it chases again")


func test_an_enemy_it_passes_under_doesnt_notice_it() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(0.0, 0.0, 8.0)) # its Aggro radius is 6
	player.global_position = Vector3(-7.0, 0.0, 6.0) # out of it on both sides
	await wait_physics_frames(3)
	burrow.range = 14.0
	_dig(Vector3(14.0, 0.0, 0.0))
	await wait_physics_frames(WHOLE)
	assert_almost_eq(player.global_position.x, 7.0, 0.01)
	assert_null(zombie._target)


func test_coming_up_early_ends_it_there() -> void:
	_dig(Vector3(6.0, 0.0, 0.0))
	await wait_physics_frames(20) # tunnelling
	player.come_up()
	player.global_position = Vector3(-4.0, 0.0, 0.0) # as a Level change puts it on the Entrance
	await wait_physics_frames(WHOLE)
	assert_almost_eq(player.global_position, Vector3(-4.0, 0.0, 0.0), Vector3.ONE * 0.001)
	assert_ne(player.collision_layer, 0)
	assert_false((burrow.get_node("Head") as Node3D).visible)


func test_dying_underground_leaves_it_dead_and_restored_it_can_be_hit() -> void:
	_dig(Vector3(6.0, 0.0, 0.0))
	await wait_physics_frames(20)
	player.health.damage(1000.0)
	assert_false(player.is_underground)
	assert_eq(player.hurtbox.collision_layer, 0, "dead")
	player.health.restore()
	assert_ne(player.hurtbox.collision_layer, 0)


func test_it_neither_uses_nor_gives_super_carrots() -> void:
	player.super_carrots.gain(2)
	_dig(Vector3.RIGHT)
	await wait_physics_frames(WHOLE)
	assert_eq(player.super_carrots.held, 2)


func test_its_holes_and_ridge_are_gone_after_a_while() -> void:
	_dig(Vector3(6.0, 0.0, 0.0))
	await wait_physics_frames(35)
	assert_gt(find_children("*", "DugEarth", false, false).size(), 10)
	await wait_seconds(2.0)
	assert_eq(find_children("*", "DugEarth", false, false).size(), 0)
