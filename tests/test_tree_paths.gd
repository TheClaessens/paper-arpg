extends GutTest
## The trees of War cry, Nova, Leap and Raise (.scratch/skill-trees/spec.md): every path through
## each, its Branches chosen, does what its Branches' lines say, and the three together leave the
## Skill's numbers sound (no Cooldown at its floor, no Burst radius near 0).

const PlayerScene := preload("res://characters/player/player.tscn")
const CRY := preload("res://skills/war_cry/cry.tres")

var player: Player


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against


## Raises `skill` to its highest Skill level and chooses, in each Fork `path` names, the Branch it
## names: {fork index: branch index}. Lets go of any path chosen before.
func _walk(skill: Skill, path: Dictionary[int, int]) -> void:
	player.build.points += skill.highest_skill_level() - skill.skill_level
	while skill.skill_level < skill.highest_skill_level():
		assert_eq(player.build.raise_skill_level(skill).refusal, "")
	player.build.choose_branch(skill, 0, null)
	for fork: int in path:
		player.build.choose_branch(skill, fork, skill.forks[fork].branches[path[fork]])
		assert_eq(skill.chosen[fork], skill.forks[fork].branches[path[fork]], "%s Fork %d" % [skill.title, fork + 1])


func _skill(node_name: String) -> Skill:
	return player.get_node("Skills/" + node_name)


## `skill`'s number as an activation now would see it, with the player's Modifiers.
func _number(skill: Skill, number: StringName) -> float:
	return skill.snapshot(player.activation_modifiers()).number(number)


## Whether `skill`, activated now, has a Trigger at `when` that bursts.
func _bursts(skill: Skill, when: Trigger.When) -> bool:
	return skill.snapshot(player.activation_modifiers()).triggers(when).any(func(t: Trigger) -> bool: return t.burst)


## Activates `skill` with the player's Modifiers, its Timed Modifiers cleared first.
func _activate(skill: Skill) -> void:
	player.timed.clear()
	skill.cooldown_left = 0.0
	assert_true(skill.try_activate(Vector3.RIGHT, player.activation_modifiers()), skill.title)


func test_war_cry_each_path_gives_what_its_branches_say() -> void:
	var war_cry := _skill("WarCry")
	var attack := _skill("Attack")
	var teleport := _skill("Teleport")
	var fireball := _skill("Fireball")
	var attack_range := attack.range
	for first: int in 2:
		for second: int in 2:
			for last: int in 2:
				_walk(war_cry, {0: first, 1 + first: second, 3: last})
				_activate(war_cry)
				var path := "War cry path %d-%d-%d" % [first, second, last]
				assert_gt(player.time_left(CRY), 0.0, path + ": the cry")
				if first == 0:
					assert_eq(_number(attack, &"Sweep"), 360.0, path + ": swing all round")
					assert_eq(_bursts(attack, Trigger.When.KILL), second == 0, path + ": Bloodbath, a Melee kill bursts")
					assert_eq(_number(attack, Skill.RANGE), attack_range * (1.5 if second == 1 else 1.0), path + ": Wide circle")
				else:
					assert_almost_eq(_number(teleport, Skill.COOLDOWN), teleport.cooldown * 0.25, 0.001, path + ": restless")
					assert_eq(_bursts(teleport, Trigger.When.LANDING), second == 0, path + ": Hit and run")
					assert_eq(_bursts(teleport, Trigger.When.DEPARTURE), second == 1, path + ": Slipstream")
				assert_eq(_bursts(fireball, Trigger.When.KILL), last == 0, path + ": Spell cry, a Spell kill bursts")
				var gives_cry := attack.snapshot(player.activation_modifiers()).triggers(Trigger.When.KILL).any(
						func(t: Trigger) -> bool: return t.give == CRY)
				assert_eq(gives_cry, last == 1, path + ": Rallying cry, a kill gives the cry anew")


func test_rallying_cry_a_kill_gives_the_cry_anew() -> void:
	var war_cry := _skill("WarCry")
	_walk(war_cry, {0: 0, 1: 0, 3: 1})
	_activate(war_cry)
	player.wear_off(5.0)
	var zombie: Enemy = add_child_autofree(preload("res://characters/enemy/zombie.tscn").instantiate())
	zombie.global_position = player.global_position + Vector3(1.0, 0.0, 0.0)
	zombie.health.damage(zombie.health.max_health - 1.0)
	await wait_physics_frames(2) # its Hurtbox is in the physics space
	var attack := _skill("Attack")
	assert_true(attack.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	assert_true(zombie.health.is_dead())
	assert_eq(player.time_left(CRY), CRY.lasts, "the cry starts over")


func test_nova_each_path_has_the_numbers_its_branches_say() -> void:
	var nova := _skill("Nova")
	# Branches by index: Fork 1's, its follow-up's, then Quick pulse (0) or Aftershock (1).
	# Numbers: Burst radius, Damage, Knockback, Stagger, Cooldown.
	var expected := {
		[0, 0, 0]: [3.5 * 2.0 * 0.7, 0.0, 2.0 * 2.5, 0.5, 2.5],
		[0, 0, 1]: [3.5 * 2.0, 0.0, 2.0 * 2.5, 0.5, 5.0],
		[0, 1, 0]: [3.5 * 0.7, 0.0, 0.0, 1.5, 2.5],
		[0, 1, 1]: [3.5, 0.0, 0.0, 1.5, 5.0],
		[1, 0, 0]: [3.5 * 0.5 * 0.7, 24.0, 2.0, 0.5, 2.5],
		[1, 0, 1]: [3.5 * 0.5, 24.0, 2.0, 0.5, 5.0],
		[1, 1, 0]: [3.5 * 0.7, 12.0, 2.0, 0.5, 2.5],
		[1, 1, 1]: [3.5, 12.0, 2.0, 0.5, 5.0],
	}
	var numbers: Array[StringName] = [Skill.BURST_RADIUS, Skill.DAMAGE, Skill.KNOCKBACK, Skill.STAGGER, Skill.COOLDOWN]
	for path: Array in expected:
		var first: int = path[0]
		var second: int = path[1]
		var last: int = path[2]
		_walk(nova, {0: first, 1 + first: second, 3: last})
		for index in numbers.size():
			assert_almost_eq(_number(nova, numbers[index]), expected[path][index] as float, 0.001, "Nova %s %s" % [path, numbers[index]])
		player.timed.clear()
		var gives := nova.snapshot([]).triggers(Trigger.When.KILL).map(func(t: Trigger) -> Modifier: return t.give)
		var rolls := gives.any(func(m: Modifier) -> bool: return m and _number_with(nova, m, Skill.BURST_RADIUS) > nova.burst_radius)
		assert_eq(rolls, first == 1 and second == 1, "Nova %s: Rolling thunder" % [path])
		_activate(nova)
		assert_eq(_bursts(_skill("Fireball"), Trigger.When.END), last == 1, "Nova %s: Aftershock, a ball bursts where it ends" % [path])


func test_leap_each_path_has_the_numbers_its_branches_say() -> void:
	var leap := _skill("Leap")
	# fork 0 Branch, level 3 Branch, level 4 Branch: Burst radius, Damage, Cooldown, Range, Stagger
	var expected := {
		[0, 0, 0]: [2.0 * 1.5, 25.0, 5.0, 6.0, 1.0],
		[0, 0, 1]: [2.0 * 1.5, 25.0, 5.0, 6.0, 0.3],
		[0, 1, 0]: [2.0, 25.0, 2.5, 3.0, 1.0],
		[0, 1, 1]: [2.0, 25.0, 2.5, 3.0, 0.3],
		[1, 0, 0]: [2.0 * 0.5 * 3.0, 50.0, 15.0, 12.0, 0.3],
		[1, 0, 1]: [2.0 * 0.5 * 3.0, 25.0, 10.0, 12.0, 0.3],
		[1, 1, 0]: [2.0 * 0.5, 25.0, 3.75, 12.0, 0.3],
		[1, 1, 1]: [2.0 * 0.5, 12.5, 2.5, 12.0, 0.3],
	}
	var numbers: Array[StringName] = [Skill.BURST_RADIUS, Skill.DAMAGE, Skill.COOLDOWN, Skill.RANGE, Skill.STAGGER]
	for path: Array in expected:
		var first: int = path[0]
		var second: int = path[1]
		var last: int = path[2]
		var level_3 := 1 if first == 0 else 2
		var level_4 := 3 if first == 0 else 4
		_walk(leap, {0: first, level_3: second, level_4: last})
		for index in numbers.size():
			assert_almost_eq(_number(leap, numbers[index]), expected[path][index] as float, 0.001, "Leap %s %s" % [path, numbers[index]])
		assert_eq(_bursts(leap, Trigger.When.DEPARTURE), first == 0, "Leap %s: kick off" % [path])
		var gift: Modifier = null
		for trigger in leap.snapshot([]).triggers(Trigger.When.LANDING):
			gift = trigger.give
		if path == [0, 0, 1] or path == [0, 1, 1]:
			assert_eq(_number_with(_skill("Attack"), gift, &"Sweep"), 360.0, "Leap %s: Leap and cleave" % [path])
		elif path == [1, 0, 1] or path == [1, 1, 1]:
			var attack := _skill("Attack")
			assert_almost_eq(_number_with(attack, gift, Skill.COOLDOWN), attack.cooldown * 0.5, 0.001, "Leap %s: Light feet" % [path])
			assert_almost_eq(_number_with(leap, gift, Skill.COOLDOWN), _number_with(leap, null, Skill.COOLDOWN), 0.001, "Leap %s: Light feet doesn't quicken Leap" % [path])
			assert_almost_eq(_number_with(attack, gift, Skill.DAMAGE), attack.damage * 0.5, 0.001, "Leap %s: Light feet" % [path])
		else:
			assert_null(gift, "Leap %s gives nothing on landing" % [path])


func test_raise_each_path_has_the_numbers_its_branches_say() -> void:
	var raise := _skill("Raise")
	# Branches by index: Fork 1's, level 3's, level 4's.
	# Numbers: Burst radius, Damage, Cooldown, Ally cooldown, Knockback, Stagger.
	var expected := {
		[0, 0, 0]: [4.0, 12.0, 4.0, 0.8, 0.2, 0.85],
		[0, 0, 1]: [4.0, 12.0, 4.0, 0.8, 0.2, 0.05],
		[0, 1, 0]: [2.0, 8.4, 2.0, 0.8, 0.2, 0.85],
		[0, 1, 1]: [2.0, 8.4, 2.0, 0.8, 0.2, 0.05],
		[1, 0, 0]: [4.0, 12.0, 8.0, 0.8, 0.2, 0.05],
		[1, 0, 1]: [4.0, 12.0, 8.0, 0.8, 0.7, 0.45],
		[1, 1, 0]: [2.0, 8.4, 8.0, 0.48, 0.2, 0.05],
		[1, 1, 1]: [2.0, 8.4, 8.0, 0.48, 0.7, 0.45],
	}
	var numbers: Array[StringName] = [Skill.BURST_RADIUS, Skill.DAMAGE, Skill.COOLDOWN, Raise.ALLY_COOLDOWN, Skill.KNOCKBACK, Skill.STAGGER]
	for path: Array in expected:
		var first: int = path[0]
		var second: int = path[1]
		var last: int = path[2]
		var level_3 := 1 if first == 0 else 2
		var level_4 := 3 if first == 0 else 4
		_walk(raise, {0: first, level_3: second, level_4: last})
		for index in numbers.size():
			assert_almost_eq(_number(raise, numbers[index]), expected[path][index] as float, 0.001, "Raise %s %s" % [path, numbers[index]])
		var at_landing := raise.snapshot([]).triggers(Trigger.When.LANDING)
		assert_eq(at_landing.any(func(t: Trigger) -> bool: return t.burst), first == 0, "Raise %s: Slam down" % [path])
		var landing_gift: Modifier = null
		for trigger in at_landing:
			landing_gift = trigger.give if trigger.give else landing_gift
		var killing_ground := landing_gift != null and landing_gift.filter == [&"Spell"] and landing_gift.triggers.any(
				func(t: Trigger) -> bool: return t.when == Trigger.When.KILL and t.burst)
		assert_eq(killing_ground, path == [0, 1, 1] or path == [0, 0, 1], "Raise %s: Killing ground" % [path])
		var kill_gift: Modifier = null
		for trigger in raise.snapshot([]).triggers(Trigger.When.KILL):
			kill_gift = trigger.give if trigger.give else kill_gift
		var soul_link := kill_gift != null and _skill("Fireball").snapshot([kill_gift]).triggers(Trigger.When.END).any(
				func(t: Trigger) -> bool: return t.burst)
		assert_eq(soul_link, path == [1, 0, 0] or path == [1, 1, 0], "Raise %s: Soul link" % [path])


## `skill`'s number with `modifier` alone applied, as a Timed Modifier would be.
func _number_with(skill: Skill, modifier: Modifier, number: StringName) -> float:
	if modifier == null:
		return skill.number(number, [])
	return skill.number(number, [modifier])
