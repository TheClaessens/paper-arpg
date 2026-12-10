extends GutTest
## Shards: a scene of Throw throwing five bone shards 15° apart. At arm's length all five land on
## one Enemy, since each shard keeps its own list of what it hit; a few steps away they spread over
## a Pack. Ring of shards throws 24 all round, one every 15°, none doubled at the seam. One spear
## throws one long, hard shard that pierces the first Enemy and stops at the second.
## after_each frees every ball a test threw: a ball lives beside its Character, not under it.

const PlayerScene := preload("res://characters/player/player.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")

var player: Player
var shards: Throw
var hits: Array[Hurtbox] = [] # every Hurtbox a Hit landed on, in order


func before_each() -> void:
	hits.clear()
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on
	shards = player.get_node("Skills/Shards")


func after_each() -> void:
	for ball in _balls():
		ball.free() # a ball lives beside its Character, not under it: free it, or it flies on into the next test


func _balls() -> Array[Node]:
	return find_children("*", "Projectile", false, false)


## A zombie at `x`, `z`. A Hit landing on it is recorded in `hits`.
func _zombie_at(x: float, z := 0.0) -> Enemy:
	var zombie: Enemy = ZombieScene.instantiate()
	add_child_autofree(zombie)
	zombie.global_position = Vector3(x, 0.0, z)
	var hurtbox := zombie.hurtbox
	hurtbox.hit_taken.connect(func(_hit: Hit, _direction: Vector3) -> void: hits.append(hurtbox))
	return zombie


## Opens Shards' Fork with a point granted for it and chooses its Branch `index`.
func _choose(index: int) -> void:
	player.build.points += 1
	assert_eq(player.build.raise_skill_level(shards).refusal, "")
	player.build.choose_branch(shards, 0, shards.forks[0].branches[index])


## Each ball's direction as its angle from +X about the up axis, in degrees, smallest first. Read
## the moment it is thrown from the origin.
func _ball_angles() -> Array[float]:
	var angles: Array[float] = []
	for ball: Projectile in _balls():
		var out := Vector3(ball.global_position.x, 0.0, ball.global_position.z)
		angles.append(rad_to_deg(Vector3.RIGHT.signed_angle_to(out, Vector3.UP)))
	angles.sort()
	return angles


func test_at_arms_length_all_five_shards_land_on_one_enemy() -> void:
	var zombie := _zombie_at(0.7) # touching the player
	await wait_physics_frames(2)
	assert_true(shards.try_activate(Vector3.RIGHT, []))
	assert_eq(_balls().size(), 5)
	await wait_physics_frames(3)
	assert_eq(hits.size(), 5, "every shard landed at once")
	assert_eq(zombie.health.current, 0.0, "5 x 10 Damage: the zombie's 50")


func test_a_few_steps_away_the_shards_spread_over_a_pack() -> void:
	var pack: Array[Hurtbox] = []
	for degrees: float in [-30.0, -15.0, 0.0, 15.0, 30.0]:
		var zombie := _zombie_at(3.3 * cos(deg_to_rad(degrees)), -3.3 * sin(deg_to_rad(degrees)))
		pack.append(zombie.hurtbox)
	await wait_physics_frames(2)
	shards.try_activate(Vector3.RIGHT, [])
	await wait_physics_frames(30)
	assert_eq(hits.size(), 5)
	for hurtbox in pack:
		assert_has(hits, hurtbox, "one shard each")


func test_the_ring_throws_24_shards_all_round_none_doubled() -> void:
	_choose(0)
	shards.try_activate(Vector3.RIGHT, [])
	var angles := _ball_angles()
	assert_eq(angles.size(), 24)
	for i in angles.size():
		var next := angles[(i + 1) % angles.size()] + (360.0 if i == angles.size() - 1 else 0.0)
		assert_almost_eq(next - angles[i], 15.0, 0.01, "15° to the next, the seam too")


func test_the_spear_pierces_one_enemy_and_stops_at_the_second() -> void:
	_choose(1)
	var first := _zombie_at(3.0)
	var second := _zombie_at(6.0)
	_zombie_at(8.5) # within its Range of 10, but the spear stops at the second
	await wait_physics_frames(2)
	shards.try_activate(Vector3.RIGHT, [])
	assert_eq(_balls().size(), 1, "one spear")
	await wait_physics_frames(60)
	assert_eq(hits, [first.hurtbox, second.hurtbox])
	assert_eq(first.health.current, 30.0, "100% more Damage: 20")
