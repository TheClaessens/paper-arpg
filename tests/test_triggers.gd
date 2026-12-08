extends GutTest
## Triggers (see GLOSSARY.md): a "when this happens, do that" a Modifier carries, fired from the
## activation's Snapshot for the Modifiers that applied. At one moment it bursts once at most and
## gives every Timed Modifier its Triggers give, to the Hit's dealer. Nothing a Burst sets off bursts.
## after_each frees every ball and ring a test left: they live beside their Character, not under it.
@warning_ignore_start("unsafe_call_argument")

const PlayerScene := preload("res://characters/player/player.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")
const ProjectileScene := preload("res://skills/fireball/projectile.tscn")


func after_each() -> void:
	for node in find_children("*", "Projectile", false, false) + find_children("*", "Burst", false, false):
		node.free()


## A Modifier that lasts `seconds` when given, with no effect of its own.
func _timed(seconds := 3.0) -> Modifier:
	var timed := Modifier.new()
	timed.lasts = seconds
	return timed


func _trigger(when: Trigger.When, burst: bool, give: Modifier = null) -> Trigger:
	var trigger := Trigger.new()
	trigger.when = when
	trigger.burst = burst
	trigger.give = give
	return trigger


func _carrying(triggers: Array[Trigger]) -> Modifier:
	var modifier := Modifier.new()
	modifier.triggers = triggers
	return modifier


## A Hit dealt by `dealer` for the player's Faction, made with `applied`, doing `damage`.
func _hit(dealer: Character, applied: Array[Modifier], damage := 0.0) -> Hit:
	var numbers: Dictionary[StringName, float] = {
		Skill.RANGE: 12.0, Skill.DAMAGE: damage, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0, Skill.BURST_RADIUS: 2.0,
		Fireball.PROJECTILE_SPEED: 12.0, Fireball.CHAIN: 0.0,
	}
	return Hit.new(Snapshot.new([], numbers, [], applied), dealer, false, Faction.hostile_mask(Faction.Id.PLAYER))


func _rings() -> int:
	return find_children("*", "Burst", false, false).size()


func test_a_snapshot_lists_the_applied_modifiers_triggers_for_a_moment_in_order() -> void:
	var first := _trigger(Trigger.When.END, true)
	var second := _trigger(Trigger.When.END, false, _timed())
	var at_kill := _trigger(Trigger.When.KILL, true)
	var missed := _carrying([_trigger(Trigger.When.END, true)])
	missed.filter = [SkillTag.MELEE]
	var modifiers: Array[Modifier] = [_carrying([first, at_kill]), missed, _carrying([second])]
	var snapshot := Snapshot.of([SkillTag.SPELL], {}, modifiers)
	assert_eq(snapshot.triggers(Trigger.When.END), [first, second] as Array[Trigger])
	assert_eq(snapshot.triggers(Trigger.When.KILL), [at_kill] as Array[Trigger])
	assert_eq(snapshot.triggers(Trigger.When.LANDING), [] as Array[Trigger])


func test_at_one_moment_it_bursts_once_and_every_trigger_gives() -> void:
	var dealer: Character = autofree(Character.new())
	var one := _timed()
	var other := _timed(5.0)
	var applied: Array[Modifier] = [
		_carrying([_trigger(Trigger.When.END, true, one)]),
		_carrying([_trigger(Trigger.When.END, true, other)]),
	]
	var beside: Node3D = add_child_autofree(Node3D.new())
	Trigger.fire(Trigger.When.END, _hit(dealer, applied), beside, Vector3.ZERO, Vector3.RIGHT)
	assert_eq(_rings(), 1, "one Burst")
	assert_eq(dealer.timed, {one: 3.0, other: 5.0} as Dictionary[Modifier, float])


func test_a_moment_fires_only_its_own_triggers() -> void:
	var dealer: Character = autofree(Character.new())
	var applied: Array[Modifier] = [_carrying([_trigger(Trigger.When.KILL, true, _timed())])]
	var beside: Node3D = add_child_autofree(Node3D.new())
	Trigger.fire(Trigger.When.END, _hit(dealer, applied), beside, Vector3.ZERO, Vector3.RIGHT)
	assert_eq(_rings(), 0)
	assert_true(dealer.timed.is_empty())


func test_a_balls_end_gives_its_thrower_a_timed_modifier() -> void:
	var thrower: Character = autofree(Character.new())
	var timed := _timed()
	var ball: Projectile = add_child_autoqfree(ProjectileScene.instantiate())
	ball.launch(_hit(thrower, [_carrying([_trigger(Trigger.When.END, false, timed)])]), Vector3.ZERO, Vector3.RIGHT)
	assert_true(thrower.timed.is_empty(), "not while it flies")
	await wait_physics_frames(70) # 12 a second, a Range of 12
	assert_true(not is_instance_valid(ball) or ball.is_queued_for_deletion(), "it ended")
	assert_eq(thrower.timed, {timed: 3.0} as Dictionary[Modifier, float])
	assert_eq(_rings(), 0, "giving isn't bursting")


func test_a_ball_whose_thrower_is_gone_still_ends() -> void:
	var thrower := Character.new()
	var hit := _hit(thrower, [_carrying([_trigger(Trigger.When.END, false, _timed())])])
	thrower.free()
	var ball: Projectile = add_child_autoqfree(ProjectileScene.instantiate())
	ball.launch(hit, Vector3.ZERO, Vector3.RIGHT)
	await wait_physics_frames(70)
	assert_true(not is_instance_valid(ball) or ball.is_queued_for_deletion(), "it ended")


func test_a_bursts_kill_gives_but_doesnt_burst() -> void:
	var dealer: Character = autofree(Character.new())
	var timed := _timed()
	var applied: Array[Modifier] = [_carrying([_trigger(Trigger.When.KILL, true, timed)])]
	var killed: Enemy = add_child_autofree(ZombieScene.instantiate())
	killed.set_physics_process(false)
	killed.global_position = Vector3(1.0, 0.0, 0.0)
	killed.health.damage(killed.health.max_health - 5.0)
	await wait_physics_frames(2) # the physics world learns where it stands
	var beside: Node3D = add_child_autofree(Node3D.new())
	Burst.land(_hit(dealer, applied, 10.0), beside, Vector3.ZERO, Vector3.RIGHT)
	assert_true(killed.health.is_dead())
	assert_eq(_rings(), 1, "the Burst's own ring, no second")
	assert_eq(dealer.timed, {timed: 3.0} as Dictionary[Modifier, float], "its kill still gives")


# The placeholder Branch, end to end: a ball's end gives a Timed Modifier.

func test_after_a_ball_ends_the_attack_swings_all_round() -> void:
	var player: Player = add_child_autofree(PlayerScene.instantiate())
	player.set_physics_process(false) # no camera here to read input against
	var fireball: Fireball = player.get_node("Skills/Fireball")
	var attack: Attack = player.get_node("Skills/Attack")
	fireball.skill_level = 2
	assert_eq(fireball.choose(0, fireball.forks[0].branches[2]), [] as Array[Modifier])
	assert_true(fireball.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	assert_eq(attack.number(Attack.SWEEP, player.activation_modifiers()), 120.0, "not while the ball flies")
	await wait_physics_frames(70)
	assert_eq(attack.number(Attack.SWEEP, player.activation_modifiers()), 360.0, "once it has ended")
	player.wear_off(3.0)
	assert_eq(attack.number(Attack.SWEEP, player.activation_modifiers()), 120.0, "gone after 3 s")
