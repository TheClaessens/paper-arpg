extends GutTest
## Spark: a scene of Throw, as Fireball is, with its own ball. Each throws the ball its scene names.
## Spark's bolt chains on to two more Enemies of a Pack.
## after_each frees every ball a test threw: a ball lives beside its Character, not under it.

const Fixture := preload("res://tests/fixture.gd")

var player: Player
var spark: Throw
var hits: Array[Hurtbox] = [] # every Hurtbox a Hit landed on, in order


func before_each() -> void:
	hits.clear()
	player = Fixture.player(self)
	spark = player.get_node("Skills/Spark")


func after_each() -> void:
	Fixture.free_thrown(self)


func _balls() -> Array[Node]:
	return find_children("*", "Projectile", false, false)


## A zombie at `x`, `z`, by its Hurtbox. A Hit landing on it is recorded in `hits`.
func _zombie_at(x: float, z := 0.0) -> Hurtbox:
	var hurtbox := Fixture.zombie_at(self, Vector3(x, 0.0, z)).hurtbox
	hurtbox.hit_taken.connect(func(_hit: Hit, _direction: Vector3) -> void: hits.append(hurtbox))
	return hurtbox


func test_each_throw_skill_throws_the_ball_its_scene_names() -> void:
	var fireball: Throw = player.get_node("Skills/Fireball")
	for skill: Throw in [fireball, spark, player.get_node("Skills/Shards") as Throw]:
		skill.try_activate(Vector3.RIGHT, [])
		var thrown := _balls()
		assert_gt(thrown.size(), 0)
		for ball in thrown:
			assert_eq(ball.scene_file_path, skill.ball.resource_path)
			ball.free()
	assert_ne(fireball.ball, spark.ball, "Spark's ball is its own")


func test_a_spark_chains_on_to_two_more_enemies_of_a_pack() -> void:
	var first := _zombie_at(2.0)
	var second := _zombie_at(3.5, 1.0)
	var third := _zombie_at(5.0, 0.0)
	_zombie_at(6.5, 1.0) # next in the Pack, had it a third chain
	await wait_physics_frames(2)
	assert_true(spark.try_activate(Vector3.RIGHT, []))
	await wait_physics_frames(60)
	assert_eq(hits, [first, second, third])
	assert_eq(_balls().size(), 0, "it ended at the third")
