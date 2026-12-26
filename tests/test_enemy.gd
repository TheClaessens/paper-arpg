extends GutTest
## An Enemy with its Chase: the reach and path rules are the Chase's (test_chase.gd).

const Fixture := preload("res://tests/fixture.gd")


# Rule 29: an aggroed Enemy stops chasing while the player is dead, and stays where it is.

func test_an_aggroed_enemy_stands_still_while_the_player_is_dead() -> void:
	add_child_autofree(preload("res://scenes/sandbox.tscn").instantiate()) # a navmesh to chase on
	var player := Fixture.player(self)
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0))
	await wait_physics_frames(30)
	assert_lt(zombie.global_position.x, 2.9, "it chases the player")
	player.health.damage(player.health.max_health)
	await wait_physics_frames(5) # it slows to a stop
	var stopped_at := zombie.global_position
	await wait_physics_frames(30)
	assert_almost_eq(zombie.global_position, stopped_at, Vector3.ONE * 0.001, "it stays where it is")
	assert_gt(zombie.global_position.distance_to(player.global_position), (zombie.get_node(^"Chase") as Chase).reach_distance, "short of reach")


# The zombie's Attack, after a Wind-up: it stands still facing the Aim fixed at the start, and the
# Attack activates when the Wind-up runs out. A Stagger or its death ends the Wind-up with nothing
# activated. Without a navmesh, as in all but the first, a zombie out of Range stands where it is put.

func after_each() -> void:
	Engine.time_scale = 1.0 # a test that froze the world mustn't freeze the next


## A zombie winding up on the player at the origin, from within its Attack's Range.
func _winding_up(player: Player) -> Enemy:
	var zombie := Fixture.zombie_at(self, Vector3(1.2, 0.0, 0.0))
	await wait_physics_frames(3) # its Aggro notices the player, and it starts
	assert_true(_wind_up(zombie).is_active(), "winding up")
	assert_eq(player.health.current, player.health.max_health, "nothing landed yet")
	return zombie


func _wind_up(zombie: Enemy) -> WindUp:
	return zombie.get_node(^"WindUp")


func _attack(zombie: Enemy) -> Attack:
	return zombie.get_node(^"Skills/Attack")


func _wedge_alpha(zombie: Enemy) -> float:
	var swing: MeshInstance3D = _attack(zombie).get_node(^"Swing")
	return (swing.material_override as ShaderMaterial).get_shader_parameter("alpha")


# On the sandbox's navmesh, so avoidance answers it every frame, as in play.
func test_a_zombie_with_the_player_within_range_winds_up_and_stands_still() -> void:
	add_child_autofree(preload("res://scenes/sandbox.tscn").instantiate()) # a navmesh to chase on
	var player := Fixture.player(self)
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0))
	var frames := 0
	while not _wind_up(zombie).is_active() and frames < 120:
		await wait_physics_frames(1)
		frames += 1
	assert_true(_wind_up(zombie).is_active(), "it walked in and started one")
	var started_at := zombie.global_position
	assert_almost_eq(_wind_up(zombie).aim, Vector3(-started_at.x, 0.0, -started_at.z), Vector3.ONE * 0.001, "aimed at the player")
	await wait_physics_frames(10)
	assert_true(_wind_up(zombie).is_active(), "still winding up")
	assert_almost_eq(zombie.global_position, started_at, Vector3.ONE * 0.001, "the walk it came in on doesn't carry it on")
	assert_eq(player.health.current, player.health.max_health, "nothing landed yet")


# On the sandbox's navmesh too: without one it doesn't walk, and there is no chase to stop.
func test_a_chasing_zombie_slides_its_whole_knockback() -> void:
	assert_almost_eq(await _knocked_back([]), 0.35, 0.01, "with no step toward the player")


# Avoidance pushes a zombie out of the way of those walking up behind it. The nearest bumps into it as
# the slide ends, which costs it a little; one frame of avoidance would cost it 0.04 more.
func test_a_pack_behind_it_doesnt_push_a_staggered_zombie_on() -> void:
	assert_gt(await _knocked_back([1.5, 2.2, 2.9]), 0.32, "nearly the whole push")


## How far a zombie chasing the player is knocked back by a push of 0.35, with other zombies as far
## behind it as `behind` says.
func _knocked_back(behind: Array[float]) -> float:
	add_child_autofree(preload("res://scenes/sandbox.tscn").instantiate()) # a navmesh to chase on
	Fixture.player(self)
	var zombie := Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0))
	for distance in behind:
		Fixture.zombie_at(self, Vector3(4.0 + distance, 0.0, 0.1))
	await wait_physics_frames(25)
	assert_lt(zombie.velocity.x, -1.0, "it walks at the player")
	var hit_at := zombie.global_position.x
	var stagger: Stagger = zombie.get_node(^"Stagger")
	stagger.start(Vector3(0.35, 0.0, 0.0), 0.3)
	await wait_physics_frames(18)
	assert_false(stagger.is_active(), "the Stagger just ended")
	return zombie.global_position.x - hit_at


func test_with_the_player_out_of_range_it_starts_none() -> void:
	Fixture.player(self)
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0))
	await wait_physics_frames(10)
	assert_false(_wind_up(zombie).is_active())


func test_when_the_wind_up_runs_out_the_attack_hits_the_player() -> void:
	var player := Fixture.player(self)
	var zombie: Enemy = await _winding_up(player)
	await wait_seconds(0.6, "past the Wind-up")
	assert_eq(player.health.current, player.health.max_health - _attack(zombie).damage, "less the Attack's Damage")
	assert_false(_attack(zombie).is_ready(), "the Attack is on Cooldown")


func test_a_player_who_left_the_wedge_keeps_their_health() -> void:
	var player := Fixture.player(self)
	var zombie: Enemy = await _winding_up(player)
	# To the zombie's side: still within its Range and past POINT_BLANK, but 90° off the Aim, outside
	# the 90° Sweep. A swing aimed at the player now would hit them.
	player.global_position = Vector3(1.2, 0.0, 1.0)
	await wait_seconds(0.6, "past the Wind-up")
	assert_false(_attack(zombie).is_ready(), "it swung along the Aim fixed at the start")
	assert_eq(player.health.current, player.health.max_health, "and missed")


func test_a_staggering_hit_ends_the_wind_up() -> void:
	var player := Fixture.player(self)
	var zombie: Enemy = await _winding_up(player)
	await wait_physics_frames(10) # the wedge has faded in some way
	assert_gt(_wedge_alpha(zombie), 0.0, "the wedge shows")
	(player.get_node(^"Skills/Attack") as Attack).try_activate(Vector3.RIGHT, []) # Stagger 0.05 s
	await wait_seconds(0.2, "past the hitstop and the Stagger")
	assert_false(_wind_up(zombie).is_active(), "ended")
	assert_eq(_wedge_alpha(zombie), 0.0, "the wedge is gone")
	# The knockback leaves it out of Range, so it doesn't start over while the test waits.
	assert_gt(zombie.global_position.length(), _attack(zombie).range, "knocked out of Range")
	await wait_seconds(1.0, "twice the whole Wind-up, far past what it had left")
	assert_true(_attack(zombie).is_ready(), "nothing activated: no Cooldown")
	assert_eq(player.health.current, player.health.max_health, "no Damage")


func test_a_hit_with_a_stagger_of_0_doesnt_end_the_wind_up() -> void:
	var player := Fixture.player(self)
	var zombie: Enemy = await _winding_up(player)
	var players_attack: Attack = player.get_node(^"Skills/Attack")
	players_attack.stagger = 0.0
	players_attack.try_activate(Vector3.RIGHT, [])
	await wait_seconds(0.2, "past the hitstop")
	assert_true(_wind_up(zombie).is_active(), "still winding up")
	await wait_seconds(0.5, "past the Wind-up")
	assert_eq(player.health.current, player.health.max_health - _attack(zombie).damage, "it lands")


func test_a_zombie_killed_during_the_wind_up_deals_nothing() -> void:
	var player := Fixture.player(self)
	var zombie: Enemy = await _winding_up(player)
	zombie.health.damage(zombie.health.max_health)
	assert_false(_wind_up(zombie).is_active(), "ended")
	await wait_seconds(0.6, "past the Wind-up")
	assert_eq(player.health.current, player.health.max_health)


# A Wind-up of no length, or no WindUp at all: the Skill activates at once.

func test_a_wind_up_of_0_seconds_activates_at_once() -> void:
	var player := Fixture.player(self)
	var zombie := Fixture.zombie_at(self, Vector3(1.2, 0.0, 0.0))
	_wind_up(zombie).seconds = 0.0
	await wait_physics_frames(3) # the frames a 0.5 s Wind-up takes to start (see _winding_up())
	assert_false(_wind_up(zombie).is_active(), "no Wind-up")
	assert_eq(player.health.current, player.health.max_health - _attack(zombie).damage, "it landed")
	assert_false(_attack(zombie).is_ready(), "the Attack is on Cooldown")


func test_a_zombie_without_a_wind_up_activates_at_once() -> void:
	var player := Fixture.player(self)
	var zombie: Enemy = Fixture.ZombieScene.instantiate()
	zombie.get_node(^"WindUp").free() # before it is ready, so it never finds one
	add_child_autofree(zombie)
	zombie.global_position = Vector3(1.2, 0.0, 0.0)
	await wait_physics_frames(3)
	assert_eq(player.health.current, player.health.max_health - _attack(zombie).damage, "it landed")
	assert_false(_attack(zombie).is_ready(), "the Attack is on Cooldown")


# An Aim needs a direction on the ground.

func test_a_player_right_on_the_zombie_starts_no_wind_up() -> void:
	Fixture.player(self)
	var zombie := Fixture.zombie_at(self, Vector3.ZERO)
	await wait_physics_frames(10)
	assert_false(_wind_up(zombie).is_active())
	assert_true(_attack(zombie).is_ready(), "nothing activated")
	assert_push_error_count(0, "no refused Aim")
	assert_engine_error_count(0, "no wedge looking at nothing")


func test_slowed_it_walks_slower_and_with_all_its_speed_gone_it_stands() -> void:
	add_child_autofree(preload("res://scenes/sandbox.tscn").instantiate()) # a navmesh to chase on
	Fixture.player(self)
	var zombie := Fixture.zombie_at(self, Vector3(5.0, 0.0, 0.0))
	var walked: Array[float] = []
	for share: float in [0.0, 0.5, 1.0]:
		zombie.global_position = Vector3(5.0, 0.0, 0.0)
		zombie.slow(self, share)
		await wait_physics_frames(10) # up to speed
		var from := zombie.global_position
		await wait_physics_frames(30)
		walked.append(from.distance_to(zombie.global_position))
	assert_gt(walked[0], 1.0)
	assert_almost_eq(walked[1], walked[0] / 2.0, 0.1)
	assert_almost_eq(walked[2], 0.0, 0.01)
