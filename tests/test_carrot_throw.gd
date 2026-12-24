extends GutTest
## Carrot Throw (.scratch/carrotmancer/spec.md, step 1): it throws a carrot of its own that lands its
## Damage, its tree's first Node increases that Damage by the same share each point, and aiming it
## turns the fox but shows no gathered pose, which is printed with Fireball's letter. With its other
## Node (step 2) a carrot that hits leaves one on the ground behind the Enemy, which heals the player who
## walks over it.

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


func test_each_point_in_its_damage_node_increases_damage_by_the_same_share() -> void:
	var node := carrot_throw.tree_nodes()[0]
	carrot_throw.points = node.highest_rank
	for point in node.highest_rank:
		assert_true(carrot_throw.invest(node))
		var share := 1.0 + 0.2 * (point + 1)
		assert_almost_eq(carrot_throw.number(Skill.DAMAGE, []), carrot_throw.damage * share, 0.001, "point %d" % (point + 1))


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
	carrot_throw.points = 1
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


func test_a_carrot_that_pierces_or_chains_leaves_one_near_the_last_enemy() -> void:
	_take_left_behind()
	Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	Fixture.zombie_at(self, Vector3(5.0, 0.0, 0.0), true)
	var left: Array[Node] = await _throw(Vector3.RIGHT, [Player.PROOF_MODIFIERS["pierce"]])
	assert_eq(left.size(), 1)
	assert_almost_eq((left[0] as Node3D).global_position.x, 5.0 + Projectile.LEFT_BEHIND, 0.01, "pierced")
	left[0].free()
	carrot_throw.cool_down(10.0)
	Fixture.zombie_at(self, Vector3(3.0, 0.0, 3.0), true)
	Fixture.zombie_at(self, Vector3(3.0, 0.0, 5.0), true)
	left = await _throw(Vector3(1.0, 0.0, 1.0), [Player.PROOF_MODIFIERS["chain"]])
	assert_eq(left.size(), 1, "chained")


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
