extends GutTest
## Timed Modifiers (see GLOSSARY.md): a Modifier a Character is given for a while. Every
## activation made meanwhile is made with it; given again its time starts over; its time stops with
## the game; death ends it. A Modifier's Trigger gives one after an activation (ACTIVATION) or after
## a kill (KILL), read from the activation's Snapshot.
@warning_ignore_start("unsafe_call_argument")

const PlayerScene := preload("res://characters/player/player.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")
const Floor := preload("res://tests/floor.gd")
const AFTER_KILL := preload("res://skills/modifiers/placeholder_after_kill.tres")


## A Skill that only records the Snapshot of each activation.
class RecordingSkill extends Skill:
	var snapshots: Array[Snapshot] = []

	func _activate(snapshot: Snapshot, _aim: Vector3) -> void:
		snapshots.append(snapshot)


## Teleport's animation lives beside the player, not under it: free it, or it goes on into the next test.
func after_each() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0 # in case a test failed while frozen
	for animation in find_children("*", "TeleportAnimation", false, false):
		animation.free()


## A Modifier with no filter, Range +1, that lasts `seconds` when given.
func _timed(seconds: float) -> Modifier:
	var modifier := Modifier.new()
	modifier.title = "Placeholder: +1 Range"
	var change := NumberChange.new()
	change.number = Skill.RANGE
	change.amount = 1.0
	modifier.number_changes = [change]
	modifier.lasts = seconds
	return modifier


## A Modifier whose one Trigger gives `timed` at `when`.
func _giver(when: Trigger.When, timed: Modifier) -> Modifier:
	var trigger := Trigger.new()
	trigger.when = when
	trigger.give = timed
	var giver := Modifier.new()
	giver.triggers = [trigger]
	return giver


## A stand-in Character, kept out of the tree: it has no Health and doesn't tick.
func _stand_in() -> Character:
	return autofree(Character.new())


func _player() -> Player:
	var player: Player = add_child_autofree(PlayerScene.instantiate())
	player.set_physics_process(false) # no camera here to read input against
	return player


# Giving and wearing off.

func test_giving_holds_it_for_its_time_and_it_wears_off() -> void:
	var character := _stand_in()
	var timed := _timed(2.0)
	character.give(timed)
	assert_eq(character.timed, {timed: 2.0} as Dictionary[Modifier, float])
	character.wear_off(1.5)
	assert_almost_eq(character.timed[timed], 0.5, 0.0001)
	character.wear_off(0.5)
	assert_false(character.timed.has(timed), "gone once its time is up")


func test_given_again_its_time_starts_over() -> void:
	var character := _stand_in()
	var timed := _timed(2.0)
	character.give(timed)
	character.wear_off(1.5)
	character.give(timed)
	assert_eq(character.timed, {timed: 2.0} as Dictionary[Modifier, float], "held once, its time full again")


func test_a_frozen_frame_wears_nothing_off() -> void:
	var character := _stand_in()
	var timed := _timed(2.0)
	character.give(timed)
	character.wear_off(0.0) # a hitstop: every delta is 0
	assert_eq(character.timed[timed], 2.0)


func test_it_wears_off_by_itself_but_not_while_the_game_is_paused() -> void:
	var player := _player()
	var timed := _timed(0.05)
	player.give(timed)
	get_tree().paused = true
	await wait_physics_frames(6) # counts the tree's frames, paused or not
	assert_eq(player.timed.get(timed), 0.05, "paused: no time passed")
	get_tree().paused = false
	await wait_physics_frames(6)
	assert_false(player.timed.has(timed), "gone after its 0.05 s")


func test_it_doesnt_wear_off_during_a_hitstop() -> void:
	var player := _player()
	var timed := _timed(0.05)
	player.give(timed)
	Engine.time_scale = 0.0 # as a hitstop sets it
	await wait_physics_frames(6)
	Engine.time_scale = 1.0
	assert_eq(player.timed.get(timed), 0.05, "a frozen frame passes no time")


func test_death_ends_it_and_the_dead_are_given_none() -> void:
	var player := _player()
	player.give(_timed(5.0))
	player.health.damage(player.health.max_health)
	assert_true(player.timed.is_empty(), "death ended it")
	player.give(_timed(5.0))
	assert_true(player.timed.is_empty(), "a dead Character is given none")


func test_the_players_activations_are_made_with_it_until_it_wears_off() -> void:
	var player := _player()
	var timed := _timed(1.0)
	player.give(timed)
	assert_has(player.activation_modifiers(), timed)
	player.wear_off(1.0)
	assert_does_not_have(player.activation_modifiers(), timed)


# After an activation.

func _recording(skill_tags: Array[StringName]) -> RecordingSkill:
	var recording := RecordingSkill.new()
	recording.cooldown = 0.1
	recording.tags = skill_tags
	recording.character = _stand_in()
	add_child_autofree(recording)
	return recording


func test_an_activation_gives_its_timed_modifier_and_only_the_next_is_made_with_it() -> void:
	var recording := _recording([SkillTag.SPELL])
	var timed := _timed(3.0)
	var giver := _giver(Trigger.When.ACTIVATION, timed)
	var made_with: Array[Modifier] = [giver]
	recording.try_activate(Vector3.RIGHT, made_with)
	assert_eq(recording.character.timed, {timed: 3.0} as Dictionary[Modifier, float])
	assert_eq(recording.snapshots[0].number(Skill.RANGE), 1.0, "its own Snapshot is already made")
	recording.cool_down(1.0)
	made_with.append(timed) # as the player's activation list holds it
	recording.try_activate(Vector3.RIGHT, made_with)
	assert_eq(recording.snapshots[1].number(Skill.RANGE), 2.0, "the next one is made with it")


func test_a_modifier_that_doesnt_apply_gives_nothing() -> void:
	var recording := _recording([SkillTag.ATTACK])
	var giver := _giver(Trigger.When.ACTIVATION, _timed(3.0))
	giver.filter = [SkillTag.SPELL]
	recording.try_activate(Vector3.RIGHT, [giver])
	assert_true(recording.character.timed.is_empty())


func test_a_refused_activation_gives_nothing() -> void:
	var recording := _recording([])
	var giver := _giver(Trigger.When.ACTIVATION, _timed(3.0))
	recording.start_cooldown(1.0)
	assert_false(recording.try_activate(Vector3.RIGHT, [giver]))
	assert_true(recording.character.timed.is_empty())


# After a kill.

## A zombie at `x` on the ground with `left` Health left, its Hurtbox ready to be hit.
func _zombie_at(x: float, left: float) -> Enemy:
	var zombie: Enemy = add_child_autofree(ZombieScene.instantiate())
	zombie.set_physics_process(false)
	zombie.global_position = Vector3(x, 0.0, 0.0)
	zombie.health.damage(zombie.health.max_health - left)
	return zombie


## A Hit dealing `damage` by `dealer`, made with `giver` applied.
func _hit_by(dealer: Character, damage: float, giver: Modifier) -> Hit:
	var snapshot := Snapshot.new([], {Skill.DAMAGE: damage, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0}, [], [giver])
	return Hit.new(snapshot, dealer, false)


func test_a_kill_gives_the_dealer_its_timed_modifier() -> void:
	var dealer := _stand_in()
	var timed := _timed(4.0)
	var giver := _giver(Trigger.When.KILL, timed)
	var zombie := _zombie_at(0.0, 10.0)
	_hit_by(dealer, 5.0, giver).land({zombie.hurtbox: Vector3.RIGHT})
	assert_true(dealer.timed.is_empty(), "no kill, nothing given")
	_hit_by(dealer, 5.0, giver).land({zombie.hurtbox: Vector3.RIGHT})
	assert_eq(dealer.timed, {timed: 4.0} as Dictionary[Modifier, float], "the killing Hit gives it")


func test_a_kill_whose_dealer_was_freed_still_kills() -> void:
	var giver := _giver(Trigger.When.KILL, _timed(4.0))
	var dealer := Character.new()
	var hit := _hit_by(dealer, 5.0, giver)
	dealer.free() # an Enemy freed once it has sunk, its ball still in flight
	var zombie := _zombie_at(0.0, 5.0)
	hit.land({zombie.hurtbox: Vector3.RIGHT})
	assert_true(zombie.health.is_dead(), "it killed, with no dealer to give to")


# The placeholders.

func test_after_teleport_the_attack_swings_all_round() -> void:
	await Floor.add(self, [Rect2(-20, -20, 40, 40)]) # a Landing spot is always on floor
	var player := _player()
	var teleport: Teleport = player.get_node("Skills/Teleport")
	var attack: Attack = player.get_node("Skills/Attack")
	teleport.choose(0, teleport.forks[0].branches[2])
	assert_eq(attack.number(Attack.SWEEP, player.activation_modifiers()), 120.0)
	assert_true(teleport.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	assert_eq(attack.number(Attack.SWEEP, player.activation_modifiers()), 360.0)
	player.wear_off(3.0)
	assert_eq(attack.number(Attack.SWEEP, player.activation_modifiers()), 120.0, "gone after 3 s")


func test_after_a_kill_the_fireball_fans_out() -> void:
	var player := _player()
	var attack: Attack = player.get_node("Skills/Attack")
	var fireball: Throw = player.get_node("Skills/Fireball")
	player.build.collection.append(AFTER_KILL)
	assert_eq(player.build.socket_support(attack, 0, AFTER_KILL).refusal, "")
	var zombie := _zombie_at(0.8, 1.0)
	await wait_physics_frames(2) # the zombie's Hurtbox takes its place
	assert_true(attack.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	assert_true(zombie.health.is_dead())
	assert_eq(fireball.snapshot(player.activation_modifiers()).count(Projectile.PROJECTILE_COUNT, 1), 3)


func test_the_modifier_listing_shows_it_and_its_time_left() -> void:
	var player := _player()
	player.give(_timed(2.5))
	assert_string_contains(Console.execute("modifier"), "Timed: Placeholder: +1 Range, 2.5 s left")
