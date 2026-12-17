extends GutTest
## The Attack's Sweep along Facing: a Hurtbox counts when its centre lies inside it. Whether it
## is within Range is asked of the physics engine first (see test_hurtbox.gd).
## A swing's Hit freezes the world, unlike a projectile's (see test_projectile.gd).

const AttackScene := preload("res://skills/attack/attack.tscn")
const Fixture := preload("res://tests/fixture.gd")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")


func after_each() -> void:
	Engine.time_scale = 1.0 # a test that froze the world mustn't freeze the next


## The player's own Attack, the player standing at the origin.
func _players_attack() -> Attack:
	return Fixture.player(self).get_node("Skills/Attack")


func _at(degrees: float, distance: float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


func test_straight_ahead_within_range() -> void:
	assert_true(Attack.in_sweep(_at(0.0, 1.5), Vector3.FORWARD, 120.0))


func test_inside_and_outside_the_sweep() -> void:
	assert_true(Attack.in_sweep(_at(55.0, 1.0), Vector3.FORWARD, 120.0))
	assert_false(Attack.in_sweep(_at(65.0, 1.0), Vector3.FORWARD, 120.0))


func test_height_is_ignored() -> void:
	assert_true(Attack.in_sweep(_at(0.0, 1.0) + Vector3.UP * 0.5, Vector3.FORWARD, 120.0))


func test_an_enemy_pressed_against_the_player_is_hit_from_any_side() -> void:
	assert_true(Attack.in_sweep(_at(180.0, 0.4), Vector3.FORWARD, 120.0))


func test_a_swing_that_hits_two_enemies_freezes_the_world() -> void:
	var attack := _players_attack()
	var zombies: Array[Enemy] = []
	for z: float in [-0.4, 0.4]:
		var zombie: Enemy = ZombieScene.instantiate()
		add_child_autofree(zombie)
		zombie.global_position = Vector3(1.0, 0.0, z)
		zombies.append(zombie)
	await wait_physics_frames(2) # the physics world learns where they stand
	attack.try_activate(Vector3.RIGHT, [])
	assert_eq(Engine.time_scale, 0.0, "frozen")
	await wait_seconds(0.3, "past the hitstop and the Stagger")
	for zombie in zombies:
		assert_gt(zombie.global_position.x, 1.0, "both hit and knocked back")


# A swing hits the hostile Hurtboxes inside its Sweep and Range, and never one of its Character's Faction.

func test_a_swing_hits_a_zombie_and_not_the_players_faction_in_the_same_spot() -> void:
	var attack := _players_attack()
	var zombie: Enemy = ZombieScene.instantiate()
	add_child_autofree(zombie)
	zombie.global_position = Vector3(1.0, 0.0, 0.3)
	var friend: Hurtbox = preload("res://characters/hurtbox/hurtbox.tscn").instantiate()
	friend.collision_layer = Faction.layer(Faction.Id.PLAYER)
	add_child_autofree(friend)
	friend.global_position = zombie.global_position # in the same spot
	await wait_physics_frames(2) # the physics world learns where they stand
	watch_signals(zombie.hurtbox)
	watch_signals(friend)
	attack.try_activate(Vector3.RIGHT, [])
	assert_signal_emit_count(zombie.hurtbox, "hit_taken", 1)
	assert_signal_not_emitted(friend, "hit_taken")
	assert_eq(zombie.health.current, 40.0, "50 less the Attack's Damage of 10")


func test_an_enemys_swing_hits_the_players_faction_not_the_enemies() -> void:
	var swinger: Enemy = add_child_autofree(ZombieScene.instantiate())
	var attack: Attack = AttackScene.instantiate()
	swinger.add_skill(attack)
	var player_side: Hurtbox = preload("res://characters/hurtbox/hurtbox.tscn").instantiate()
	player_side.collision_layer = Faction.layer(Faction.Id.PLAYER)
	add_child_autofree(player_side)
	player_side.global_position = Vector3(1.0, 0.0, 0.3)
	var other: Enemy = add_child_autofree(ZombieScene.instantiate())
	other.global_position = Vector3(1.0, 0.0, -0.3)
	await wait_physics_frames(2) # the physics world learns where they stand
	watch_signals(player_side)
	watch_signals(other.hurtbox)
	watch_signals(swinger.hurtbox)
	attack.try_activate(Vector3.RIGHT, [])
	assert_signal_emit_count(player_side, "hit_taken", 1)
	assert_signal_not_emitted(other.hurtbox, "hit_taken", "another Enemy isn't hostile to an Enemy")
	assert_signal_not_emitted(swinger.hurtbox, "hit_taken", "nor is the swinger itself")


# One activation makes one Hit, whichever Hurtboxes it reaches.

func test_one_swing_lands_one_hit_dealt_by_the_player() -> void:
	var attack := _players_attack()
	var landed: Array[Hit] = []
	for z: float in [-0.4, 0.4]:
		var zombie: Enemy = ZombieScene.instantiate()
		add_child_autofree(zombie)
		zombie.global_position = Vector3(1.0, 0.0, z)
		zombie.hurtbox.hit_taken.connect(func(hit: Hit, _direction: Vector3) -> void: landed.append(hit))
	await wait_physics_frames(2) # the physics world learns where they stand
	attack.try_activate(Vector3.RIGHT, [])
	assert_eq(landed.size(), 2, "both zombies took a Hit")
	assert_same(landed[0], landed[1], "the same one")
	assert_same(landed[0].dealer, attack.character, "dealt by the player")


# An Enemy's Wind-up shows the wedge the swing will cover, along the Aim at the Snapshot's Range and
# Sweep, fading in; hide_wind_up() takes it away at once.

func _wedge(attack: Attack) -> MeshInstance3D:
	return attack.get_node(^"Swing")


func _wedge_alpha(attack: Attack) -> float:
	return (_wedge(attack).material_override as ShaderMaterial).get_shader_parameter("alpha")


func test_show_wind_up_places_the_wedge_along_the_aim_at_the_snapshots_range() -> void:
	var attack := _players_attack()
	var longer := NumberChange.new()
	longer.number = Skill.RANGE
	longer.amount = 1.0
	var modifier := Modifier.new()
	modifier.number_changes = [longer]
	attack.show_wind_up(Vector3(0.0, 0.0, 2.0), 0.2, [modifier])
	var swing_range := -_wedge(attack).basis.z # the wedge points along -Z, scaled to the Range
	assert_almost_eq(swing_range, Vector3(0.0, 0.0, attack.range + 1.0), Vector3.ONE * 0.001, "along the Aim, at the Snapshot's Range")
	await wait_physics_frames(6)
	assert_between(_wedge_alpha(attack), 0.01, Attack.SWING_ALPHA, "fading in")


func test_hide_wind_up_takes_the_wedge_away() -> void:
	var attack := _players_attack()
	attack.show_wind_up(Vector3.RIGHT, 0.2, [])
	await wait_physics_frames(6)
	attack.hide_wind_up()
	assert_eq(_wedge_alpha(attack), 0.0, "gone at once")
	await wait_physics_frames(6)
	assert_eq(_wedge_alpha(attack), 0.0, "and the fade in doesn't bring it back")
