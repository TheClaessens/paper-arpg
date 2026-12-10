extends GutTest
## War cry: gives its Character a Timed Modifier for 6 s, Melee Skills with 50% reduced Cooldown
## and 30% more Damage, and lands no Hit. A held Attack then swings every 0.2 s, not every 0.4 s.
## Crying again while it lasts starts its time over: held once, never stacked. Its ring stays under
## the Character while the cry lasts. Swing all round makes the Attack swing all round for 6 s;
## Restless gives every Movement Skill 75% less Cooldown for 6 s: less, not reduced, so on Leap, also
## Melee, it multiplies with the cry's 50% reduced (0.625 s) instead of adding up past the shortest.

const PlayerScene := preload("res://characters/player/player.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")
## The Movement Skills Restless must speed up.
const MOVEMENT_SKILLS: Array[String] = ["Teleport", "Leap"]

var player: Player
var war_cry: WarCry


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on
	war_cry = player.get_node("Skills/WarCry")


func after_each() -> void:
	for shown: Node in find_children("*", "TeleportAnimation", false, false):
		shown.free() # it lives beside its Character, not under it


func _skill(title: String) -> Skill:
	for skill in player.skills:
		if skill.title == title:
			return skill
	return null


func _cry() -> void:
	assert_true(war_cry.try_activate(Vector3.FORWARD, player.activation_modifiers()))


## Opens War cry's Fork with a point granted for it and chooses its Branch `index`.
func _choose(index: int) -> void:
	player.build.points += 1
	assert_eq(player.build.raise_skill_level(war_cry).refusal, "")
	player.build.choose_branch(war_cry, 0, war_cry.forks[0].branches[index])


## How many times the Attack, held in the main slot, swings in one second.
func _swings_in_a_second() -> int:
	var swings := [0]
	player.skill_activated.connect(func(slot: int) -> void: swings[0] += int(slot == 0))
	player.skill_bar.set_held(0, true, Vector3.RIGHT)
	await wait_physics_frames(Engine.physics_ticks_per_second)
	player.skill_bar.set_held(0, false)
	return swings[0]


func test_the_cry_lands_no_hit_and_gives_its_character_the_timed_modifier() -> void:
	var zombie := _zombie_beside()
	_cry()
	assert_true(war_cry.gives in player.timed)
	assert_eq(player.timed[war_cry.gives], 6.0, "held for 6 s")
	await wait_physics_frames(2)
	assert_eq(zombie.health.current, zombie.health.max_health, "no Hit")
	var attack := _skill("Attack").snapshot(player.activation_modifiers())
	assert_almost_eq(attack.number(Skill.COOLDOWN), 0.2, 0.001, "50% reduced from 0.4")
	assert_almost_eq(attack.number(Skill.DAMAGE), _skill("Attack").damage * 1.3, 0.001, "30% more")
	assert_almost_eq(_skill("Fireball").snapshot(player.activation_modifiers()).number(Skill.COOLDOWN),
			_skill("Fireball").cooldown, 0.001, "not Melee: unchanged")


func test_the_player_cries_from_a_skill_slot() -> void:
	player.skill_bar.set_skill(1, war_cry)
	player.skill_bar.press(1) # aimed by the player: along Facing, as an Around Skill is
	await wait_physics_frames(2)
	assert_true(war_cry.gives in player.timed)


func _zombie_beside() -> Enemy:
	var zombie: Enemy = ZombieScene.instantiate()
	add_child_autofree(zombie)
	zombie.global_position = Vector3(0.8, 0.0, 0.0)
	return zombie


func test_a_held_attack_swings_twice_as_often_while_the_cry_lasts() -> void:
	var before: int = await _swings_in_a_second()
	assert_eq(before, 3, "every 0.4 s: at 0, 0.4 and 0.8")
	await wait_physics_frames(Engine.physics_ticks_per_second) # its Cooldown runs out
	_cry()
	var during: int = await _swings_in_a_second()
	assert_eq(during, 5, "every 0.2 s")


func test_crying_again_while_it_lasts_starts_its_time_over_and_does_not_stack() -> void:
	_cry()
	player.wear_off(4.0)
	war_cry.cooldown_left = 0.0
	_cry()
	assert_eq(player.timed.size(), 1, "held once")
	assert_eq(player.timed[war_cry.gives], 6.0, "its time started over")
	assert_almost_eq(_skill("Attack").snapshot(player.activation_modifiers()).number(Skill.COOLDOWN), 0.2, 0.001,
			"still 50% reduced, not 75%")
	assert_eq(find_children("*", "CryRing", true, false).size(), 1, "one ring under the Character")


func test_its_ring_stays_while_the_cry_lasts_and_goes_with_it() -> void:
	_cry()
	await wait_process_frames(2)
	var rings := find_children("*", "CryRing", true, false)
	assert_eq(rings.size(), 1)
	player.wear_off(5.9)
	await wait_process_frames(2)
	assert_true(is_instance_valid(rings[0]), "still there with 0.1 s left")
	player.wear_off(0.2)
	await wait_process_frames(2)
	assert_false(is_instance_valid(rings[0]), "gone once the cry is")


func test_its_ring_goes_when_its_character_dies() -> void:
	_cry()
	var rings := find_children("*", "CryRing", true, false)
	player.health.damage(player.health.max_health) # death ends the cry, and stops the player's Skills
	await wait_process_frames(2)
	assert_false(is_instance_valid(rings[0]), "gone with the cry, not frozen under the sinking Character")


func test_its_ring_stays_through_a_level_change() -> void:
	_cry()
	for child in get_children(): # as Game.change_level() frees all of World but the player's Character
		if child is Node3D and child != player: # not GUT's own nodes, which a wait needs
			remove_child(child)
			child.queue_free()
	player.global_position = Vector3(5.0, 0.0, -3.0) # on the new Level's Entrance
	await wait_process_frames(2)
	assert_gt(player.time_left(war_cry.gives), 0.0, "the cry still holds")
	var rings := find_children("*", "CryRing", true, false)
	assert_eq(rings.size(), 1, "and so does its ring")
	assert_almost_eq((rings[0] as Node3D).global_position, Vector3(5.0, 0.04, -3.0), Vector3.ONE * 0.001, "under its feet")


func test_swing_all_round_makes_the_attack_swing_all_round_for_six_seconds() -> void:
	_choose(0)
	_cry()
	var sweep := _skill("Attack").snapshot(player.activation_modifiers()).number(Attack.SWEEP)
	assert_gte(sweep, 360.0, "all round")
	player.wear_off(6.1)
	assert_lt(_skill("Attack").snapshot(player.activation_modifiers()).number(Attack.SWEEP), 360.0, "over after 6 s")


func test_restless_cuts_every_movement_skills_cooldown_to_a_quarter_for_six_seconds() -> void:
	_choose(1)
	_cry()
	for title: String in MOVEMENT_SKILLS: # Leap is Melee too: the cry's own 50% reduced applies first
		var skill := _skill(title)
		var with_the_cry := skill.snapshot([war_cry.gives]).number(Skill.COOLDOWN)
		assert_almost_eq(skill.snapshot(player.activation_modifiers()).number(Skill.COOLDOWN), with_the_cry / 4.0, 0.001,
				"%s: 75%% less" % title)
	assert_almost_eq(_skill("Attack").snapshot(player.activation_modifiers()).number(Skill.COOLDOWN), 0.2, 0.001,
			"the cry's own Modifier still applies")
	player.wear_off(6.1)
	for title: String in MOVEMENT_SKILLS:
		var skill := _skill(title)
		assert_almost_eq(skill.snapshot(player.activation_modifiers()).number(Skill.COOLDOWN), skill.cooldown, 0.001,
				"%s: over after 6 s" % title)


func test_restless_opens_a_run_of_teleports() -> void:
	_choose(1)
	_cry()
	var hops := 0
	for frame: int in Engine.physics_ticks_per_second: # one second
		if _skill("Teleport").try_activate(Vector3.RIGHT if frame % 2 == 0 else Vector3.LEFT, player.activation_modifiers()):
			hops += 1
		await wait_physics_frames(1)
	assert_gte(hops, 7, "one every 0.125 s, not every 0.5 s")
