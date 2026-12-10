extends GutTest
## Spark: a scene of Throw, as Fireball is, with its own ball. Each throws the ball its scene names.
## Spark's bolt chains on to two more Enemies of a Pack. Its Fork's Branches play apart: Three bolts
## sprays a fan of three that each stop at their first Enemy; Long chain hunts through six Enemies
## but comes back half as often.
## after_each frees every ball a test threw: a ball lives beside its Character, not under it.

const PlayerScene := preload("res://characters/player/player.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")

var player: Player
var spark: Throw
var hits: Array[Hurtbox] = [] # every Hurtbox a Hit landed on, in order


func before_each() -> void:
	hits.clear()
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on
	spark = player.get_node("Skills/Spark")


func after_each() -> void:
	for ball in _balls():
		ball.free() # a ball lives beside its Character, not under it: free it, or it flies on into the next test


func _balls() -> Array[Node]:
	return find_children("*", "Projectile", false, false)


## A zombie at `x`, `z`, by its Hurtbox. A Hit landing on it is recorded in `hits`.
func _zombie_at(x: float, z := 0.0) -> Hurtbox:
	var zombie: Enemy = ZombieScene.instantiate()
	add_child_autofree(zombie)
	zombie.global_position = Vector3(x, 0.0, z)
	var hurtbox := zombie.hurtbox
	hurtbox.hit_taken.connect(func(_hit: Hit, _direction: Vector3) -> void: hits.append(hurtbox))
	return hurtbox


## Opens Spark's Fork with a point granted for it and chooses its Branch `index`.
func _choose(index: int) -> void:
	player.build.points += 1
	assert_eq(player.build.raise_skill_level(spark).refusal, "")
	player.build.choose_branch(spark, 0, spark.forks[0].branches[index])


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


func test_three_bolts_sprays_a_fan_that_stops_at_the_first_enemies() -> void:
	_choose(0)
	var ahead := _zombie_at(3.0)
	var left := _zombie_at(3.0 * cos(deg_to_rad(15.0)), 3.0 * sin(deg_to_rad(15.0)))
	_zombie_at(4.5, 0.0) # behind the middle one: a single bolt would chain to it
	await wait_physics_frames(2)
	assert_true(spark.try_activate(Vector3.RIGHT, []))
	assert_eq(_balls().size(), 3, "three bolts")
	await wait_physics_frames(60)
	assert_eq(hits.size(), 2, "two of the three met an Enemy, and none chained on")
	assert_has(hits, ahead)
	assert_has(hits, left)


func test_long_chain_hunts_through_six_enemies_half_as_often() -> void:
	_choose(1)
	var pack: Array[Hurtbox] = []
	for i in 7:
		pack.append(_zombie_at(2.0 + 1.5 * i, 1.0 if i % 2 else 0.0))
	await wait_physics_frames(2)
	assert_true(spark.try_activate(Vector3.RIGHT, []))
	assert_almost_eq(spark.cooldown_left, 1.2, 0.001,"100% more than its 0.6")
	await wait_physics_frames(120)
	assert_eq(hits, pack.slice(0, 6), "the first, then five chains")
