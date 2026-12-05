extends GutTest
## The reach rule: an Enemy stops within `reach_distance` of its target and chases again only
## past `resume_distance`, so a small step by the player doesn't flick it between walking and
## standing.

var enemy: Enemy


func before_each() -> void:
	enemy = autofree(Enemy.new())
	enemy.reach_distance = 1.0
	enemy.resume_distance = 1.3


func test_keeps_chasing_outside_reach() -> void:
	assert_true(enemy.should_chase(true, 1.1))


func test_stops_within_reach() -> void:
	assert_false(enemy.should_chase(true, 0.9))


func test_stays_stopped_until_past_resume() -> void:
	assert_false(enemy.should_chase(false, 1.2))


func test_chases_again_past_resume() -> void:
	assert_true(enemy.should_chase(false, 1.4))



# Rule 29: an aggroed Enemy stops chasing while the player is dead, and stays where it is.

func test_an_aggroed_enemy_stands_still_while_the_player_is_dead() -> void:
	add_child_autofree(preload("res://scenes/sandbox.tscn").instantiate()) # a navmesh to chase on
	var player: Player = add_child_autofree(preload("res://characters/player/player.tscn").instantiate())
	player.set_physics_process(false) # no camera here to read input against, as in test_player.gd
	var zombie: Enemy = preload("res://characters/enemy/zombie.tscn").instantiate()
	add_child_autofree(zombie)
	zombie.global_position = Vector3(3.0, 0.0, 0.0)
	await wait_physics_frames(30)
	assert_lt(zombie.global_position.x, 2.9, "it chases the player")
	player.health.damage(player.health.max_health)
	await wait_physics_frames(5) # it slows to a stop
	var stopped_at := zombie.global_position
	await wait_physics_frames(30)
	assert_almost_eq(zombie.global_position, stopped_at, Vector3.ONE * 0.001, "it stays where it is")
	assert_gt(zombie.global_position.distance_to(player.global_position), zombie.reach_distance, "short of reach")
