extends GutTest
## An Enemy's Health bar shows only while Health is below its maximum, filled by current over
## maximum, and hides when its Enemy dies. The player's Character has none: the HUD shows its Health.

var player: Player
var attack: Attack
var zombie: Enemy


func before_each() -> void:
	player = add_child_autofree(preload("res://characters/player/player.tscn").instantiate())
	player.set_physics_process(false) # no camera here to read input against, as in test_player.gd
	attack = player.get_node("Skills/Attack")
	zombie = preload("res://characters/enemy/zombie.tscn").instantiate()
	add_child_autoqfree(zombie)
	zombie.global_position = Vector3(1.0, 0.0, 0.0)
	await wait_physics_frames(2) # the physics world learns where it stands


func after_each() -> void:
	Engine.time_scale = 1.0 # the hitstops the Hits started


## Swings the Attack (10 Damage) at the zombie `times` times, its Cooldown skipped.
func _swing(times: int) -> void:
	for i in times:
		attack.cooldown_left = 0.0
		attack.try_activate(Vector3.RIGHT, [])


func test_no_bar_at_full_health() -> void:
	assert_false(zombie.health_bar.visible)


func test_the_players_character_has_no_bar() -> void:
	assert_null(player.health_bar)
	player.health.damage(10.0)
	player.health.damage(90.0) # hurt, then dead: neither reaches for a bar
	assert_true(player.health.is_dead())


func test_a_hit_shows_the_bar_dropped_by_its_share() -> void:
	_swing(1)
	assert_true(zombie.health_bar.visible)
	assert_almost_eq(zombie.health_bar.fraction, 0.8, 0.001, "40 of 50")


func test_a_dying_zombie_hides_its_bar() -> void:
	_swing(5)
	assert_false(zombie.health_bar.visible)


func test_the_bar_shows_while_hurt_and_hides_when_healed_to_full() -> void:
	zombie.health.damage(10.0)
	assert_true(zombie.health_bar.visible, "hurt")
	assert_almost_eq(zombie.health_bar.fraction, 0.8, 0.001, "40 of 50")
	zombie.health.heal(10.0)
	assert_false(zombie.health_bar.visible, "back to full")


func test_the_lost_chunk_shows_for_a_moment_then_drops() -> void:
	var bar := zombie.health_bar
	_swing(1)
	assert_almost_eq(bar.lost, 1.0, 0.001, "the chunk reaches the old Health")
	bar._process(0.3)
	assert_almost_eq(bar.lost, 1.0, 0.001, "still there at 0.3 s")
	bar._process(0.2)
	assert_almost_eq(bar.lost, 0.8, 0.001, "gone at 0.5 s")
	var in_shader: float = bar.get_instance_shader_parameter(&"lost")
	assert_almost_eq(in_shader, 0.8, 0.001, "and in the shader")


func test_a_second_hit_keeps_the_whole_chunk() -> void:
	var bar := zombie.health_bar
	_swing(1)
	bar._process(0.3)
	_swing(1)
	assert_almost_eq(bar.lost, 1.0, 0.001, "from the first hit's Health")
	bar._process(0.3)
	assert_almost_eq(bar.lost, 1.0, 0.001, "for 0.4 s from the second")


func test_healing_shows_no_chunk() -> void:
	zombie.health.damage(30.0)
	zombie.health_bar._process(1.0)
	zombie.health.heal(10.0)
	assert_almost_eq(zombie.health_bar.lost, zombie.health_bar.fraction, 0.001)


func test_the_bar_blinks_under_a_quarter() -> void:
	zombie.health.damage(37.5)
	var low: bool = zombie.health_bar.get_instance_shader_parameter(&"low")
	assert_false(low, "at 25%")
	zombie.health.damage(1.0)
	low = zombie.health_bar.get_instance_shader_parameter(&"low")
	assert_true(low, "under it")
