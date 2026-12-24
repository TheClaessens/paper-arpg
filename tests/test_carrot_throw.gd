extends GutTest
## Carrot Throw (.scratch/carrotmancer/spec.md) and its tree (.scratch/five-trees/spec.md): it throws a
## carrot of its own that lands its Damage, and aiming it turns the fox but shows no gathered pose, which is
## printed with Fireball's letter. One opening Node leaves a carrot behind the Enemy, which heals the player
## who walks over it; the other throws faster for less. With Super throw a picked up carrot also gives a Super
## carrot, which the next throw spends.

const Fixture := preload("res://tests/fixture.gd")

var player: Player
var carrot_throw: Throw


func before_each() -> void:
	player = Fixture.player(self)
	carrot_throw = player.get_node("Skills/CarrotThrow")


func after_each() -> void:
	Fixture.free_thrown(self)


func test_a_thrown_carrot_lands_its_damage_on_the_first_enemy() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	await wait_physics_frames(2) # the physics world learns where it stands
	var full := zombie.health.current
	assert_true(carrot_throw.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	var thrown := find_children("*", "Projectile", false, false)
	assert_eq(thrown.size(), 1)
	assert_eq(thrown[0].scene_file_path, "res://skills/carrot_throw/carrot.tscn")
	await wait_physics_frames(30)
	assert_eq(full - zombie.health.current, carrot_throw.damage)


func test_rapid_carrots_throws_faster_for_less_and_both_openings_can_be_taken() -> void:
	assert_true(Fixture.take(carrot_throw, "Rapid carrots"))
	assert_almost_eq(carrot_throw.number(Skill.COOLDOWN, []), 0.6, 0.001)
	assert_almost_eq(carrot_throw.number(Skill.DAMAGE, []), 9.0, 0.001)
	_take_left_behind()
	assert_almost_eq(carrot_throw.number(Skill.COOLDOWN, []), 0.9, 0.001)


func test_bunch_throws_three_that_each_leave_their_own() -> void:
	assert_true(Fixture.take(carrot_throw, "Bunch"))
	assert_almost_eq(carrot_throw.number(Skill.DAMAGE, []), 9.0, 0.001)
	for turn: float in [-15.0, 0.0, 15.0]:
		Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0).rotated(Vector3.UP, deg_to_rad(turn)), true)
	var left: Array[Node] = await _throw(Vector3.RIGHT)
	assert_eq(left.size(), 3)


func test_aiming_it_turns_the_print_without_the_gathered_pose() -> void:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.make_current()
	var fox: Standee = player.get_node("Standee")
	fox.play(&"idle")
	player.show_aim(carrot_throw, Vector3.LEFT, false)
	fox.face(player.facing) # to the right
	fox._process(0.0)
	var turned: bool = fox._material.get_shader_parameter("flip")
	assert_true(turned, "turned toward the Aim")
	assert_eq(fox._shown_texture, fox.frames.get_frame_texture(&"idle", 0))


## Puts the point in the Node that leaves a carrot behind.
func _take_left_behind() -> void:
	assert_true(carrot_throw.invest(Fixture.node_titled(carrot_throw, "Leftover carrot")))


## Throws a carrot along `aim` and waits until it has ended. The carrots left behind.
func _throw(aim: Vector3, extra: Array[Modifier] = []) -> Array[Node]:
	await wait_physics_frames(2) # the physics world learns where everyone stands
	assert_true(carrot_throw.try_activate(aim, extra))
	await wait_physics_frames(50) # its Range of 8 at 12 a second is 40
	return find_children("*", "LeftBehindCarrot", false, false)


func test_without_the_node_a_hit_leaves_nothing() -> void:
	Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0), true)
	var left: Array[Node] = await _throw(Vector3.RIGHT)
	assert_eq(left.size(), 0)


func test_with_the_node_a_hit_leaves_a_carrot_behind_the_enemy_for_a_longer_cooldown() -> void:
	_take_left_behind()
	assert_almost_eq(carrot_throw.number(Skill.COOLDOWN, []), carrot_throw.cooldown * 1.5, 0.001)
	Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0), true)
	var left: Array[Node] = await _throw(Vector3.RIGHT)
	assert_eq(left.size(), 1)
	assert_almost_eq((left[0] as Node3D).global_position, Vector3(4.0 + Projectile.LEFT_BEHIND, 0.0, 0.0), Vector3.ONE * 0.01)


func test_a_wall_right_behind_the_enemy_stops_the_carrot_in_front_of_it() -> void:
	_take_left_behind()
	Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0), true)
	Fixture.wall_at(self, Vector3(5.0, 0.5, 0.0)) # from x 4.5 to 5.5
	var left: Array[Node] = await _throw(Vector3.RIGHT)
	assert_eq(left.size(), 1)
	assert_almost_eq((left[0] as Node3D).global_position, Vector3(4.3, 0.0, 0.0), Vector3.ONE * 0.01, "its radius of 0.2 short of the wall")


func test_against_an_enemy_right_in_front_it_lies_out_of_the_players_reach() -> void:
	_take_left_behind()
	player.health.damage(20.0)
	Fixture.zombie_at(self, Vector3(0.6, 0.0, 0.0), true)
	var left: Array[Node] = await _throw(Vector3.RIGHT)
	assert_eq(left.size(), 1)
	assert_eq(player.health.current, 80.0, "not picked up yet")


func test_a_killing_hit_leaves_a_carrot_too() -> void:
	_take_left_behind()
	var zombie := Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0), true)
	zombie.health.damage(zombie.health.max_health - 1.0)
	var left: Array[Node] = await _throw(Vector3.RIGHT)
	assert_eq(left.size(), 1)


func test_a_miss_leaves_nothing() -> void:
	_take_left_behind()
	var left: Array[Node] = await _throw(Vector3.RIGHT)
	assert_eq(left.size(), 0, "at the end of its Range")
	carrot_throw.cool_down(10.0)
	Fixture.wall_at(self, Vector3(0.0, 0.5, 4.0))
	left = await _throw(Vector3.BACK)
	assert_eq(left.size(), 0, "at a wall")


func test_a_carrot_that_pierces_or_chains_leaves_one_behind_the_first_enemy() -> void:
	_take_left_behind()
	Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	Fixture.zombie_at(self, Vector3(5.0, 0.0, 0.0), true)
	var left: Array[Node] = await _throw(Vector3.RIGHT, [Player.PROOF_MODIFIERS["pierce"]])
	assert_eq(left.size(), 1)
	assert_almost_eq((left[0] as Node3D).global_position.x, 3.0 + Projectile.LEFT_BEHIND, 0.01, "pierced")
	left[0].free()
	carrot_throw.cool_down(10.0)
	Fixture.zombie_at(self, Vector3(3.0, 0.0, 3.0), true)
	Fixture.zombie_at(self, Vector3(3.0, 0.0, 5.0), true)
	left = await _throw(Vector3(1.0, 0.0, 1.0), [Player.PROOF_MODIFIERS["chain"]])
	assert_eq(left.size(), 1, "chained")
	var way := Vector3(1.0, 0.0, 1.0).normalized()
	var first := Vector3(3.0, 0.0, 3.0) + way * Projectile.LEFT_BEHIND
	assert_almost_eq((left[0] as Node3D).global_position, first, Vector3.ONE * 0.01, "chained")


func test_with_skewer_a_carrot_ordinary_or_super_hits_two_enemies_with_its_full_damage() -> void:
	assert_false(carrot_throw.invest(Fixture.node_titled(carrot_throw, "Skewer")), "it comes after Rapid carrots")
	_take_super_throw()
	assert_true(Fixture.take(carrot_throw, "Skewer"))
	var damage := carrot_throw.number(Skill.DAMAGE, [])
	for times: float in [1.0, 2.0]:
		var zombies: Array[Enemy] = []
		for x: float in [3.0, 4.5, 6.0]:
			zombies.append(Fixture.zombie_at(self, Vector3(x, 0.0, 0.0), true))
		if times == 2.0:
			player.super_carrots.gain(1)
		await _throw(Vector3.RIGHT)
		await wait_seconds(0.4) # the freezes of a Super carrot
		var lost := zombies.map(func(zombie: Enemy) -> float: return zombie.health.max_health - zombie.health.current)
		assert_eq(lost, [damage * times, damage * times, 0.0], "at %d times the Damage" % times)
		carrot_throw.cool_down(10.0)
		for zombie in zombies:
			zombie.free()


func test_walking_over_a_left_behind_carrot_heals_and_uses_it_up() -> void:
	_take_left_behind()
	player.health.damage(20.0)
	Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0), true)
	var left: Array[Node] = await _throw(Vector3.RIGHT)
	var carrot := left[0] as LeftBehindCarrot
	assert_eq(player.health.current, 80.0, "not from afar")
	player.global_position = carrot.global_position
	await wait_physics_frames(4)
	assert_eq(player.health.current, 80.0 + 5.0)
	assert_false((carrot.get_node("Look") as Node3D).visible, "picked up")
	assert_true((carrot.get_node("Leaves") as CPUParticles3D).emitting, "its leaves flutter up")
	player.global_position = Vector3.ZERO
	await wait_physics_frames(4)
	player.global_position = carrot.global_position
	await wait_seconds(1.0)
	assert_eq(player.health.current, 80.0 + 5.0, "once")
	assert_freed(carrot, "gone with its leaves")


func test_an_enemy_doesnt_pick_it_up_and_it_is_gone_after_a_while() -> void:
	var carrot := (load("res://skills/carrot_throw/left_behind_carrot.tscn") as PackedScene).instantiate() as LeftBehindCarrot
	carrot.lasts = 0.4
	carrot.fades = 0.1
	carrot.position = Vector3(4.0, 0.0, 0.0)
	Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0), true)
	add_child(carrot)
	await wait_physics_frames(10)
	assert_true(is_instance_valid(carrot), "the zombie stands on it")
	await wait_seconds(0.5)
	assert_freed(carrot, "its time is up")


## Puts the points in the Node that lets it spend Super carrots, through its first opening.
func _take_super_throw() -> void:
	player.build.points = 2
	for title: String in ["Leftover carrot", "Super throw"]:
		assert_eq(player.build.invest(carrot_throw, Fixture.node_titled(carrot_throw, title)).refusal, "")


func test_a_pickup_gives_a_super_carrot_once_a_skill_can_spend_it_and_three_at_most() -> void:
	var row: SuperCarrotRow = player.get_node("SuperCarrotRow")
	_take_left_behind()
	player.pick_up_carrot(5.0)
	assert_eq(player.super_carrots.held, 0, "without the Node")
	assert_false(row.visible, "nothing of them shows")
	player.build.take_back(carrot_throw, Fixture.node_titled(carrot_throw, "Leftover carrot"))
	_take_super_throw()
	assert_true(row.visible, "the Node taken, none held")
	for held: int in [1, 2, 3, 3]:
		player.pick_up_carrot(5.0)
		assert_eq(player.super_carrots.held, held)
	var golden := row.get_children().filter(func(shown: Sprite3D) -> bool: return shown.texture == row.full)
	assert_eq(golden.size(), 3)


func test_without_its_node_a_throw_spends_no_super_carrot() -> void:
	player.super_carrots.gain(1)
	assert_true(Fixture.take(carrot_throw, "Rapid carrots"))
	assert_false(carrot_throw.uses_super_carrot())
	assert_true(carrot_throw.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	assert_eq(player.super_carrots.held, 1)
	assert_eq(find_children("*", "Projectile", false, false)[0].scene_file_path, "res://skills/carrot_throw/carrot.tscn")


func test_super_throw_opens_from_either_opening() -> void:
	for title: String in ["Leftover carrot", "Rapid carrots"]:
		carrot_throw.ranks.clear()
		assert_false(carrot_throw.is_open(Fixture.node_titled(carrot_throw, "Super throw")))
		assert_true(Fixture.take(carrot_throw, title))
		assert_true(carrot_throw.is_open(Fixture.node_titled(carrot_throw, "Super throw")), title)


func test_a_throw_spends_a_super_carrot_for_double_damage_and_size() -> void:
	_take_super_throw()
	player.super_carrots.gain(2)
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	await wait_physics_frames(2)
	var full := zombie.health.current
	assert_true(carrot_throw.uses_super_carrot())
	assert_true(carrot_throw.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	assert_eq(player.super_carrots.held, 1)
	var thrown := find_children("*", "Projectile", false, false)
	assert_eq(thrown[0].scene_file_path, "res://skills/carrot_throw/super_carrot.tscn")
	assert_almost_eq((thrown[0].get_node("Mesh") as Node3D).scale, Vector3.ONE * 2.0, Vector3.ONE * 0.001)
	assert_false(carrot_throw.try_activate(Vector3.RIGHT, player.activation_modifiers()), "on Cooldown")
	assert_eq(player.super_carrots.held, 1, "a refused activation spends none")
	await wait_physics_frames(30)
	assert_eq(full - zombie.health.current, carrot_throw.damage * 2.0)
	assert_eq(carrot_throw.number(Skill.DAMAGE, []), carrot_throw.damage, "the Skill page's number leaves it out")


func test_a_super_carrot_touches_an_enemy_an_ordinary_one_passes() -> void:
	# A Hurtbox of 0.25 and a carrot of 0.2 meet up to 0.45 apart, and one twice as big up to 0.65.
	var zombie := Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.55), true)
	var full := zombie.health.current
	_take_super_throw()
	await _throw(Vector3.RIGHT)
	assert_eq(zombie.health.current, full, "ordinary")
	carrot_throw.cool_down(10.0)
	player.super_carrots.gain(1)
	await _throw(Vector3.RIGHT)
	assert_lt(zombie.health.current, full, "Super")


func test_a_super_carrot_thrown_along_a_wall_flies_on() -> void:
	Fixture.wall_at(self, Vector3(3.0, 0.5, 0.76), Vector3(8.0, 1.0, 1.0)) # its face 0.26 beside the throw
	var zombie := Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0), true)
	var full := zombie.health.current
	_take_super_throw()
	player.super_carrots.gain(1)
	await _throw(Vector3.RIGHT)
	assert_lt(zombie.health.current, full)


func test_a_skill_without_a_use_for_them_spends_none_and_death_loses_them() -> void:
	player.super_carrots.gain(2)
	var fireball: Skill = player.get_node("Skills/Fireball")
	assert_false(fireball.uses_super_carrot())
	assert_true(fireball.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	assert_eq(player.super_carrots.held, 2)
	player.health.damage(1000.0)
	assert_eq(player.super_carrots.held, 0)
	assert_false((player.get_node("SuperCarrotRow") as Node3D).visible)


func test_its_slot_on_the_hud_shows_a_ring_while_its_next_throw_spends_one() -> void:
	player.skill_bar.set_skill(1, carrot_throw)
	_take_super_throw()
	var hud: SkillBarHud = (load("res://ui/skill_bar_hud.tscn") as PackedScene).instantiate()
	hud.player = player
	add_child_autofree(hud)
	var ringed := func(slot: int) -> bool: return (hud.get_node("Slot%d" % slot) as SkillSlotButton).ringed
	hud._process(0.0)
	assert_false(ringed.call(1) as bool, "none held")
	player.super_carrots.gain(1)
	hud._process(0.0)
	assert_true(ringed.call(1) as bool)
	assert_false(ringed.call(0) as bool, "the Attack uses none")


func test_only_a_super_carrots_hit_freezes_the_world_and_smashes_the_carrot() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	var bursts := func() -> int: return find_children("*", "CarrotSmash", true, false).size()
	var frozen := HitFeedback._hitstops
	_take_super_throw()
	await _throw(Vector3.RIGHT)
	assert_lt(zombie.health.current, zombie.health.max_health, "the ordinary one landed")
	assert_eq(HitFeedback._hitstops, frozen, "ordinary: no freeze")
	assert_eq(bursts.call() as int, 0)
	carrot_throw.cool_down(10.0)
	player.super_carrots.gain(1)
	assert_true(carrot_throw.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	var ball: Projectile = find_children("*", "Projectile", false, false)[0]
	assert_eq(ball.hit.feedback, carrot_throw.super_feedback)
	assert_almost_eq(ball.hit.snapshot.number(Skill.KNOCKBACK), carrot_throw.knockback * 3.0, 0.001)
	ball.hit.land({zombie.hurtbox: Vector3.RIGHT})
	assert_eq(HitFeedback._hitstops, frozen + 1, "Super: one freeze")
	assert_eq(bursts.call() as int, 1)
	var smash: CarrotSmash = find_children("*", "CarrotSmash", true, false)[0]
	assert_almost_eq(-smash.global_basis.z, Vector3.RIGHT, Vector3.ONE * 0.01, "it breaks the way the Hit pushes")
	await wait_seconds(1.5)
	assert_eq(Engine.time_scale, 1.0, "the world runs again")
	assert_eq(bursts.call() as int, 0, "the smash has gone")
