extends GutTest
## Earning Experience and Supports (.scratch/skill-earning/spec.md): a kill by the player earns
## Experience, which raises the Character level and gives one point for each gained
## (.scratch/shared-points/spec.md), and rolls for a Drop, which the player's Character picks up by walking
## over it.
@warning_ignore_start("unsafe_call_argument")

const Fixture := preload("res://tests/fixture.gd")
const DropScene := preload("res://props/drop.tscn")

var player: Player


func before_each() -> void:
	player = Fixture.player(self)
	player.drops.chance = 0.0 # a test that wants Drops says so


func after_each() -> void:
	for drop in find_children("*", "Drop", false, false):
		drop.free()


## Lands a Hit dealt by `dealer` on `zombie`, with Damage enough to kill it.
func _kill(zombie: Enemy, dealer: Character) -> void:
	var numbers: Dictionary[StringName, float] = {
		Skill.DAMAGE: 1000.0, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0, Skill.BURST_RADIUS: 2.0,
	}
	var hit := Hit.new(Snapshot.new([], numbers, [], []), dealer, false, Faction.hostile_mask(Faction.Id.PLAYER))
	hit.land({zombie.hurtbox: Vector3.RIGHT})
	assert_true(zombie.health.is_dead(), "the Hit killed it")


func _drops() -> Array[Node]:
	return find_children("*", "Drop", false, false)


func test_experience_raises_the_character_level_at_what_it_needs() -> void:
	var level := CharacterLevel.new()
	for kill in 4:
		level.earn_kill()
	assert_eq([level.current, level.experience], [1, 4], "Character level 1 needs 5")
	level.earn_kill()
	assert_eq([level.current, level.experience, level.needed()], [2, 0, 10], "the 5th kill raises it, and Character level 2 needs 10")
	level.free()


func test_experience_past_the_need_counts_toward_the_next_character_level() -> void:
	var level := CharacterLevel.new()
	level.earn(7)
	assert_eq([level.current, level.experience], [2, 2])
	level.earn(45)
	assert_eq([level.current, level.experience], [5, 2], "one large gain raises several: 47 is 10, 15 and 20, with 2 past them")
	level.free()


func test_a_kill_by_the_players_hit_earns_experience_and_a_character_level_gives_one_point() -> void:
	for kill in 5:
		_kill(Fixture.zombie_at(self, Vector3(2.0 + kill, 0.0, 0.0), true), player)
	assert_eq(player.character_level.current, 2)
	assert_eq(player.build.points, 1, "one, however many Skills are slotted")


func test_one_large_gain_gives_a_point_for_each_character_level() -> void:
	player.character_level.earn(50) # 5, 10, 15 and 20: Character level 5
	assert_eq([player.character_level.current, player.build.points], [5, 4])


func test_a_point_gained_inside_a_dungeon_waits_until_outside() -> void:
	player.build.can_customise = false
	player.character_level.earn(5)
	var carrot_throw: Skill = player.get_node("Skills/CarrotThrow")
	var node := carrot_throw.tree_nodes()[0]
	assert_eq([player.build.invest(carrot_throw, node).refusal, player.build.points], [Build.LOCKED, 1])
	player.build.can_customise = true
	assert_eq(player.build.invest(carrot_throw, node).refusal, "", "spent once outside")
	assert_eq(player.build.points, 0)


func test_a_kill_by_the_attack_counts() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(1.0, 0.0, 0.0), true)
	zombie.health.damage(zombie.health.current - 1.0) # one Health left
	await wait_physics_frames(2) # the physics world learns where it stands
	var attack: Skill = player.get_node("Skills/Attack")
	assert_true(attack.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	assert_true(zombie.health.is_dead())
	assert_eq(player.character_level.experience, 1)


func test_a_kill_by_a_ball_counts_even_after_its_skill_is_unslotted() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	zombie.health.damage(zombie.health.current - 1.0)
	await wait_physics_frames(2)
	var fireball: Skill = player.get_node("Skills/Fireball")
	assert_true(fireball.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	for slot in SkillBar.SLOTS:
		player.skill_bar.set_skill(slot, null) # the Skill changes while the ball flies
	await wait_physics_frames(30)
	assert_true(zombie.health.is_dead())
	assert_eq(player.character_level.experience, 1)
	Fixture.free_thrown(self)


func test_a_bursts_kill_counts_for_the_player() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(1.0, 0.0, 0.0), true)
	zombie.health.damage(zombie.health.current - 1.0) # one Health left
	var numbers: Dictionary[StringName, float] = {
		Skill.DAMAGE: 5.0, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0, Skill.BURST_RADIUS: 2.0,
	}
	var hit := Hit.new(Snapshot.new([], numbers, [], []), player, false, Faction.hostile_mask(Faction.Id.PLAYER))
	await wait_physics_frames(1) # the zombie's Hurtbox in the physics space
	Burst.land(hit, player, Vector3.ZERO, Vector3.RIGHT)
	assert_true(zombie.health.is_dead())
	assert_eq(player.character_level.experience, 1)
	for ring in find_children("*", "Burst", false, false):
		ring.free()


func test_a_kill_dealt_by_anyone_else_earns_the_player_nothing() -> void:
	_kill(Fixture.zombie_at(self, Vector3(2.0, 0.0, 0.0), true), Fixture.zombie_at(self, Vector3(4.0, 0.0, 0.0), true))
	_kill(Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true), null)
	assert_eq(player.character_level.experience, 0)


func test_a_kill_can_leave_a_drop_where_the_killed_character_stood() -> void:
	player.drops.chance = 1.0
	player.drops.rolls.seed = 3
	var rolled := player.drops.roll() # what the seed rolls first
	player.drops.rolls.seed = 3
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	_kill(zombie, player)
	assert_eq(_drops().size(), 0, "added at the end of the step, not while the physics engine reports")
	await wait_process_frames(1)
	var drops := _drops()
	assert_eq(drops.size(), 1, "beside the killed Character")
	var drop: Drop = drops[0]
	assert_eq(drop.position, zombie.position)
	assert_eq(drop.support, rolled, "the seed decides it")


func test_a_drop_whose_level_is_freed_first_is_never_made() -> void:
	player.drops.chance = 1.0
	var level: Node3D = Node3D.new()
	add_child(level)
	var zombie: Enemy = Fixture.ZombieScene.instantiate()
	level.add_child(zombie)
	zombie.set_physics_process(false)
	_kill(zombie, player)
	level.free() # the Level changed in the same step
	await wait_process_frames(1)
	assert_eq(_drops().size(), 0, "and none was made to be left out of the tree")


func test_a_kill_leaves_no_drop_at_chance_0() -> void:
	_kill(Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true), player)
	await wait_process_frames(1)
	assert_eq(_drops().size(), 0)


func test_the_same_seed_rolls_the_same_supports() -> void:
	var drops := player.drops
	drops.chance = 0.5
	drops.rolls.seed = 7
	var first: Array[Modifier] = []
	for roll in 20:
		first.append(drops.roll())
	drops.rolls.seed = 7
	for roll in 20:
		assert_eq(drops.roll(), first[roll])
	assert_gt(first.count(null), 0, "some kills leave nothing")
	assert_lt(first.count(null), 20, "some leave a Support")


func test_walking_over_a_drop_puts_a_copy_in_the_collection_even_in_a_dungeon() -> void:
	player.build.can_customise = false
	player.build.collection.append(Player.PROOF_MODIFIERS["pierce"]) # a copy already owned
	var drop: Drop = DropScene.instantiate()
	drop.support = Player.PROOF_MODIFIERS["pierce"]
	add_child(drop)
	await wait_physics_frames(3)
	assert_eq(player.build.collection.count(Player.PROOF_MODIFIERS["pierce"]), 2, "one more copy")
	assert_true(not is_instance_valid(drop) or drop.is_queued_for_deletion(), "picked up")


func test_an_enemy_doesnt_pick_up_a_drop() -> void:
	Fixture.zombie_at(self, Vector3(5.0, 0.0, 0.0), true)
	var drop: Drop = DropScene.instantiate()
	drop.support = Player.PROOF_MODIFIERS["chain"]
	drop.position = Vector3(5.0, 0.0, 0.0) # under the zombie, away from the player
	add_child(drop)
	await wait_physics_frames(3)
	assert_true(is_instance_valid(drop) and not drop.is_queued_for_deletion(), "still on the ground")
	assert_eq(player.build.collection, [] as Array[Modifier])
