extends GutTest
## A ball (Projectile) flies straight from beside the Character that threw it and ends where its
## front reaches its Range from that Character's centre. It carries its throw's Hit and lands it
## itself, so it flies on when its Skill and its Character are gone. It stops at the first hostile
## Hurtbox its Hit lands on, or with Pierce at the second, lands on each once, flies on past one its
## Hit misses, and stops at any wall. Its front reaches exactly its Range, never farther. A ball that
## can't fly ends where it starts. A ball frozen by a hitstop flies on after it. A ball outlives its
## Character, and an Enemy's goes into its Level and goes with it.
## after_each frees every ball a test threw: a ball lives beside its Character, not under it.

const ProjectileScene := preload("res://skills/fireball/ball.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")
const PlayerScene := preload("res://characters/player/player.tscn")
const FireballScene := preload("res://skills/fireball/fireball.tscn")
## The placeholder Support that adds Projectile count.
const COUNT_SUPPORT := preload("res://skills/modifiers/placeholder_projectile_count.tres")
## The placeholder Support that adds Chain.
const CHAIN_SUPPORT := preload("res://skills/modifiers/placeholder_chain.tres")

var hits: Array[Hurtbox] = [] # every Hurtbox a Hit landed on, in order, read from the zombies


func before_each() -> void:
	hits.clear()


func after_each() -> void:
	Engine.time_scale = 1.0 # in case a test froze it
	for ball in _balls():
		ball.free() # a ball lives beside its Character, not under it: free it, or it flies on into the next test


func test_flies_along_its_direction_then_disappears_after_its_range() -> void:
	var projectile: Projectile = add_child_autoqfree(ProjectileScene.instantiate())
	var snapshot := Snapshot.new([], {Projectile.PROJECTILE_SPEED: 60.0, Skill.RANGE: 5.0}, []) # 1 unit per frame at 60 Hz
	projectile.launch(Hit.new(snapshot, null, false), Vector3.ZERO, Vector3.LEFT)
	await wait_physics_frames(2)
	assert_lt(projectile.global_position.x, -0.5, "moving left")
	assert_almost_eq(projectile.global_position.z, 0.0, 0.001, "straight")
	await wait_physics_frames(8)
	assert_freed(projectile, "gone after 5 units")


func test_a_ball_in_flight_keeps_its_throws_snapshot() -> void:
	var fireball := _players_fireball()
	var farther := Modifier.new()
	var change := NumberChange.new()
	change.number = Skill.RANGE
	change.amount = 5.0
	farther.number_changes = [change]
	var modifiers: Array[Modifier] = [farther]
	fireball.try_activate(Vector3.RIGHT, modifiers)
	var ball: Projectile = _balls()[0]
	modifiers.clear() # the Character loses the Modifier while the ball flies
	assert_eq(ball.hit.snapshot.number(Skill.RANGE), 15.0, "still 10 + 5")
	assert_eq(fireball.snapshot(modifiers).number(Skill.RANGE), 10.0, "the next throw goes 10")


## The player's own Fireball, the player standing at the origin with its physics off (no camera
## here to read input against, as in test_player.gd).
func _players_fireball() -> Throw:
	var player: Player = add_child_autofree(PlayerScene.instantiate())
	player.set_physics_process(false)
	return player.get_node("Skills/Fireball")


## The balls in the test's node: those a test made itself and those the player's Fireball threw
## beside the player.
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


## A ball thrown from the origin along `Vector3.RIGHT`, looking on the layers hostile to the
## player's Faction (so its Hit lands on Enemies), carrying a Hit with `tags`, `projectile_speed`
## (0.25 units a frame at 15) and `chain` that does `damage` and no knockback or stagger: a Range of 12.
func _fire(tags: Array[StringName], projectile_speed := 15.0, damage := 0.0, chain := 0.0) -> Projectile:
	var numbers: Dictionary[StringName, float] = {
		Projectile.PROJECTILE_SPEED: projectile_speed, Skill.RANGE: 12.0, Skill.DAMAGE: damage, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0,
		Projectile.CHAIN: chain,
	}
	var hit := Hit.new(Snapshot.new(tags, numbers, []), null, false, Faction.hostile_mask(Faction.Id.PLAYER))
	var ball: Projectile = add_child_autoqfree(ProjectileScene.instantiate())
	ball.launch(hit, Vector3.ZERO, Vector3.RIGHT)
	return ball


func test_without_pierce_it_stops_at_the_first_enemy() -> void:
	var first := _zombie_at(2.0)
	_zombie_at(4.0)
	await wait_physics_frames(2) # the physics world learns where they stand
	var ball := _fire([])
	await wait_physics_frames(30)
	assert_eq(hits, [first])
	assert_freed(ball)


func test_a_piercing_ball_passes_through_the_first_enemy_and_stops_at_the_second() -> void:
	var first := _zombie_at(2.0)
	var second := _zombie_at(4.0)
	_zombie_at(6.0)
	await wait_physics_frames(2)
	var ball := _fire([&"Pierce"])
	await wait_physics_frames(40)
	assert_eq(hits, [first, second], "the third is never reached")
	assert_freed(ball)


func test_a_piercing_ball_never_passes_through_a_wall() -> void:
	var wall := StaticBody3D.new() # on the `world` layer, as walls are
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	add_child_autofree(wall)
	wall.global_position = Vector3(2.0, 0.5, 0.0)
	_zombie_at(4.0)
	await wait_physics_frames(2)
	var ball := _fire([&"Pierce"])
	await wait_physics_frames(30)
	assert_eq(hits, [], "the zombie behind the wall is never reached")
	assert_freed(ball)


func test_a_fast_ball_lands_on_a_hurtbox_it_grazes_whatever_the_phase_of_its_steps() -> void:
	# At Projectile speed 28 a step is 0.467. On a line 0.42 from a Hurtbox's centre, the ball
	# touches it (0.2 + 0.25 = 0.45) for 0.32 of its travel: shorter than a step, so a ball that only
	# looked where each step put it would miss it at some phases. Five phases a fifth of a step apart.
	for i in 5:
		var zombie := _zombie_at(3.0 + i * 28.0 / 60.0 / 5.0, 0.42)
		await wait_physics_frames(2)
		var ball := _fire([], 28.0)
		await wait_physics_frames(15)
		assert_eq(hits, [zombie], "phase %d: it landed" % i)
		assert_freed(ball, "phase %d: and stopped there" % i)
		hits.clear()
		zombie.get_parent().free()


func test_a_fast_ball_stops_at_a_thin_wall_whatever_the_phase_of_its_steps() -> void:
	# At Projectile speed 60 a step is 1.0, longer than the ball (0.4) and the wall (0.1) together.
	for i in 5:
		var wall := StaticBody3D.new() # on the `world` layer, as walls are
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = Vector3(0.1, 1.0, 1.0)
		wall.add_child(shape)
		add_child_autofree(wall)
		wall.global_position = Vector3(3.0 + i * 0.2, 0.5, 0.0)
		var behind := _zombie_at(wall.global_position.x + 1.0)
		await wait_physics_frames(2)
		var ball := _fire([], 60.0)
		var ended_at: Array[float] = []
		ball.tree_exiting.connect(func() -> void: ended_at.append(ball.global_position.x))
		await wait_physics_frames(15)
		assert_eq(hits, [] as Array[Hurtbox], "phase %d: the zombie behind the wall is never reached" % i)
		assert_freed(ball)
		assert_eq(ended_at.size(), 1)
		if ended_at.size() == 1:
			assert_lt(ended_at[0], wall.global_position.x - 0.05 - 0.2 + 0.01, "phase %d: it ends at the wall's near face" % i)
		hits.clear()
		wall.free()
		behind.get_parent().free()


func test_it_hits_an_enemy_only_once_even_when_it_touches_it_again() -> void:
	var first := _zombie_at(2.0)
	var second := _zombie_at(6.0)
	await wait_physics_frames(2)
	var ball := _fire([&"Pierce"])
	first.hit_taken.connect(func(_hit: Hit, _direction: Vector3) -> void:
		first.set_deferred(&"global_position", Vector3(4.0, 0.0, 0.0))) # knocked ahead of the ball
	await wait_physics_frames(40)
	assert_eq(hits, [first, second], "touching the first again neither hits it nor stops the ball")
	assert_freed(ball)


func test_a_ball_in_flight_keeps_pierce_when_the_modifier_goes() -> void:
	var fireball := _players_fireball()
	var modifiers: Array[Modifier] = [load("res://skills/modifiers/pierce.tres")]
	fireball.try_activate(Vector3.RIGHT, modifiers)
	var ball: Projectile = _balls()[0]
	modifiers.clear() # Pierce switched off while the ball flies
	assert_has(ball.hit.snapshot.tags, &"Pierce")
	assert_does_not_have(fireball.snapshot(modifiers).tags, &"Pierce", "the next throw doesn't pierce")


func test_a_piercing_ball_still_ends_at_its_range() -> void:
	var first := _zombie_at(2.0)
	_zombie_at(14.0) # past the Range of 12
	await wait_physics_frames(2)
	var ball := _fire([&"Pierce"])
	await wait_physics_frames(60)
	assert_eq(hits, [first])
	assert_freed(ball)


func test_a_fireball_hit_knocks_back_without_freezing_the_world() -> void:
	var fireball := _players_fireball()
	var zombie := _zombie_at(2.0)
	fireball.try_activate(Vector3.RIGHT, [])
	var lowest := 1.0 # sampled each frame, not in hit_taken: land() emits that before it plays the impact
	for i in 20:
		await wait_physics_frames(1)
		lowest = minf(lowest, Engine.time_scale)
	assert_eq(hits, [zombie], "hit once")
	assert_eq(lowest, 1.0, "the world never froze")
	assert_gt(zombie.global_position.x, 2.0, "knocked back")


func test_it_flies_through_a_hurtbox_of_its_throwers_faction() -> void:
	var friend: Hurtbox = preload("res://characters/hurtbox/hurtbox.tscn").instantiate()
	friend.collision_layer = Faction.layer(Faction.Id.PLAYER)
	add_child_autofree(friend)
	friend.global_position = Vector3(2.0, 0.0, 0.0)
	var zombie := _zombie_at(4.0)
	await wait_physics_frames(2)
	var ball := _fire([])
	await wait_physics_frames(30)
	assert_eq(hits, [zombie], "never hits the player's Faction, and isn't stopped by it")
	assert_freed(ball)


func test_a_fireball_lowers_a_zombies_health_by_its_damage() -> void:
	var fireball := _players_fireball()
	var zombie: Enemy = ZombieScene.instantiate()
	add_child_autofree(zombie)
	zombie.global_position = Vector3(2.0, 0.0, 0.0)
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, [])
	await wait_physics_frames(30)
	assert_eq(zombie.health.current, 30.0, "50 less the Fireball's Damage of 20")


func test_a_piercing_ball_passes_through_the_zombie_it_kills_and_stops_at_the_next() -> void:
	var fireball := _players_fireball()
	var dying: Enemy = _zombie_at(2.0).get_parent()
	dying.health.damage(40.0) # the Fireball's 20 kills it
	var deaths: Array[bool] = []
	dying.health.died.connect(func() -> void: deaths.append(true))
	var second := _zombie_at(4.0)
	var third := _zombie_at(6.0)
	await wait_physics_frames(2)
	watch_signals(second)
	watch_signals(third)
	fireball.try_activate(Vector3.RIGHT, [load("res://skills/modifiers/pierce.tres")])
	await wait_physics_frames(40)
	assert_eq(deaths.size(), 1, "the first is killed")
	assert_signal_emit_count(second, "hit_taken", 1, "the kill was its pierced Hit")
	assert_signal_not_emitted(third, "hit_taken", "it stopped at the second")


func test_a_piercing_ball_lands_its_throws_one_hit_on_both() -> void:
	var fireball := _players_fireball()
	var landed: Array[Hit] = []
	for x: float in [2.0, 4.0]:
		_zombie_at(x).hit_taken.connect(func(hit: Hit, _direction: Vector3) -> void: landed.append(hit))
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, [load("res://skills/modifiers/pierce.tres")])
	await wait_physics_frames(40)
	assert_eq(landed.size(), 2, "both zombies took a Hit")
	assert_same(landed[0], landed[1], "the throw's one Hit, not one per contact")
	assert_same(landed[0].dealer, fireball.character, "dealt by the player")


func test_a_ball_whose_character_is_freed_mid_flight_still_lands_its_hit() -> void:
	var fireball := _players_fireball()
	var zombie: Enemy = _zombie_at(3.0).get_parent()
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, [])
	fireball.character.free() # the player and its Fireball, with the ball in flight
	await wait_physics_frames(30)
	assert_eq(zombie.health.current, 30.0, "the ball flew on and landed its Hit")


func test_an_enemys_ball_goes_into_its_level_and_goes_with_it() -> void:
	var level: Node3D = add_child_autofree(Node3D.new()) # stands in for a Level
	var zombie: Enemy = ZombieScene.instantiate()
	level.add_child(zombie)
	var fireball: Throw = FireballScene.instantiate()
	zombie.add_skill(fireball)
	fireball.try_activate(Vector3.RIGHT, [])
	var balls := level.find_children("*", "Projectile", true, false)
	assert_eq(balls.size(), 1, "the zombie threw a ball")
	var ball: Node = balls[0]
	assert_eq(ball.get_parent(), level, "it is beside its Character, in the Level")
	level.free()
	assert_freed(ball, "it goes with its Level")


func test_a_ball_flies_on_past_a_zombie_its_hit_missed() -> void:
	var first := _zombie_at(2.0)
	(first.get_parent() as Enemy).health.damage(40.0) # 10 left: one ball's Hit kills it
	var second := _zombie_at(4.0)
	await wait_physics_frames(2)
	_fire([], 15.0, 10.0)
	_fire([], 15.0, 10.0) # side by side: both touch the first zombie in the same physics step
	await wait_physics_frames(20) # about 14 frames at 0.25 a frame to cross the 3.1 to the second zombie; the rest is slack
	assert_eq(hits, [first, second], "the ball whose Hit missed the dead zombie flew on to the second")


func test_a_fireballs_front_reaches_its_range() -> void:
	var fireball := _players_fireball()
	var zombie: Enemy = _zombie_at(10.15).get_parent() # its near side is 9.9 from the player's centre
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, [])
	await wait_physics_frames(55) # its flight takes 47 frames at Projectile speed 12, and one more to end; the rest is slack
	assert_eq(zombie.health.current, 30.0, "the ball's front reaches the Range of 10")


func test_a_fireball_never_touches_a_zombie_wholly_beyond_its_range() -> void:
	var fireball := _players_fireball()
	var zombie: Enemy = _zombie_at(10.35).get_parent() # its near side is 10.1 from the player's centre
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, [])
	await wait_physics_frames(55) # its flight takes 47 frames at Projectile speed 12, and one more to end; the rest is slack
	assert_eq(zombie.health.current, 50.0, "untouched")
	assert_eq(_balls(), [] as Array[Node], "the ball has ended")


func test_a_fireballs_last_step_is_cut_short_at_its_range() -> void:
	var fireball := _players_fireball()
	# Its near side is 10.02 from the player's centre. A step is 0.2, so an unclipped last step would
	# put the front at 10.05 and touch it; the clipped one stops the front at 10.0. The ball and the
	# Hurtbox's straight part are both at height 0.5, so the horizontal gap is the whole distance.
	var zombie: Enemy = _zombie_at(10.27).get_parent()
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, [])
	await wait_physics_frames(55) # 47 frames of flight and one to end; the rest is slack
	assert_eq(zombie.health.current, 50.0, "the front stopped at the Range of 10, short of its near side")


func test_a_ball_with_no_projectile_speed_ends() -> void:
	var ball := _fire([], 0.0)
	await wait_physics_frames(3)
	assert_freed(ball, "it can't fly, so it ends where it starts")


func test_a_ball_frozen_by_a_hitstop_flies_on_after_it() -> void:
	var zombie := _zombie_at(4.0)
	await wait_physics_frames(2)
	var ball := _fire([])
	Engine.time_scale = 0.0 # as a hitstop does
	await wait_physics_frames(10)
	assert_not_freed(ball, "a frozen ball waits")
	Engine.time_scale = 1.0
	await wait_physics_frames(30)
	assert_eq(hits, [zombie], "it flew on and hit the zombie")


# Projectile count (see GLOSSARY.md): one activation throws that many balls, each carrying the
# activation's one Hit with its full Damage, fanned FAN_ANGLE apart around the Aim, never past a
# full circle. Each ball is a ball as before: its own Pierce and its own list of Hurtboxes hit.


## A Modifier made for a test: `amount` more Projectile count, and nothing else.
func _more_balls(amount: float) -> Modifier:
	return _more(Projectile.PROJECTILE_COUNT, amount)


## A Modifier made for a test: `amount` more of the number called `number`, and nothing else.
func _more(number: StringName, amount: float) -> Modifier:
	var change := NumberChange.new()
	change.number = number
	change.amount = amount
	var modifier := Modifier.new()
	modifier.number_changes = [change]
	return modifier


## Throws `count` balls along +X from the player's `fireball` at the origin, first freeing the
## balls already thrown and running its Cooldown out, so one test can throw again.
func _throw(fireball: Throw, count: int) -> void:
	for ball in _balls():
		ball.free()
	fireball.cool_down(100.0)
	fireball.try_activate(Vector3.RIGHT, [_more_balls(count - 1)])


## Each ball's direction as its angle from +X about the up axis, in degrees, smallest first. Read
## the moment it is thrown from the origin: it starts LAUNCH_OFFSET out along its direction.
func _ball_angles() -> Array[float]:
	var angles: Array[float] = []
	for ball: Projectile in _balls():
		var out := Vector3(ball.global_position.x, 0.0, ball.global_position.z)
		angles.append(rad_to_deg(Vector3.RIGHT.signed_angle_to(out, Vector3.UP)))
	angles.sort()
	return angles


## A zombie `distance` from the origin, `degrees` from +X about the up axis: where the ball
## thrown that way meets it.
func _zombie_along(degrees: float, distance: float) -> Enemy:
	var zombie: Enemy = _zombie_at(0.0).get_parent()
	zombie.global_position = Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance
	return zombie


func test_projectile_count_is_one_by_default() -> void:
	var fireball := _players_fireball()
	fireball.try_activate(Vector3.RIGHT, [])
	assert_eq(_balls().size(), 1)


func test_each_count_throws_that_many_balls() -> void:
	var fireball := _players_fireball()
	for count: int in [2, 3, 5]:
		_throw(fireball, count)
		var balls := _balls()
		assert_eq(balls.size(), count)
		for ball: Projectile in balls:
			assert_same(ball.hit, (balls[0] as Projectile).hit, "%d balls: the activation's one Hit" % count)


func test_the_balls_fan_around_the_aim() -> void:
	var fireball := _players_fireball()
	_throw(fireball, 3)
	var angles := _ball_angles()
	assert_eq(angles.size(), 3)
	var expected: Array[float] = [-15.0, 0.0, 15.0]
	for i in 3:
		assert_almost_eq(angles[i], expected[i], 0.01, "one along the Aim, the others 15° either side")
	_throw(fireball, 2)
	angles = _ball_angles()
	assert_eq(angles.size(), 2)
	assert_almost_eq(angles[0], -7.5, 0.01, "none along the Aim: it lies between the two")
	assert_almost_eq(angles[1], 7.5, 0.01)


func test_the_fan_never_passes_a_full_circle() -> void:
	var fireball := _players_fireball()
	var apart: Dictionary[int, float] = {24: 15.0, 30: 12.0} # balls: degrees between neighbours
	for count in apart:
		_throw(fireball, count)
		var angles := _ball_angles()
		assert_eq(angles.size(), count)
		for i in range(1, count):
			assert_almost_eq(angles[i] - angles[i - 1], apart[count], 0.01, "%d balls: neighbours %s° apart" % [count, apart[count]])
		# Round the back, from the last to the first: the same gap, so no two share a direction.
		assert_almost_eq(angles[0] + 360.0 - angles[-1], apart[count], 0.01, "%d balls: and round the back" % count)


func test_each_ball_lands_the_full_hit() -> void:
	var fireball := _players_fireball()
	var zombies: Array[Enemy] = [_zombie_along(-15.0, 5.0), _zombie_along(0.0, 5.0), _zombie_along(15.0, 5.0)]
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, [_more_balls(2.0)])
	await wait_physics_frames(40)
	for zombie in zombies:
		assert_eq(zombie.health.current, 30.0, "50 less Fireball's full Damage of 20")


func test_several_balls_can_land_on_one_enemy() -> void:
	var fireball := _players_fireball()
	var zombie: Enemy = _zombie_at(1.2).get_parent() # all three balls touch it, the side ones 0.3 off their middle
	zombie.health.max_health = 100.0 # so the third landing isn't on a dead zombie
	zombie.health.restore()
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, [_more_balls(2.0)])
	await wait_physics_frames(20)
	assert_eq(hits.size(), 3, "each ball lands on it")
	assert_eq(zombie.health.current, 40.0, "60 Damage")


func test_each_ball_pierces_on_its_own() -> void:
	var fireball := _players_fireball()
	var hit_zombies: Array[Hurtbox] = []
	var missed: Array[Hurtbox] = []
	for degrees: float in [-7.5, 7.5]:
		hit_zombies.append(_zombie_along(degrees, 3.0).hurtbox)
		hit_zombies.append(_zombie_along(degrees, 6.0).hurtbox)
		missed.append(_zombie_along(degrees, 9.0).hurtbox)
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, [load("res://skills/modifiers/pierce.tres"), _more_balls(1.0)])
	await wait_physics_frames(50)
	assert_eq(hits.size(), 4, "each ball passes its first and stops at its second")
	for hurtbox in hit_zombies:
		assert_has(hits, hurtbox)
	for hurtbox in missed:
		assert_does_not_have(hits, hurtbox, "neither ball reaches its third")


func test_the_count_support_carries_its_own_price() -> void:
	var fireball := _players_fireball()
	var player := fireball.character as Player
	player.supports.append(COUNT_SUPPORT)
	assert_true(player.socket_support(fireball, 0, COUNT_SUPPORT))
	assert_eq(fireball.number(Projectile.PROJECTILE_COUNT, player.modifiers), 3.0)
	assert_almost_eq(fireball.number(Skill.DAMAGE, player.modifiers), 12.0, 0.001, "20 × 0.6")
	var zombies: Array[Enemy] = [_zombie_along(-15.0, 5.0), _zombie_along(0.0, 5.0), _zombie_along(15.0, 5.0)]
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, player.modifiers)
	await wait_physics_frames(40)
	for zombie in zombies:
		assert_almost_eq(zombie.health.current, 38.0, 0.001, "50 less 12")


func test_the_count_support_stacks_with_the_same_character_modifier() -> void:
	var fireball := _players_fireball()
	var player := fireball.character as Player
	player.supports.append(COUNT_SUPPORT)
	player.socket_support(fireball, 0, COUNT_SUPPORT)
	player.modifiers.append(COUNT_SUPPORT)
	assert_eq(fireball.number(Projectile.PROJECTILE_COUNT, player.modifiers), 5.0, "1 + 2 + 2")
	assert_almost_eq(fireball.number(Skill.DAMAGE, player.modifiers), 7.2, 0.001, "20 × 0.6 × 0.6")
	fireball.try_activate(Vector3.RIGHT, player.modifiers)
	assert_eq(_balls().size(), 5)


# Chain (see GLOSSARY.md): after its Hit lands, and once its Pierce is spent, a ball flies on Chain
# times, each time straight at where the nearest Enemy in sight to the one it just hit stood, never
# one it has hit, and its Range again from where it chained. With none, it ends. In these tests a
# zombie's Hurtbox is touched when the ball's centre is 0.45 from the zombie's (0.2 + 0.25).


func test_a_chaining_ball_flies_on_to_the_nearest_enemy_not_yet_hit() -> void:
	var first := _zombie_at(2.0)
	_zombie_at(0.5, -3.0) # the nearest to the thrower after the first, 3.35 from the first
	var nearest := _zombie_at(2.0, 2.5) # 2.5 from the first, 3.2 from the thrower
	await wait_physics_frames(2)
	var ball := _fire([], 15.0, 0.0, 1.0)
	await wait_physics_frames(40)
	assert_eq(hits, [first, nearest], "then it has no chain left")
	assert_freed(ball)


func test_it_chains_as_many_times_as_its_chain() -> void:
	var first := _zombie_at(2.0)
	var second := _zombie_at(2.0, 2.5)
	var third := _zombie_at(4.5, 2.5)
	_zombie_at(4.5, 5.0) # 2.5 from the third: next, had it a chain left
	await wait_physics_frames(2)
	var ball := _fire([], 15.0, 0.0, 2.0)
	await wait_physics_frames(60)
	assert_eq(hits, [first, second, third])
	assert_freed(ball)


func test_it_never_chains_back_to_an_enemy_it_hit() -> void:
	var first := _zombie_at(2.0)
	var second := _zombie_at(2.0, 2.5)
	await wait_physics_frames(2)
	var ball := _fire([], 15.0, 0.0, 3.0)
	await wait_physics_frames(40)
	assert_eq(hits, [first, second], "the first is the only Enemy left, and it was hit")
	assert_freed(ball, "it ends where the second stood, with chains left")


func test_it_ends_with_no_enemy_within_its_range() -> void:
	var first := _zombie_at(2.0)
	_zombie_at(2.0, 14.0) # its near side 13.75 from where the ball chains: past the Range of 12
	await wait_physics_frames(2)
	var ball := _fire([], 15.0, 0.0, 1.0)
	await wait_physics_frames(15) # about 7 frames to the first; a flight to the other would take 47
	assert_eq(hits, [first])
	assert_freed(ball, "it ended at the first instead of flying on")


func test_a_chain_is_spent_only_on_a_landing() -> void:
	var first := _zombie_at(2.0)
	(first.get_parent() as Enemy).health.damage(40.0) # 10 left: one ball's Hit kills it
	var second := _zombie_at(4.0)
	var third := _zombie_at(4.0, 2.0) # the nearest to the second
	await wait_physics_frames(2)
	_fire([], 15.0, 10.0, 1.0)
	_fire([], 15.0, 10.0, 1.0) # side by side: one lands on the first, the other's Hit misses it
	await wait_physics_frames(40)
	# The one that landed chains to the second and ends there; the one that missed flies on
	# along its line with its chain, lands on the second and chains to the third.
	assert_eq(hits.size(), 4, "the first (freed since it died), the second twice, the third")
	assert_eq(hits.count(second), 2)
	assert_eq(hits.count(third), 1, "the miss spent no chain")


func test_pierce_is_spent_before_chain() -> void:
	var first := _zombie_at(2.0)
	var second := _zombie_at(4.0)
	_zombie_at(6.0)
	_zombie_at(8.0)
	var side := _zombie_at(4.0, 1.5) # 1.5 from the second; the third is 2 from it
	await wait_physics_frames(2)
	var ball := _fire([&"Pierce"], 15.0, 0.0, 1.0)
	await wait_physics_frames(40)
	assert_eq(hits, [first, second, side], "through the first, lands on the second, chains to the side one")
	assert_freed(ball)


func test_a_chain_skips_an_enemy_out_of_sight() -> void:
	var first := _zombie_at(2.0)
	var wall := StaticBody3D.new() # on the `world` layer, as walls are
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(1.0, 1.0, 0.4)
	wall.add_child(shape)
	add_child_autofree(wall)
	wall.global_position = Vector3(2.0, 0.5, 1.0) # between the first and the nearest to it
	var hidden := _zombie_at(2.0, 2.0)
	var seen := _zombie_at(2.0, -3.0)
	await wait_physics_frames(2)
	var ball := _fire([], 15.0, 0.0, 1.0)
	await wait_physics_frames(40)
	assert_eq(hits, [first, seen], "the chain went to the one in sight")
	assert_does_not_have(hits, hidden)
	assert_freed(ball)


func test_a_chained_ball_flies_its_range_from_where_it_chained() -> void:
	var first := _zombie_at(2.0)
	var chained_to := _zombie_at(2.0, 3.0) # the Enemy it chains to
	await wait_physics_frames(2)
	var ball := _fire([], 15.0, 0.0, 1.0)
	var chained_at: Array[Vector3] = []
	first.hit_taken.connect(func(_hit: Hit, _direction: Vector3) -> void:
		chained_at.append(ball.global_position)
		# Out of the way once the ball has turned toward it: the ball flies on to its Range.
		(chained_to.get_parent() as Node3D).set_deferred(&"global_position", Vector3(30.0, 0.0, 30.0)))
	var ended_at: Array[Vector3] = []
	ball.tree_exiting.connect(func() -> void: ended_at.append(ball.global_position))
	await wait_physics_frames(80) # about 7 frames to the first, 48 of flight after the chain; the rest is slack
	assert_freed(ball)
	assert_eq(hits, [first], "the Enemy it chained to moved away and was never hit")
	var flown := Vector3(ended_at[0].x - chained_at[0].x, 0.0, ended_at[0].z - chained_at[0].z)
	# Its front, its radius 0.2 ahead of its centre, reaches the Range of 12 from where it chained.
	assert_almost_eq(flown.length(), 11.8, 0.001)
	var toward := Vector3(2.0 - chained_at[0].x, 0.0, 3.0 - chained_at[0].z)
	assert_almost_eq(flown.angle_to(toward), 0.0, 0.001, "straight at where the Enemy it chained to stood, no homing")


func test_each_ball_chains_on_its_own() -> void:
	var fireball := _players_fireball()
	var firsts: Array[Hurtbox] = [_zombie_along(-7.5, 5.0).hurtbox, _zombie_along(7.5, 5.0).hurtbox]
	var shared := _zombie_at(5.8) # 1.06 from each first zombie, nearer than they are to each other
	await wait_physics_frames(2)
	fireball.try_activate(Vector3.RIGHT, [_more_balls(1.0), _more(Projectile.CHAIN, 1.0)])
	await wait_physics_frames(40)
	for hurtbox in firsts:
		assert_eq(hits.count(hurtbox), 1)
	assert_eq(hits.count(shared), 2, "both balls chain to it, each landing on its own")


func test_the_chain_support_adds_two_chains() -> void:
	var fireball := _players_fireball()
	var player := fireball.character as Player
	assert_eq(fireball.number(Projectile.CHAIN, player.modifiers), 0.0, "none without it")
	player.supports.append(CHAIN_SUPPORT)
	assert_true(player.socket_support(fireball, 0, CHAIN_SUPPORT))
	assert_eq(fireball.number(Projectile.CHAIN, player.modifiers), 2.0)


func test_a_ball_that_cant_fly_never_chains() -> void:
	_zombie_at(0.6) # its Hurtbox overlaps the ball where it starts, 0.45 out
	_zombie_at(2.0, 2.0) # within Range, to chain to
	await wait_physics_frames(2)
	var ball := _fire([], 0.0, 0.0, 1.0)
	await wait_physics_frames(10)
	assert_eq(hits, [] as Array[Hurtbox], "it ends where it starts before it lands anything")
	assert_freed(ball)
