extends GutTest
## A Burst (see GLOSSARY.md): the activation's own Hit landed again, at once, on every hostile
## Hurtbox within its Burst radius of a point and in sight of it, pushing each away from the point,
## with one impact and a white ring on the ground. Triggers say where a Skill bursts: where its
## ball ends (END), where its Hit kills (KILL), where Teleport lands (LANDING) or starts
## (DEPARTURE). A ball's Burst skips what that ball's Hit landed on, and a Burst's kills don't burst.
## after_each frees every ball a test threw: a ball lives beside its Character, not under it.
@warning_ignore_start("unsafe_call_argument")

const ProjectileScene := preload("res://skills/fireball/ball.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")
const PlayerScene := preload("res://characters/player/player.tscn")
const HurtboxScene := preload("res://characters/hurtbox/hurtbox.tscn")
const Floor := preload("res://tests/floor.gd")

## Where the Hurtboxes a Hit landed on were pushed, by Hurtbox, read from the zombies.
var pushes: Dictionary[Hurtbox, Vector3] = {}
## How many times a Hit landed on each Hurtbox.
var landings: Dictionary[Hurtbox, int] = {}
## Every ring a Burst put in the test's node during the test, in order. Recorded as each enters:
## a ring fades and frees itself in 0.16 s.
var rings: Array[Node3D] = []


func before_all() -> void:
	child_entered_tree.connect(func(node: Node) -> void:
		if node is Burst:
			rings.append(node as Node3D))


func before_each() -> void:
	pushes.clear()
	landings.clear()
	rings.clear()


func after_each() -> void:
	Engine.time_scale = 1.0 # in case a test froze it
	for ball in find_children("*", "Projectile", false, false):
		ball.free()
	for ring in find_children("*", "Burst", false, false):
		ring.free() # the fade stops while the world is frozen


## A zombie at `x`, `z`. A Hit landing on it is recorded in `pushes` and `landings`.
func _zombie_at(x: float, z := 0.0) -> Enemy:
	var zombie: Enemy = ZombieScene.instantiate()
	add_child_autofree(zombie)
	zombie.global_position = Vector3(x, 0.0, z)
	var hurtbox := zombie.hurtbox
	hurtbox.hit_taken.connect(func(_hit: Hit, direction: Vector3) -> void:
		pushes[hurtbox] = direction
		landings[hurtbox] = landings.get(hurtbox, 0) + 1)
	return zombie


## A wall a unit wide, on the `world` layer as walls are, standing at `x`, `z`.
func _wall_at(x: float, z := 0.0) -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	add_child_autofree(wall)
	wall.global_position = Vector3(x, 0.5, z)


## A Hit dealt by the player's Faction (it lands on Enemies) that bursts at each of `bursts_at`
## (one applied Modifier with a bursting Trigger for each), doing `damage`, no knockback or stagger,
## a Burst radius of 2, with `tags`, and the ball's numbers (`chain` among them) for when a ball
## carries it.
func _hit(bursts_at: Array[Trigger.When], damage := 20.0, freezes := false, projectile_speed := 12.0, chain := 0.0, tags: Array[StringName] = []) -> Hit:
	var numbers: Dictionary[StringName, float] = {
		Skill.RANGE: 12.0, Skill.DAMAGE: damage, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0, Skill.BURST_RADIUS: 2.0,
		Projectile.PROJECTILE_SPEED: projectile_speed, Projectile.CHAIN: chain,
	}
	var bursting := Modifier.new()
	for when in bursts_at:
		var trigger := Trigger.new()
		trigger.when = when
		trigger.burst = true
		bursting.triggers.append(trigger)
	return Hit.new(Snapshot.new(tags, numbers, [], [bursting]), null, freezes, Faction.hostile_mask(Faction.Id.PLAYER))


## A ball carrying `hit`, thrown from `from` along `Vector3.RIGHT`: 0.2 a frame at 12.
func _fire(hit: Hit, from := Vector3.ZERO) -> Projectile:
	var ball: Projectile = add_child_autoqfree(ProjectileScene.instantiate())
	ball.launch(hit, from, Vector3.RIGHT)
	return ball


## How many rings the balls left once every one has ended.
func _balls_end_then_count() -> int:
	await _balls_end()
	return rings.size()


## Waits until every ball has ended: a ring made the frame the last one ended is still there.
func _balls_end() -> void:
	for i in 120:
		if find_children("*", "Projectile", false, false).is_empty():
			return
		await wait_physics_frames(1)


func _health(zombie: Enemy) -> float:
	return zombie.health.current


## A thing in the tree for a Burst's ring to go beside.
func _beside() -> Node3D:
	return add_child_autofree(Node3D.new())


# The Burst itself.

func test_a_burst_lands_its_hit_on_every_hostile_hurtbox_in_its_radius() -> void:
	var near := _zombie_at(1.0)
	var edge := _zombie_at(-1.9)
	var far := _zombie_at(0.0, 3.0) # its body's edge is 2.75 away
	var own: Hurtbox = add_child_autofree(HurtboxScene.instantiate())
	own.collision_layer = Faction.layer(Faction.Id.PLAYER)
	own.hit_taken.connect(func(_hit: Hit, _direction: Vector3) -> void: landings[own] = 1)
	await wait_physics_frames(2) # the physics world learns where they stand
	Burst.land(_hit([]), _beside(), Vector3.ZERO, Vector3.RIGHT)
	assert_eq([_health(near), _health(edge), _health(far)], [30.0, 30.0, 50.0])
	assert_false(landings.has(own), "a Hurtbox of the player's Faction isn't hostile")
	assert_eq(rings.size(), 1, "a ring")


func test_a_burst_doesnt_reach_behind_a_wall() -> void:
	_wall_at(1.0) # from x 0.5 to 1.5
	var behind := _zombie_at(1.8) # its edge is 1.55 from the point, inside the radius
	var beside := _zombie_at(0.0, 1.2)
	await wait_physics_frames(2)
	Burst.land(_hit([]), _beside(), Vector3.ZERO, Vector3.RIGHT)
	assert_eq(_health(behind), 50.0, "the wall protects it")
	assert_eq(_health(beside), 30.0, "in sight, hit")


func test_a_balls_burst_at_a_wall_doesnt_reach_behind_it() -> void:
	_wall_at(2.0) # from x 1.5 to 2.5: the ball stops with its centre short of 1.5
	var behind := _zombie_at(3.0) # its edge 1.25 past the wall's face
	var beside := _zombie_at(1.0, 1.2)
	await wait_physics_frames(2)
	_fire(_hit([Trigger.When.END]))
	assert_eq(await _balls_end_then_count(), 1, "it burst at the wall")
	assert_eq(_health(behind), 50.0, "the wall protects it")
	assert_eq(_health(beside), 30.0, "on the ball's side, hit")


func test_a_burst_pushes_away_from_its_point() -> void:
	var right := _zombie_at(1.0)
	var back := _zombie_at(0.0, 1.0)
	var on := _zombie_at(0.0, 0.0)
	await wait_physics_frames(2)
	Burst.land(_hit([]), _beside(), Vector3.ZERO, Vector3.LEFT)
	assert_almost_eq(pushes[right.hurtbox], Vector3.RIGHT, Vector3.ONE * 0.001)
	assert_almost_eq(pushes[back.hurtbox], Vector3.BACK, Vector3.ONE * 0.001)
	assert_eq(pushes[on.hurtbox], Vector3.LEFT, "one at the point goes along the Skill's direction")


func test_a_burst_plays_one_impact() -> void:
	for x: float in [-1.0, 0.5, 1.0]:
		_zombie_at(x)
	await wait_physics_frames(2)
	var before := HitFeedback._hitstops
	Burst.land(_hit([], 0.0, true), _beside(), Vector3.ZERO, Vector3.RIGHT)
	assert_eq(landings.size(), 3, "three Enemies reached")
	assert_eq(HitFeedback._hitstops, before + 1, "one hitstop: one impact")


func test_burst_radius_is_a_number_of_every_skill() -> void:
	var player: Player = add_child_autofree(PlayerScene.instantiate())
	player.set_physics_process(false)
	var wider := Modifier.new()
	var change := NumberChange.new()
	change.number = Skill.BURST_RADIUS
	change.amount = 1.0
	wider.number_changes = [change]
	for skill in player.skills:
		assert_eq(skill.number(Skill.BURST_RADIUS, []), skill.burst_radius, skill.title) # 2 unless its scene says otherwise, as Nova's does
		assert_eq(skill.number(Skill.BURST_RADIUS, [wider]), skill.burst_radius + 1.0, skill.title)


# Where a ball ends.

func test_a_ball_with_an_end_burst_bursts_where_it_ends() -> void:
	# Three lanes, far enough apart that no Burst reaches another lane.
	var landed_on := _zombie_at(2.0) # after its landing
	var by_landing := _zombie_at(2.0, 1.5)
	_wall_at(2.0, 10.0) # at a wall
	var by_wall := _zombie_at(1.0, 11.2)
	var by_range_end := _zombie_at(11.6, 21.5) # at the end of its Range, on empty floor
	await wait_physics_frames(2)
	for lane: float in [0.0, 10.0, 20.0]:
		_fire(_hit([Trigger.When.END]), Vector3(0.0, 0.0, lane))
	assert_eq(await _balls_end_then_count(), 3, "a ring at each end")
	assert_eq(_health(landed_on), 30.0)
	assert_eq(_health(by_landing), 30.0)
	assert_eq(_health(by_wall), 30.0)
	assert_eq(_health(by_range_end), 30.0)


func test_a_ball_without_an_end_burst_doesnt_burst() -> void:
	_zombie_at(2.0)
	var by_landing := _zombie_at(2.0, 1.5)
	await wait_physics_frames(2)
	_fire(_hit([]))
	assert_eq(await _balls_end_then_count(), 0)
	assert_eq(_health(by_landing), 50.0)


func test_a_balls_burst_skips_what_its_hit_landed_on() -> void:
	var landed_on := _zombie_at(2.0)
	await wait_physics_frames(2)
	_fire(_hit([Trigger.When.END]))
	await _balls_end()
	assert_eq(_health(landed_on), 30.0, "20, not 40")
	assert_eq(landings[landed_on.hurtbox], 1)


func test_a_piercing_ball_bursts_only_where_it_finally_ends() -> void:
	_zombie_at(2.0)
	var by_first := _zombie_at(2.0, 1.5)
	var second := _zombie_at(7.0)
	await wait_physics_frames(2)
	_fire(_hit([Trigger.When.END], 20.0, false, 12.0, 0.0, [SkillTag.PIERCE]))
	await _balls_end()
	assert_eq(rings.size(), 1)
	assert_almost_eq(rings[0].global_position.x, 7.0, 0.8, "at the second zombie")
	assert_eq(_health(by_first), 50.0, "passing through the first isn't an end")
	assert_eq(_health(second), 30.0)


func test_a_chaining_ball_bursts_only_where_it_finally_ends() -> void:
	_zombie_at(2.0)
	_zombie_at(2.0, 3.0) # the one it chains to
	await wait_physics_frames(2)
	_fire(_hit([Trigger.When.END], 20.0, false, 12.0, 1.0))
	assert_eq(await _balls_end_then_count(), 1, "chaining from a landing isn't an end")
	assert_gt(rings[0].global_position.z, 1.5, "at the one it chained to")


func test_a_ball_that_kills_its_last_enemy_bursts_twice() -> void:
	_weak_zombie_at(2.0)
	var neighbour := _zombie_at(2.0, 1.5)
	await wait_physics_frames(2)
	_fire(_hit([Trigger.When.END, Trigger.When.KILL]))
	assert_eq(await _balls_end_then_count(), 2, "one for the kill, one for its end")
	assert_eq(_health(neighbour), 10.0, "it takes both")


func test_each_ball_bursts() -> void:
	var player: Player = add_child_autofree(PlayerScene.instantiate())
	player.set_physics_process(false)
	var fireball: Throw = player.get_node("Skills/Fireball")
	var more := Modifier.new()
	var change := NumberChange.new()
	change.number = Projectile.PROJECTILE_COUNT
	change.amount = 2.0
	more.number_changes = [change]
	var modifiers: Array[Modifier] = [more, preload("res://skills/modifiers/placeholder_burst_at_end.tres")]
	fireball.try_activate(Vector3.RIGHT, modifiers)
	assert_eq(await _balls_end_then_count(), 3)


func test_a_ball_that_cant_fly_bursts_where_it_starts() -> void:
	var touching := _zombie_at(0.8) # touching where the ball starts, 0.45 out
	await wait_physics_frames(2)
	_fire(_hit([Trigger.When.END], 20.0, false, 0.0))
	await _balls_end()
	assert_eq(rings.size(), 1)
	assert_almost_eq(rings[0].global_position.x, 0.45, 0.01, "where it starts")
	assert_eq(landings.get(touching.hurtbox, 0), 1, "once: from the Burst, the ball itself lands nothing")
	assert_eq(_health(touching), 30.0)


# Where a Hit kills.

## A zombie at `x`, `z` with only `left` Health left.
func _weak_zombie_at(x: float, z := 0.0, left := 10.0) -> Enemy:
	var zombie := _zombie_at(x, z)
	zombie.health.damage(zombie.health.max_health - left)
	return zombie


func test_a_kill_bursts_where_the_character_died() -> void:
	var killed := _weak_zombie_at(0.0)
	var neighbour := _zombie_at(1.5)
	var farther := _zombie_at(3.0)
	await wait_physics_frames(2)
	_hit([Trigger.When.KILL], 10.0).land({killed.hurtbox: Vector3.RIGHT})
	assert_eq(rings.size(), 1)
	assert_eq(_health(neighbour), 40.0)
	assert_eq(_health(farther), 50.0)
	assert_eq(landings[killed.hurtbox], 1, "the killed one isn't hit again")


func test_a_hit_that_doesnt_kill_doesnt_burst() -> void:
	var hit_one := _zombie_at(0.0)
	var neighbour := _zombie_at(1.5)
	await wait_physics_frames(2)
	_hit([Trigger.When.KILL], 10.0).land({hit_one.hurtbox: Vector3.RIGHT})
	assert_eq(rings.size(), 0)
	assert_eq(_health(neighbour), 50.0)


func test_a_bursts_kills_dont_burst() -> void:
	var killed := _weak_zombie_at(0.0)
	var right := _weak_zombie_at(1.5) # the Burst kills both at once
	var left := _weak_zombie_at(-1.5)
	var past_right := _zombie_at(3.2) # within 2 of the right one, not of the first
	var past_left := _zombie_at(-3.2)
	await wait_physics_frames(2)
	var hit := _hit([Trigger.When.KILL], 10.0)
	hit.land({killed.hurtbox: Vector3.RIGHT})
	assert_true(right.health.is_dead() and left.health.is_dead(), "the Burst killed both")
	assert_eq(rings.size(), 1, "only the first kill burst")
	assert_eq([_health(past_right), _health(past_left)], [50.0, 50.0])
	# Right after, a kill that isn't a Burst's bursts again.
	var next := _weak_zombie_at(0.0, 8.0)
	var by_next := _zombie_at(1.5, 8.0)
	await wait_physics_frames(2)
	hit.land({next.hurtbox: Vector3.RIGHT})
	assert_eq(rings.size(), 2)
	assert_eq(_health(by_next), 40.0)


# Where Teleport lands and starts.

## The player at the origin, with open floor around it (a Landing spot is always on floor) and
## Teleport's Branch `branch` chosen, or none.
func _teleport_with(branch: int) -> Teleport:
	var player: Player = add_child_autofree(PlayerScene.instantiate())
	player.set_physics_process(false)
	var teleport: Teleport = player.get_node("Skills/Teleport")
	if branch >= 0:
		teleport.choose(0, teleport.forks[0].branches[branch])
	return teleport


func test_teleport_bursts_where_it_lands() -> void:
	var floor := await Floor.add(self, [Rect2(-20, -20, 40, 40)])
	var teleport := _teleport_with(0) # arrival burst
	var landing := Vector3(teleport.range, 0.0, 0.0)
	var near := _zombie_at(landing.x, 1.2)
	var far := _zombie_at(landing.x, 3.5)
	var by_start := _zombie_at(0.0, 1.2)
	await wait_physics_frames(2)
	teleport.try_activate(Vector3.RIGHT, [])
	assert_eq(rings.size(), 1)
	assert_eq([_health(near), _health(far), _health(by_start)], [35.0, 50.0, 50.0])
	await Floor.remove(self, floor)


func test_teleport_without_a_burst_branch_hits_nothing() -> void:
	var floor := await Floor.add(self, [Rect2(-20, -20, 40, 40)])
	var teleport := _teleport_with(-1)
	var near := _zombie_at(teleport.range, 1.2)
	await wait_physics_frames(2)
	teleport.try_activate(Vector3.RIGHT, [])
	assert_eq(rings.size(), 0)
	assert_eq(_health(near), 50.0)
	await Floor.remove(self, floor)


func test_teleport_bursts_where_it_starts() -> void:
	var floor := await Floor.add(self, [Rect2(-20, -20, 40, 40)])
	var teleport := _teleport_with(1) # departure burst
	var by_start := _zombie_at(0.0, 1.2)
	var by_landing := _zombie_at(teleport.range, 1.2)
	await wait_physics_frames(2)
	teleport.try_activate(Vector3.RIGHT, [])
	assert_eq(rings.size(), 1)
	assert_eq([_health(by_start), _health(by_landing)], [35.0, 50.0])
	await Floor.remove(self, floor)
