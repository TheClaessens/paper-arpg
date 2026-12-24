extends GutTest
## Carrot Throw (.scratch/carrotmancer/spec.md, step 1): it throws a carrot of its own that lands its
## Damage, its tree's first Node increases that Damage by the same share each point, and aiming it
## turns the fox but shows no gathered pose, which is printed with Fireball's letter.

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
