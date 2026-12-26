extends GutTest
## What the act's Enemies do (see .scratch/first-act/spec.md, Rules for Enemies): a Guard, a SkillUse with its
## Recovery, and each Skill in skills/enemy/. The Enemies' physics is off where a test runs the Skill itself.

const Fixture := preload("res://tests/fixture.gd")
const KINDS := "res://characters/enemy/%s.tscn"

var _player: Player


func before_each() -> void:
	_player = Fixture.player(self)
	_player.global_position = Vector3.ZERO


func after_each() -> void:
	Fixture.free_thrown(self)


func _enemy(kind: String, spot: Vector3, standing := true) -> Enemy:
	var enemy: Enemy = add_child_autofree((load(KINDS % kind) as PackedScene).instantiate())
	enemy.global_position = spot
	enemy.set_physics_process(not standing)
	return enemy


func _skill(enemy: Enemy, named: String) -> Skill:
	return enemy.get_node("Skills/" + named) as Skill


## Lets `skill` go on until it is done, at most `seconds`, and says how long it took.
func _run(skill: Skill, seconds := 6.0) -> float:
	var ran := 0.0
	while ran < seconds and skill.go_on(1.0 / 60.0):
		ran += 1.0 / 60.0
		await wait_physics_frames(1)
	return ran


func _hit(enemy: Enemy, from: Vector3) -> bool:
	var numbers: Dictionary[StringName, float] = {Skill.DAMAGE: 10.0, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0}
	var snapshot := Snapshot.of([], numbers, [])
	return enemy.hurtbox.take_hit(Hit.new(snapshot, _player, false), (enemy.global_position - from).normalized())


func test_a_guard_stops_a_hit_from_the_front_only() -> void:
	var enemy := _enemy("lid_hare", Vector3(0, 0, -3))
	var guard: Guard = enemy.get_node("Guard")
	guard.held = Vector3.BACK # toward the player
	guard.is_up = true
	assert_false(_hit(enemy, Vector3.ZERO), "from the front")
	assert_eq(enemy.health.current, enemy.health.max_health)
	assert_true(_hit(enemy, Vector3(0, 0, -6)), "from behind")
	guard.is_up = false
	assert_true(_hit(enemy, Vector3.ZERO), "with the lid down")


func test_a_guard_turns_only_so_fast() -> void:
	var guard := Guard.new()
	guard.turn_speed = 90.0
	guard.held = Vector3.BACK
	guard.turn(Vector3.RIGHT, 0.5)
	assert_almost_eq(rad_to_deg(guard.held.angle_to(Vector3.BACK)), 45.0, 0.5)
	guard.turn(Vector3.RIGHT, 5.0)
	assert_almost_eq(guard.held.angle_to(Vector3.RIGHT), 0.0, 0.01)
	guard.free()


func test_knocked_out_of_its_wind_up_it_no_longer_looks_like_attacking() -> void:
	add_child_autofree((load("res://scenes/sandbox.tscn") as PackedScene).instantiate()) # a navmesh to chase on
	var enemy := _enemy("scrap", Vector3(2, 0, 0), false)
	var wind_up: WindUp = enemy.get_node("WindUp")
	for frame in 120:
		if wind_up.is_active():
			break
		await wait_physics_frames(1)
	await wait_physics_frames(2)
	assert_eq(enemy._standee._animation, &"wind_up")
	(enemy.get_node("Stagger") as Stagger).start(Vector3(0.35, 0, 0), 0.3)
	await wait_physics_frames(3)
	assert_eq(enemy._standee._animation, &"idle", "from the push on, not only once it ends")


func test_a_ball_ends_at_a_guard() -> void:
	var enemy := _enemy("lid_hare", Vector3(0, 0, -2))
	(enemy.get_node("Guard") as Guard).is_up = true
	await wait_physics_frames(2)
	(_player.get_node("Skills/CarrotThrow") as Skill).try_activate(Vector3.FORWARD, [])
	await wait_seconds(0.6)
	assert_eq(find_children("*", "Projectile", false, false).size(), 0, "no ball flies on")
	assert_eq(enemy.health.current, enemy.health.max_health)


func test_a_skill_use_asks_for_health_distance_and_turns() -> void:
	var enemy := _enemy("roller", Vector3(0, 0, -3))
	var use := SkillUse.of(_skill(enemy, "Roll"))
	assert_true(use.allows(enemy, Vector3(0, 0, 3)))
	assert_false(use.allows(enemy, Vector3(0, 0, use.least_range / 2.0)), "too near")
	assert_false(use.allows(enemy, Vector3(0, 0, use.most_range + 1.0)), "too far")
	use.below_health = 0.5
	assert_false(use.allows(enemy, Vector3(0, 0, 3)), "too healthy")
	use.below_health = 1.0
	use.takes_turns = true
	enemy.add_to_group(SkillUse.TURN)
	assert_false(use.allows(enemy, Vector3(0, 0, 3)), "another has its turn")


func test_a_roll_hits_once_goes_to_the_wall_and_flattens_others() -> void:
	Fixture.wall_at(self, Vector3(0, 0.5, 4), Vector3(6, 1, 1))
	var enemy := _enemy("roller", Vector3(0, 0, -3))
	var other := Fixture.zombie_at(self, Vector3(0.2, 0, 2), true)
	await wait_physics_frames(2)
	var roll := _skill(enemy, "Roll")
	assert_true(roll.try_activate(Vector3(0, 0, 3), []))
	await _run(roll)
	assert_eq(_player.health.current, _player.health.max_health - roll.damage)
	assert_eq(other.health.current, maxf(0.0, other.health.max_health - roll.damage * 3.0))
	assert_almost_eq(enemy.global_position.z, 3.2, 0.2, "at the wall")
	assert_eq(enemy.collision_layer, 4, "its body is back")


func test_a_roll_goes_on_along_a_wall_it_brushes() -> void:
	Fixture.wall_at(self, Vector3(20.8, 0.5, 5), Vector3(1, 1, 30))
	var enemy := _enemy("roller", Vector3(19.7, 0, -3))
	await wait_physics_frames(2)
	assert_true(_skill(enemy, "Roll").try_activate(Vector3(0.1, 0, 1).normalized(), []))
	await _run(_skill(enemy, "Roll"))
	assert_gt(enemy.global_position.z, 7.0, "not stuck where it touched the wall")


func test_a_kill_by_a_roll_is_the_players() -> void:
	var enemy := _enemy("roller", Vector3(0, 0, -3), false)
	var other := Fixture.zombie_at(self, Vector3(0, 0, -1.5), true)
	other.health.damage(40.0)
	watch_signals(_player)
	await wait_seconds(2.0)
	assert_signal_emitted(_player, "killed")
	assert_lt(_player.health.current, _player.health.max_health, str(enemy.global_position))


func test_the_big_hare_hits_where_it_aimed_and_is_helpless_after() -> void:
	var enemy := _enemy("big_hare", Vector3(0, 0, -2), false)
	await wait_until(func() -> bool: return (enemy.get_node("WindUp") as WindUp).is_active(), 2.0)
	_player.global_position = Vector3(3, 0, 0) # walks on
	await wait_seconds(1.2)
	assert_eq(_player.health.current, _player.health.max_health, "it hit the empty spot")
	assert_gt(enemy._recovery_left, 0.0, "stuck")
	await wait_seconds(1.6)
	assert_eq(enemy._recovery_left, 0.0, "and up again")


func test_a_popper_killed_early_bursts_on_enemies_only() -> void:
	var popper := _enemy("popper", Vector3(0, 0, -1))
	var other := Fixture.zombie_at(self, Vector3(0.8, 0, -1), true)
	await wait_physics_frames(2)
	popper.health.damage(100.0)
	await wait_physics_frames(2)
	assert_lt(other.health.current, other.health.max_health)
	assert_eq(_player.health.current, _player.health.max_health)


func test_a_popper_left_alone_bursts_on_everyone_and_is_gone() -> void:
	var popper := _enemy("popper", Vector3(0, 0, -1), false)
	await wait_seconds(1.4)
	assert_lt(_player.health.current, _player.health.max_health)
	assert_true(not is_instance_valid(popper) or popper.health.is_dead())


func test_a_bell_makes_the_others_faster_for_a_while() -> void:
	var bell := _enemy("bell_hare", Vector3(0, 0, -4))
	var other := Fixture.zombie_at(self, Vector3(1, 0, -4), true)
	var movement: Movement = other.get_node("Movement")
	var before := movement.top_speed()
	assert_true(_skill(bell, "RingBell").try_activate(Vector3.BACK, []))
	assert_gt(movement.top_speed(), before)
	assert_eq((bell.get_node("Movement") as Movement).top_speed(), 2.4, "not itself")
	other._physics_process(0.0)
	assert_true((other.get_node("HasteMark") as Label3D).visible, "a mark over its head says so")
	movement._physics_process(60.0)
	assert_eq(movement.top_speed(), before)


func test_a_digger_comes_up_where_the_player_was() -> void:
	var enemy := _enemy("digger", Vector3(0, 0, -3), false)
	await wait_until(func() -> bool: return enemy.is_underground, 2.0)
	assert_true(enemy.is_underground)
	assert_false(_hit(enemy, Vector3.ZERO), "nothing reaches it")
	await wait_until(func() -> bool: return not enemy.is_underground, 4.0)
	assert_false(enemy.is_underground)
	assert_lt(_player.health.current, _player.health.max_health, "the player stood still")


func test_thorns_leave_gaps_and_the_next_ring_fills_them() -> void:
	var warden := _enemy("hedge_warden", Vector3(0, 0, -30))
	var thorns: Thorns = _skill(warden, "Thorns")
	assert_true(thorns.try_activate(Vector3.BACK, []))
	assert_eq(find_children("*", "Projectile", false, false).size(), thorns.in_ring)
	thorns.go_on(1.0)
	var balls := find_children("*", "Projectile", false, false)
	assert_eq(balls.size(), 2 * thorns.in_ring)
	var apart := rad_to_deg((balls[0] as Projectile).global_basis.z.angle_to((balls[thorns.in_ring] as Projectile).global_basis.z))
	assert_almost_eq(apart, 180.0 / thorns.in_ring, 0.1)


func test_a_thorn_hurts_the_player_and_ends_there() -> void:
	var warden := _enemy("hedge_warden", Vector3(0, 0, -2))
	var thorns := _skill(warden, "Thorns")
	thorns.try_activate(Vector3.BACK, [])
	await wait_seconds(0.8)
	assert_eq(_player.health.current, _player.health.max_health - thorns.damage)


func test_a_stab_stops_at_a_wall() -> void:
	var heron := _enemy("heron", Vector3(0, 0, -4))
	var wall := Fixture.wall_at(self, Vector3(0, 0.5, -2))
	await wait_physics_frames(2)
	var stab := _skill(heron, "Stab")
	assert_true(stab.try_activate(Vector3.BACK, []))
	assert_eq(_player.health.current, _player.health.max_health)
	wall.free()
	await wait_physics_frames(2)
	stab.cooldown_left = 0.0
	stab.try_activate(Vector3.BACK, [])
	assert_eq(_player.health.current, _player.health.max_health - stab.damage)


func test_the_boss_changes_shape_as_it_loses_health() -> void:
	var boss := _enemy("undelivered", Vector3(0, 0, -4))
	var swoop := SkillUse.of(_skill(boss, "Swoop"))
	var crumple := SkillUse.of(_skill(boss, "Crumple"))
	assert_false(swoop.allows(boss, Vector3.BACK * 4))
	boss.health.damage(boss.health.max_health * 0.4)
	assert_true(swoop.allows(boss, Vector3.BACK * 4))
	assert_false(crumple.allows(boss, Vector3.BACK * 4))
	boss.health.damage(boss.health.max_health * 0.3)
	assert_true(crumple.allows(boss, Vector3.BACK * 4))


func test_a_guard_stops_nothing_that_comes_out_of_the_ground() -> void:
	var enemy := _enemy("lid_hare", Vector3(0, 0, -3))
	enemy.hurtbox.guard.is_up = true
	assert_false(enemy.hurtbox.guards(Vector3.UP))


func test_a_popper_killed_as_its_level_goes_does_nothing() -> void:
	var popper := _enemy("popper", Vector3(0, 0, -1))
	await wait_physics_frames(2)
	popper.health.damage(100.0)
	remove_child(popper)
	await wait_physics_frames(2)
	assert_engine_error_count(0)
	popper.free()


func test_a_digger_killed_as_it_comes_up_stands_there() -> void:
	var enemy := _enemy("digger", Vector3(0, 0, -3))
	var dig := _skill(enemy, "Dig") as Dig
	assert_true(dig.try_activate(Vector3.BACK, []))
	enemy.standee.pose(-1.0, 0.0)
	dig.cut_short()
	assert_false(enemy.standee._posed)


func test_the_haste_mark_stands_as_high_as_the_lost_mark_on_every_kind() -> void:
	for kind: String in ["scrap", "big_hare", "heron"]:
		var enemy := _enemy(kind, Vector3(0, 0, -3))
		assert_eq((enemy.get_node("HasteMark") as Node3D).position, (enemy.get_node("LostMark") as Node3D).position, kind)


func test_a_digger_freed_before_it_enters_the_tree_leaves_nothing_behind() -> void:
	var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	(load(KINDS % "digger") as PackedScene).instantiate().free()
	assert_eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), before)
