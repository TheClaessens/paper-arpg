extends GutTest
## The Ally: which Enemy it picks (nearest, within its sight radius, in sight, kept until it dies),
## its strikes once per cooldown with the player's Character as dealer, following the player,
## sinking away, and Enemies not noticing it.

const Floor := preload("res://tests/floor.gd")
const ZOMBIE := preload("res://characters/enemy/zombie.tscn")

var player: Player


func before_each() -> void:
	player = add_child_autofree(preload("res://characters/player/player.tscn").instantiate())
	player.set_physics_process(false) # no camera here to read input against, as in test_player.gd


func _ally(at: Vector3, acting := true) -> Ally:
	var ally: Ally = preload("res://characters/ally/ally.tscn").instantiate()
	var tags: Array[StringName] = []
	var numbers: Dictionary[StringName, float] = {Skill.DAMAGE: 8.0, Skill.KNOCKBACK: 0.2, Skill.STAGGER: 0.05}
	ally.hit = Hit.new(Snapshot.new(tags, numbers, []), player, false, Faction.hostile_mask(player.faction))
	add_child_autofree(ally)
	ally.global_position = at
	ally.set_physics_process(acting)
	return ally


func _zombie(at: Vector3) -> Enemy:
	var zombie: Enemy = add_child_autofree(ZOMBIE.instantiate())
	zombie.global_position = at
	zombie.set_physics_process(false) # stands where it is put
	return zombie


func test_picks_the_nearest_enemy_in_its_sight_radius() -> void:
	player.global_position = Vector3(0.0, 0.0, 50.0) # out of every zombie's Aggro
	var ally := _ally(Vector3.ZERO, false)
	var near := _zombie(Vector3(3.0, 0.0, 0.0))
	_zombie(Vector3(-5.0, 0.0, 0.0))
	await wait_physics_frames(2)
	assert_eq(ally.pick_target(null), near.hurtbox)


func test_picks_no_enemy_past_its_sight_radius() -> void:
	player.global_position = Vector3(0.0, 0.0, 50.0)
	var ally := _ally(Vector3.ZERO, false)
	_zombie(Vector3(ally.sight_radius + 0.5, 0.0, 0.0))
	await wait_physics_frames(2)
	assert_null(ally.pick_target(null))


func test_picks_no_enemy_behind_a_wall() -> void:
	player.global_position = Vector3(0.0, 0.0, 50.0)
	var ally := _ally(Vector3.ZERO, false)
	_zombie(Vector3(3.0, 0.0, 0.0))
	var wall := StaticBody3D.new() # on the `world` layer, as walls are
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	add_child_autofree(wall)
	wall.global_position = Vector3(1.5, 0.5, 0.0)
	await wait_physics_frames(2)
	assert_null(ally.pick_target(null))


func test_keeps_its_enemy_when_another_comes_nearer_until_it_dies() -> void:
	player.global_position = Vector3(0.0, 0.0, 50.0)
	var ally := _ally(Vector3.ZERO, false)
	var first := _zombie(Vector3(3.0, 0.0, 0.0))
	var nearer := _zombie(Vector3(-1.5, 0.0, 0.0))
	await wait_physics_frames(2)
	assert_eq(ally.pick_target(first.hurtbox), first.hurtbox, "it keeps the one it chases")
	first.health.damage(first.health.max_health)
	assert_eq(ally.pick_target(first.hurtbox), nearer.hurtbox, "a dead one is let go of")


func test_strikes_once_per_cooldown() -> void:
	player.global_position = Vector3(0.0, 0.0, 50.0)
	var zombie := _zombie(Vector3(0.8, 0.0, 0.0))
	var ally := _ally(Vector3.ZERO)
	var full := zombie.health.current
	await wait_seconds(Standee.SINK_TIME + 0.1)
	assert_eq(zombie.health.current, full - 8.0, "it strikes once it has risen, by the Enemy")
	await wait_seconds(ally.cooldown - 0.3)
	assert_eq(zombie.health.current, full - 8.0, "and not again within its cooldown")
	await wait_seconds(0.5)
	assert_eq(zombie.health.current, full - 16.0, "and again once its cooldown is over")


func test_its_kill_is_the_players() -> void:
	player.global_position = Vector3(0.0, 0.0, 50.0)
	var zombie := _zombie(Vector3(0.8, 0.0, 0.0))
	zombie.health.damage(zombie.health.max_health - 1.0)
	watch_signals(player)
	_ally(Vector3.ZERO)
	await wait_seconds(Standee.SINK_TIME + 0.1) # it strikes once it has risen
	assert_signal_emitted_with_parameters(player, &"killed", [zombie])


func test_with_no_enemy_it_walks_to_the_player_and_stands_short_of_them() -> void:
	var region: NavigationRegion3D = await Floor.add(self, [Rect2(-10.0, -10.0, 20.0, 20.0)])
	var ally := _ally(Vector3(6.0, 0.0, 0.0))
	# This floor lies at y 0, not at the 0.2 a Level's bakes at: with the offset no path point is ever reached.
	(ally.get_node(^"Chase") as Chase).path_height_offset = 0.0
	await wait_seconds(3.0)
	var distance := ally.global_position.distance_to(player.global_position)
	assert_between(distance, ally.follow_distance - 0.3, ally.follow_distance + 0.3)
	await Floor.remove(self, region)


func test_enemies_dont_notice_it() -> void:
	player.global_position = Vector3(0.0, 0.0, 50.0)
	var zombie := _zombie(Vector3(1.0, 0.0, 0.0))
	var noticed: Array[Node3D] = []
	(zombie.get_node(^"Aggro") as Aggro).aggroed.connect(noticed.append)
	var ally := _ally(Vector3.ZERO, false)
	await wait_physics_frames(5)
	assert_does_not_have(noticed, ally)


func test_told_to_go_it_sinks_and_is_gone() -> void:
	var ally := _ally(Vector3.ZERO, false)
	ally.sink()
	await wait_for_signal(ally.sunk, 2.0)
	await wait_physics_frames(1)
	assert_false(is_instance_valid(ally))
