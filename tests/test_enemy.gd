extends GutTest
## An Enemy with its Chase: the reach and path rules are the Chase's (test_chase.gd).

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
	assert_gt(zombie.global_position.distance_to(player.global_position), (zombie.get_node(^"Chase") as Chase).reach_distance, "short of reach")
