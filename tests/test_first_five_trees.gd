extends GutTest
## The trees of Fireball, the Attack, Teleport, Spark and Shards (.scratch/skill-trees/spec.md): every path
## through each can be chosen to its end, and along it each Branch does what its title says. A
## Branch is checked against the same path without it, so what the other Branches on the path do
## doesn't matter; a Synergy is checked on the Skill it reaches.

const PlayerScene := preload("res://characters/player/player.tscn")
const When := Trigger.When

var player: Player


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against


func _skill(title: String) -> Skill:
	for skill in player.skills:
		if skill.title == title:
			return skill
	return null


## Every path through `skill`'s tree: one Branch for each Fork it offers, as [fork, Branch] pairs in
## Fork order.
func _paths(skill: Skill, chosen: Array = []) -> Array[Array]:
	var picked: Array[Branch] = []
	var decided: Array[int] = []
	for pair: Array in chosen:
		decided.append(pair[0])
		picked.append(pair[1])
	for fork in skill.forks.size():
		var after := skill.forks[fork].after
		if fork in decided or (after != null and after not in picked):
			continue
		var all: Array[Array] = []
		for branch in skill.forks[fork].branches:
			all.append_array(_paths(skill, chosen + [[fork, branch]]))
		return all
	return [chosen] as Array[Array]


## Raises `skill` to its highest Skill level, then chooses every pair of `path` in order.
func _walk(skill: Skill, path: Array) -> void:
	player.build.points += skill.highest_skill_level() - skill.skill_level
	while skill.skill_level < skill.highest_skill_level():
		assert_eq(player.build.raise_skill_level(skill).refusal, "")
	player.build.choose_branch(skill, 0, null) # lets go of the last path, all the way down
	for pair: Array in path:
		var fork: int = pair[0]
		var branch: Branch = pair[1]
		player.build.choose_branch(skill, fork, branch)
		assert_eq(skill.chosen[fork], branch, "%s: %s" % [skill.title, branch.title])


## `skill` as an activation would see it now, and without `branch`'s Modifiers.
func _with_and_without(skill: Skill, branch: Branch) -> Array[Snapshot]:
	var with := skill.snapshot(player.activation_modifiers())
	var others: Array[Modifier] = with.applied.filter(
			func(modifier: Modifier) -> bool: return modifier != branch.modifier and modifier != branch.synergy)
	return [with, Snapshot.of(skill.tags, skill.numbers(), others)] as Array[Snapshot]


func _bursts(snapshot: Snapshot, when: Trigger.When) -> bool:
	return snapshot.triggers(when).any(func(trigger: Trigger) -> bool: return trigger.burst)


## What the Triggers of `snapshot` at `when` give.
func _timed_given(snapshot: Snapshot, when: Trigger.When) -> Array[Modifier]:
	var timed: Array[Modifier] = []
	for trigger in snapshot.triggers(when):
		if trigger.give:
			timed.append(trigger.give)
	return timed


## Whether one of `timed` changes `number` for Skills with `filter`.
func _changes(timed: Array[Modifier], filter: Array[StringName], number: StringName) -> bool:
	return timed.any(func(timed: Modifier) -> bool:
		return timed.filter == filter and timed.number_changes.any(
				func(change: NumberChange) -> bool: return change.number == number))


## Walks every path of `skill` and runs each chosen Branch's check, found in `checks` by the
## Branch's title without "Placeholder: ". A check gets the Skill with the Branch and without it.
func _check_tree(title: String, checks: Dictionary[String, Callable], paths_expected: int) -> void:
	var skill := _skill(title)
	var paths := _paths(skill)
	assert_eq(paths.size(), paths_expected, "%s's paths" % title)
	var checked: Dictionary[String, bool] = {}
	for path in paths:
		_walk(skill, path)
		for pair: Array in path:
			var branch: Branch = pair[1]
			var name := branch.title.trim_prefix("Placeholder: ")
			assert_true(checks.has(name), "%s: a check for %s" % [title, name])
			if checks.has(name):
				var both := _with_and_without(skill, branch)
				checks[name].call(both[0], both[1], "%s, %s" % [title, name])
				checked[name] = true
	assert_eq(checked.size(), checks.size(), "%s: every check ran" % title)


func _ratio(with: Snapshot, without: Snapshot, number: StringName, ratio: float, what: String) -> void:
	assert_almost_eq(with.number(number), without.number(number) * ratio, 0.001, "%s: %s" % [what, number])


func _more(with: Snapshot, without: Snapshot, number: StringName, amount: float, what: String) -> void:
	assert_almost_eq(with.number(number) - without.number(number), amount, 0.001, "%s: %s" % [what, number])


func test_the_attacks_paths() -> void:
	_check_tree("Attack", {
		"lance": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.RANGE, 2.5, what)
			_ratio(s, w, Attack.SWEEP, 0.25, what),
		"counts as a Spell": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(&"Spell" in s.tags and &"Spell" not in w.tags, what),
		"spell blade": func(s: Snapshot, _w: Snapshot, what: String) -> void:
			var gifts := _timed_given(s, When.KILL).filter(func(timed: Modifier) -> bool: return timed.filter == [&"Spell"])
			assert_eq(gifts.size(), 1, what)
			var gift: Modifier = gifts[0]
			var attack := _skill("Attack") # a Spell on this path, so its own gift reaches it
			assert_almost_eq(attack.number(Skill.RANGE, [gift]), attack.number(Skill.RANGE, []) * 2.0, 0.001, what)
			assert_almost_eq(attack.number(Skill.COOLDOWN, [gift]), attack.number(Skill.COOLDOWN, []), 0.001,
					"%s: no Cooldown cut, so it can't add up with Blood rush" % what),
		"bursting blade": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(_bursts(s, When.KILL) and not _bursts(w, When.KILL), what),
		"pin": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.KNOCKBACK, 3.0, what)
			_more(s, w, Skill.STAGGER, 0.3, what),
		"scythe": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_gte(s.number(Attack.SWEEP), 360.0, what)
			_ratio(s, w, Skill.COOLDOWN, 2.0, what),
		"blood rush": func(s: Snapshot, _w: Snapshot, what: String) -> void:
			assert_true(_changes(_timed_given(s, When.KILL), [&"Melee"], Skill.COOLDOWN), what),
		"hop and strike": func(_s: Snapshot, _w: Snapshot, what: String) -> void:
			for movement: String in ["Teleport", "Leap"]: # its Synergy reaches the Movement Skills
				var landing := _timed_given(_skill(movement).snapshot(player.activation_modifiers()), When.LANDING)
				assert_true(_changes(landing, [&"Melee"], Attack.SWEEP), "%s: %s" % [what, movement]),
	}, 8)


func test_fireballs_paths() -> void:
	var attack := _skill("Attack")
	player.skill_bar.set_skill(1, _skill("Fireball")) # its Synergies reach other Skills only while it is slotted
	_check_tree("Fireball", {
		"wide swings": func(_s: Snapshot, _w: Snapshot, what: String) -> void: # a Synergy: on the Attack
			assert_eq(attack.snapshot(player.activation_modifiers()).number(Attack.SWEEP), 240.0, what),
		"the ball pierces": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(&"Pierce" in s.tags and &"Pierce" not in w.tags, what),
		"where a ball ends, Melee Skills swing all round for 3 s": func(s: Snapshot, _w: Snapshot, what: String) -> void:
			assert_true(_changes(_timed_given(s, When.END), [&"Melee"], Attack.SWEEP), what),
		"scorching swings": func(_s: Snapshot, _w: Snapshot, what: String) -> void: # a Synergy: on the Attack
			assert_true(_bursts(attack.snapshot(player.activation_modifiers()), When.KILL), what),
		"smother": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_more(s, w, Skill.STAGGER, 1.0, what)
			_ratio(s, w, Skill.DAMAGE, 0.5, what),
		"lance of fire": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.RANGE, 2.0, what)
			_ratio(s, w, Projectile.PROJECTILE_SPEED, 2.0, what),
		"searing line": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(_bursts(s, When.KILL) and not _bursts(w, When.KILL), what),
		"fire then steel": func(s: Snapshot, _w: Snapshot, what: String) -> void:
			assert_true(_timed_given(s, When.END).any(func(timed: Modifier) -> bool:
				return timed.filter == [&"Melee"] and timed.triggers.any(
						func(trigger: Trigger) -> bool: return trigger.when == When.KILL and trigger.burst)), what),
		"close throw": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.RANGE, 0.4, what)
			_ratio(s, w, Skill.COOLDOWN, 0.5, what),
		"volley": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_more(s, w, Projectile.PROJECTILE_COUNT, 2.0, what)
			_ratio(s, w, Skill.DAMAGE, 0.75, what),
		"meteor": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.DAMAGE, 2.0, what)
			_ratio(s, w, Skill.COOLDOWN, 1.5, what)
			assert_true(_bursts(s, When.END) and not _bursts(w, When.END), "%s: the one Branch that bursts where it ends" % what),
	}, 12)


func test_teleports_paths() -> void:
	_check_tree("Teleport", {
		"arrival burst": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(_bursts(s, When.LANDING) and not _bursts(w, When.LANDING), what),
		"departure burst": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(_bursts(s, When.DEPARTURE), what)
			assert_gt(s.number(Skill.DAMAGE), w.number(Skill.DAMAGE), what),
		"after Teleport, Melee Skills swing all round for 3 s": func(s: Snapshot, _w: Snapshot, what: String) -> void:
			assert_true(_changes(_timed_given(s, When.ACTIVATION), [&"Melee"], Attack.SWEEP), what),
		"crater": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.BURST_RADIUS, 2.0, what)
			_ratio(s, w, Skill.COOLDOWN, 2.0, what),
		"stunning arrival": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_eq(s.number(Skill.KNOCKBACK), 0.0, what)
			_more(s, w, Skill.STAGGER, 0.75, what),
		"parting shot": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.KNOCKBACK, 3.0, what),
		"smoke": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_eq(s.number(Skill.KNOCKBACK), 0.0, what)
			_more(s, w, Skill.STAGGER, 1.0, what),
		"long whirl": func(s: Snapshot, w: Snapshot, what: String) -> void:
			var whirls := _timed_given(s, When.ACTIVATION).filter(func(timed: Modifier) -> bool: return timed.lasts == 6.0)
			assert_eq(whirls.size(), 1, what)
			_ratio(s, w, Skill.COOLDOWN, 2.0, what),
		"blink strike": func(s: Snapshot, _w: Snapshot, what: String) -> void:
			var bursting := _timed_given(s, When.ACTIVATION).filter(func(timed: Modifier) -> bool:
				return timed.filter == [&"Melee"] and timed.triggers.any(
						func(trigger: Trigger) -> bool: return trigger.when == When.KILL and trigger.burst))
			assert_eq(bursting.size(), 1, what),
		"double hop": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.COOLDOWN, 0.5, what)
			_ratio(s, w, Skill.RANGE, 0.7, what)
			_ratio(s, w, Skill.DAMAGE, 0.5, what),
		"trail": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_more(s, w, Skill.DAMAGE, 15.0, what)
			_ratio(s, w, Skill.COOLDOWN, 2.0, what)
			assert_true(_bursts(_skill("Leap").snapshot(player.activation_modifiers()), When.DEPARTURE), what + ": Leap"),
	}, 12)


func test_sparks_paths() -> void:
	_check_tree("Spark", {
		"three bolts": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_more(s, w, Projectile.PROJECTILE_COUNT, 2.0, what),
		"long chain": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_more(s, w, Projectile.CHAIN, 3.0, what)
			_ratio(s, w, Skill.COOLDOWN, 2.0, what),
		"piercing bolts": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(&"Pierce" in s.tags and &"Pierce" not in w.tags, what),
		"crackle": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(_bursts(s, When.END) and not _bursts(w, When.END), what)
			_ratio(s, w, Skill.BURST_RADIUS, 0.5, what),
		"chain's end": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(_bursts(s, When.END) and not _bursts(w, When.END), what),
		"overcharge": func(s: Snapshot, _w: Snapshot, what: String) -> void:
			assert_true(_changes(_timed_given(s, When.KILL), [&"Spell", &"Projectile"], Skill.COOLDOWN), what),
		"rapid": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.COOLDOWN, 0.6, what)
			_ratio(s, w, Skill.RANGE, 0.6, what),
		"fork lightning": func(s: Snapshot, _w: Snapshot, what: String) -> void:
			assert_true(_changes(_timed_given(s, When.KILL), [&"Projectile"], Projectile.PROJECTILE_COUNT), what),
	}, 8)


func test_shards_paths_never_meet() -> void:
	_check_tree("Shards", {
		"ring of shards": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_more(s, w, Projectile.PROJECTILE_COUNT, 19.0, what),
		"one spear": func(s: Snapshot, _w: Snapshot, what: String) -> void:
			assert_true(&"Pierce" in s.tags, what),
		"bone wall": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.KNOCKBACK, 5.0, what)
			_more(s, w, Skill.STAGGER, 0.3, what),
		"grinder": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.COOLDOWN, 0.5, what)
			_ratio(s, w, Skill.RANGE, 0.5, what),
		"twin spears": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_more(s, w, Projectile.PROJECTILE_COUNT, 1.0, what),
		"spear burst": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(_bursts(s, When.END) and not _bursts(w, When.END), what),
		"chaining ring": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_more(s, w, Projectile.CHAIN, 1.0, what),
		"bone burst": func(s: Snapshot, w: Snapshot, what: String) -> void:
			assert_true(_bursts(s, When.KILL) and not _bursts(w, When.KILL), what),
		"javelin": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.RANGE, 2.0, what)
			_ratio(s, w, Projectile.PROJECTILE_SPEED, 2.0, what)
			_ratio(s, w, Skill.COOLDOWN, 1.5, what),
		"impaler": func(s: Snapshot, w: Snapshot, what: String) -> void:
			_ratio(s, w, Skill.KNOCKBACK, 6.0, what)
			_more(s, w, Skill.STAGGER, 0.2, what),
	}, 8)
	var shards := _skill("Shards")
	for fork in shards.forks:
		assert_true(fork.skill_level < 3 or fork.after != null, "no Fork of Shards past the first is on the line")
