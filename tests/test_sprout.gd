extends GutTest
## Sprout (.scratch/sprout/spec.md): it grows an Ally that fights along with the player's Character for a
## while, a bigger one for a Super carrot. Enemies go for whichever of the two is nearer. On a floor of its
## own, 20 by 20 around the origin.

const Fixture := preload("res://tests/fixture.gd")
const Floor := preload("res://tests/floor.gd")
## Longer than an Ally takes to come up, in physics frames.
const UP := 25

var player: Player
var sprout: Sprout
var _floor: NavigationRegion3D


func before_each() -> void:
	_floor = await Floor.add(self, [Rect2(-10, -10, 20, 20)])
	player = Fixture.player(self)
	player.facing = Vector3.RIGHT
	sprout = player.get_node("Skills/Sprout")
	await wait_physics_frames(2) # the physics world learns where everyone stands


func after_each() -> void:
	await Floor.remove(self, _floor) # first: a Skill still under way leaves things while this waits
	for left in _allies() + find_children("*", "DugEarth", false, false) + find_children("*", "Burst", false, false):
		left.free()
	Fixture.free_thrown(self)


func _allies() -> Array[Node]:
	return find_children("*", "Ally", false, false)


## Grows an Ally at `aim` from the player's Character, up and standing after UP frames.
func _grow(aim := Vector3(2.0, 0.0, 0.0)) -> Ally:
	sprout.cool_down(100.0)
	assert_true(sprout.try_activate(aim, player.activation_modifiers()))
	for ally in sprout._grown:
		(ally.get_node("Chase") as Chase).path_height_offset = 0.0 # this floor lies at 0, a baked one at 0.2
	return sprout._grown[0]


func test_it_comes_up_where_it_is_aimed_and_nothing_hits_it_until_then() -> void:
	var ally := _grow(Vector3(2.0, 0.0, 3.0))
	assert_almost_eq(ally.global_position, Vector3(2.0, 0.0, 3.0), Vector3.ONE * 0.01)
	assert_true(ally.is_underground)
	assert_eq(ally.hurtbox.collision_layer, 0)
	await wait_physics_frames(UP)
	assert_false(ally.is_underground)
	assert_true(ally.hurtbox.is_of(Faction.Id.PLAYER))


func test_a_spot_past_its_range_is_cut_to_it_and_one_in_a_wall_moves_out_of_it() -> void:
	assert_almost_eq(sprout.spot_for(Vector3(9.0, 0.0, 0.0), 5.0), Vector3(5.0, 0.0, 0.0), Vector3.ONE * 0.01)
	Fixture.wall_at(self, Vector3(3.0, 0.5, 0.0), Vector3(1.0, 1.0, 4.0))
	await wait_physics_frames(2)
	assert_almost_eq(sprout.spot_for(Vector3(2.8, 0.0, 0.0), 5.0).x, 2.5, 0.1, "before it")


func test_a_tap_grows_it_close_by_on_the_way_to_the_nearest_enemy() -> void:
	Fixture.zombie_at(self, Vector3(3.0, 0.0, 3.0), true)
	await wait_physics_frames(2)
	player.skill_bar.press(3)
	await wait_physics_frames(1)
	assert_almost_eq((_allies()[0] as Ally).global_position, Vector3(1.0, 0.0, 1.0).normalized() * 1.6, Vector3.ONE * 0.05)


func test_a_drag_picks_the_spot() -> void:
	player.skill_bar.press(3, Vector3(0.0, 0.0, -4.0))
	await wait_physics_frames(1)
	assert_almost_eq((_allies()[0] as Ally).global_position, Vector3(0.0, 0.0, -4.0), Vector3.ONE * 0.05)


func test_it_lives_ten_seconds_and_is_then_gone() -> void:
	var ally := _grow()
	await wait_physics_frames(UP)
	ally.health.damage(ally.health.max_health * 0.9 - 1.0) # a tenth and a bit left
	assert_almost_eq(ally.health.current / ally.health.max_health, 0.1, 0.05)
	await wait_seconds(0.5)
	assert_true(is_instance_valid(ally) and not ally.health.is_dead(), "half a second later it still stands")
	await wait_seconds(1.6)
	assert_eq(_allies().size(), 0, "and a second after that it is gone")


func test_its_leaves_fall_one_by_one_and_a_picked_up_carrot_changes_nothing() -> void:
	var ally := _grow()
	await wait_physics_frames(UP)
	ally.set_physics_process(false)
	ally.health.restore()
	var seen: Array[int] = []
	for i in 4:
		ally.health.damage(ally.health.max_health * 0.2)
		seen.append(ally.standee.wear)
	assert_eq(seen, [1, 2, 3, 4] as Array[int])
	var left := ally.health.current
	player.pick_up_carrot(5.0)
	assert_eq(ally.health.current, left)


func test_growing_another_ends_the_one_there_is() -> void:
	var first := _grow()
	await wait_physics_frames(UP)
	var second := _grow(Vector3(-2.0, 0.0, 0.0))
	assert_true(first.health.is_dead())
	await wait_seconds(0.8)
	assert_eq(_allies().size(), 1)
	assert_false(second.health.is_dead())


func test_it_ends_when_its_character_dies() -> void:
	var ally := _grow()
	player.health.damage(1000.0)
	assert_true(ally.health.is_dead())


func test_with_no_enemy_near_it_walks_with_its_character() -> void:
	var ally := _grow(Vector3(5.0, 0.0, 0.0))
	await wait_seconds(2.2)
	assert_almost_eq(ally.global_position.distance_to(player.global_position), 1.2, 0.3)


func test_the_small_one_hits_the_one_enemy_it_goes_for_until_it_is_dead_and_its_character_earns_it() -> void:
	var near := Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0), true)
	var beside := Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.7), true)
	watch_signals(player)
	_grow()
	await wait_seconds(1.8)
	assert_lt(near.health.current, near.health.max_health)
	assert_eq(beside.health.current, beside.health.max_health, "only that one")
	assert_signal_not_emitted(player, "killed")
	await wait_seconds(2.8)
	assert_signal_emit_count(player, "killed", 1)
	assert_lt(beside.health.current, beside.health.max_health, "then the next")


func test_it_doesnt_see_an_enemy_behind_a_wall() -> void:
	Fixture.wall_at(self, Vector3(3.5, 0.5, 0.0), Vector3(0.4, 1.0, 6.0))
	Fixture.zombie_at(self, Vector3(4.5, 0.0, 0.0), true)
	var ally := _grow()
	await wait_physics_frames(UP + 5)
	assert_null(ally._target)


func test_around_a_corner_from_its_enemy_it_walks_on() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	var ally := _grow()
	await wait_physics_frames(UP + 5)
	assert_eq(ally._target, zombie.hurtbox)
	Fixture.wall_at(self, Vector3(2.5, 0.5, 0.0), Vector3(0.05, 1.0, 0.3))
	ally.global_position = Vector3(2.35, 0.0, 0.0) # within reach, but for the wall
	await wait_physics_frames(2)
	assert_ne(ally._chase.direction(ally.global_position, zombie.global_position), Vector3.ZERO)


func test_without_big_sprout_it_spends_no_super_carrot() -> void:
	player.super_carrots.gain(1)
	assert_eq(_grow().health.max_health, 120.0)
	assert_eq(player.super_carrots.held, 1)


func test_with_slinger_it_throws_from_a_distance() -> void:
	assert_true(Fixture.take(sprout, "Slinger"))
	var zombie := Fixture.zombie_at(self, Vector3(6.0, 0.0, 0.0), true)
	var ally := _grow()
	await wait_seconds(1.6)
	assert_lt(zombie.health.current, zombie.health.max_health)
	assert_gt(ally.global_position.distance_to(zombie.global_position), 3.0)


func test_a_slingers_hit_leaves_a_carrot_by_its_chance() -> void:
	assert_true(Fixture.take(sprout, "Slinger"))
	var leaves: Trigger = Fixture.node_titled(sprout, "Slinger").modifiers[0].triggers[0]
	assert_almost_eq(leaves.leave_chance, 0.25, 0.001)
	for chance: float in [0.0, 1.0]:
		leaves.leave_chance = chance
		Trigger.leave_all([leaves], player, Vector3(0.0, 0.0, 5.0))
		assert_eq(find_children("*", "LeftBehindCarrot", false, false).size(), int(chance))
	leaves.leave_chance = 0.25


func test_a_big_slinger_throws_carrots_that_burst() -> void:
	assert_true(Fixture.take(sprout, "Slinger"))
	assert_true(Fixture.take(sprout, "Big Sprout"))
	player.super_carrots.gain(1)
	var zombies: Array[Enemy] = []
	for z: float in [0.0, 1.0]:
		zombies.append(Fixture.zombie_at(self, Vector3(6.0, 0.0, z), true))
	var ally := _grow()
	assert_eq(ally.health.max_health, 240.0)
	await wait_seconds(1.3)
	for zombie in zombies:
		assert_eq(zombie.health.current, zombie.health.max_health - 25.0)


func test_bodyguard_is_tougher_and_draws_an_enemy_nearer_the_player() -> void:
	assert_true(Fixture.take(sprout, "Bodyguard"))
	player.global_position = Vector3(-1.0, 0.0, 0.0)
	var ally := _grow(Vector3(4.0, 0.0, 0.0))
	assert_eq(ally.health.max_health, 240.0)
	assert_almost_eq(ally.lasts, 15.0, 0.001)
	assert_eq(ally.skills[0].damage, 7.5)
	ally.set_physics_process(false)
	ally.come_up()
	var zombie := Fixture.zombie_at(self, Vector3(0.0, 0.0, 0.0))
	await wait_physics_frames(5)
	assert_eq(zombie._target, ally, "the player is nearer")
	ally.draw_radius = 1.0
	await wait_physics_frames(3)
	assert_eq(zombie._target, player, "out of its Draw radius")


func test_a_super_carrot_grows_a_bigger_one_that_hits_everyone_around_it() -> void:
	assert_true(Fixture.take(sprout, "Big Sprout"))
	player.super_carrots.gain(1)
	var zombies: Array[Enemy] = []
	for z: float in [-0.7, 0.7]:
		zombies.append(Fixture.zombie_at(self, Vector3(3.0, 0.0, z), true))
	var ally := _grow()
	assert_eq(player.super_carrots.held, 0, "spent")
	assert_eq(ally.health.max_health, 240.0)
	await wait_seconds(1.2)
	for zombie in zombies:
		assert_eq(zombie.health.current, zombie.health.max_health - 25.0)
	assert_eq(_grow().health.max_health, 120.0, "the next is small again")


func test_modifiers_change_it_as_it_is_grown_and_not_after() -> void:
	var stronger := Modifier.new()
	var change := NumberChange.new()
	change.number = Skill.DAMAGE
	change.amount = 5.0
	stronger.number_changes = [change]
	player.modifiers.append(stronger)
	var ally := _grow()
	player.modifiers.clear()
	assert_eq(ally.skills[0].damage, 20.0)


# Enemies go for whichever is nearer.

func test_an_enemy_goes_for_the_nearer_of_the_two() -> void:
	player.global_position = Vector3(-3.0, 0.0, 0.0)
	var zombie := Fixture.zombie_at(self, Vector3(2.0, 0.0, 0.0))
	await wait_physics_frames(5)
	assert_eq(zombie._target, player)
	var ally := _grow(Vector3(4.0, 0.0, 0.0))
	ally.set_physics_process(false)
	await wait_physics_frames(3)
	assert_eq(zombie._target, player, "still underground")
	ally.come_up()
	await wait_physics_frames(3)
	assert_eq(zombie._target, ally)
	(zombie.get_node("Chase") as Chase).path_height_offset = 0.0
	await wait_seconds(1.5)
	assert_lt(ally.health.current, ally.health.max_health, "and hits it")
	ally.wither()
	await wait_seconds(0.8)
	assert_eq(zombie._target, player, "the player again once it is gone")


func test_with_the_player_underground_an_enemy_goes_for_the_ally() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0))
	var ally := _grow(Vector3(-4.0, 0.0, 0.0))
	await wait_physics_frames(UP)
	ally.set_physics_process(false)
	await wait_physics_frames(3)
	assert_eq(zombie._target, player, "nearer")
	player.go_underground()
	await wait_physics_frames(3)
	assert_eq(zombie._target, ally)
	assert_false((zombie.get_node("LostMark") as Node3D).visible)
	player.come_up()
	await wait_physics_frames(10)
	assert_eq(zombie._target, ally, "it needs a moment to find the player again")
	await wait_physics_frames(20)
	assert_eq(zombie._target, player)
	player.go_underground()
	await wait_physics_frames(3)
	ally.wither()
	await wait_seconds(0.8)
	assert_true((zombie.get_node("LostMark") as Node3D).visible, "with it gone, it has lost the player")


func test_an_ally_draws_aggro_as_the_player_does() -> void:
	player.global_position = Vector3(-9.0, 0.0, 0.0)
	await wait_physics_frames(2)
	var zombie := Fixture.zombie_at(self, Vector3.ZERO) # its Aggro radius is 6
	await wait_physics_frames(3)
	assert_null(zombie._target)
	var ally := _grow(Vector3(4.5, 0.0, 0.0))
	await wait_physics_frames(UP + 3)
	assert_eq(zombie._target, ally)


func test_an_ally_reaches_no_exit_and_picks_nothing_up() -> void:
	var ally := _grow()
	await wait_physics_frames(UP)
	assert_eq(ally.collision_layer & player.collision_layer, 0, "on no layer those look on")


func test_twins_grow_side_by_side_each_a_little_weaker() -> void:
	assert_true(Fixture.take(sprout, "Twins"))
	_grow()
	var twins := _allies()
	assert_eq(twins.size(), 2)
	for twin: Ally in twins:
		assert_almost_eq(twin.health.max_health, 84.0, 0.01)
	assert_almost_eq((twins[0] as Ally).global_position.distance_to((twins[1] as Ally).global_position), 1.4, 0.01)
	_grow()
	assert_eq(_allies().filter(func(ally: Ally) -> bool: return not ally.health.is_dead()).size(), 2, "the next two end them")


func test_last_crunch_bursts_as_it_dies() -> void:
	assert_true(Fixture.take(sprout, "Last crunch"))
	var ally := _grow()
	await wait_physics_frames(UP)
	var zombie := Fixture.zombie_at(self, ally.global_position + Vector3(1.2, 0.0, 0.0), true)
	await wait_physics_frames(2)
	ally.set_physics_process(false) # it attacks no more
	var before := zombie.health.current
	ally.wither()
	assert_eq(zombie.health.current, before - 40.0)
	for smash in find_children("*", "CarrotSmash", false, false):
		smash.free()


func test_twins_beside_a_wall_both_grow_on_its_near_side() -> void:
	assert_true(Fixture.take(sprout, "Twins"))
	Fixture.wall_at(self, Vector3(2.0, 0.5, 0.45), Vector3(4.0, 1.0, 0.3)) # from z 0.3 to 0.6
	await wait_physics_frames(2)
	_grow()
	for twin: Ally in _allies():
		assert_lt(twin.global_position.z, 0.31)
