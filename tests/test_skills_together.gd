extends GutTest
## The nine Skills against each other: which Timed Modifiers shorten which Skills, that an Ally's
## kill is Raise's and not another Skill's, that nothing the player does hits the Ally, and that
## the Ally follows the player across a Teleport or a Leap.

const Floor := preload("res://tests/floor.gd")
const ZOMBIE := preload("res://characters/enemy/zombie.tscn")

var player: Player
var region: NavigationRegion3D


func before_each() -> void:
	region = await Floor.add(self, [Rect2(-14.0, -14.0, 28.0, 28.0)]) # a Landing spot is on floor
	player = add_child_autofree(preload("res://characters/player/player.tscn").instantiate())
	player.set_physics_process(false) # no camera here to read input against, as in test_player.gd


func after_each() -> void:
	Engine.time_scale = 1.0 # a Burst's impact freezes the world
	for shown: Node in get_children():
		if shown is Ally or shown is Burst or shown is LeapAnimation \
				or shown is TeleportAnimation or shown is Projectile:
			shown.free() # each lives beside its Character, outside autofree
	await Floor.remove(self, region)


func _skill(title: String) -> Skill:
	for skill in player.skills:
		if skill.title == title:
			return skill
	return null


## Each Skill's Cooldown, by title, with the player's Modifiers as they stand.
func _cooldowns() -> Dictionary[String, float]:
	var all: Dictionary[String, float] = {}
	for skill in player.skills:
		all[skill.title] = skill.snapshot(player.activation_modifiers()).number(Skill.COOLDOWN)
	return all


## The titles of the Skills whose Cooldown `after` has shorter than `before`.
func _shortened(before: Dictionary[String, float], after: Dictionary[String, float]) -> Array[String]:
	var titles: Array[String] = []
	for title: String in before:
		if after[title] < before[title] - 0.001:
			titles.append(title)
	return titles


## Opens `skill`'s Fork with a point granted for it and chooses its Branch `index`.
func _choose(skill: Skill, index: int) -> void:
	player.build.points += 1
	assert_eq(player.build.raise_skill_level(skill).refusal, "")
	player.build.choose_branch(skill, 0, skill.forks[0].branches[index])


func _activate(title: String, aim: Vector3) -> void:
	var skill := _skill(title)
	skill.cooldown_left = 0.0
	assert_true(skill.try_activate(aim, player.activation_modifiers()), title)


func _zombie(at: Vector3) -> Enemy:
	var zombie: Enemy = add_child_autofree(ZOMBIE.instantiate())
	zombie.global_position = at
	zombie.set_physics_process(false) # stands where it is put
	return zombie


func _ally() -> Ally:
	for node in get_children():
		if node is Ally:
			return node
	return null


func test_the_cry_shortens_the_melee_skills_leap_among_them_and_leaves_raise_and_its_ally_alone() -> void:
	var before := _cooldowns()
	var raise_before := (_skill("Raise") as Raise).snapshot(player.activation_modifiers())
	_activate("War cry", Vector3.FORWARD)
	assert_eq(_shortened(before, _cooldowns()), ["Attack", "Leap"] as Array[String])
	var raise_after := (_skill("Raise") as Raise).snapshot(player.activation_modifiers())
	for number: StringName in [Skill.DAMAGE, Raise.ALLY_COOLDOWN]:
		assert_eq(raise_after.number(number), raise_before.number(number), "Raise's %s" % number)


func test_finisher_shortens_every_spell_raise_spark_shards_and_teleport_among_them() -> void:
	_choose(_skill("Nova"), 1)
	var before := _cooldowns()
	var weak := _zombie(Vector3(2.0, 0.0, 0.0))
	weak.health.current = 1.0
	await wait_physics_frames(2)
	_activate("Nova", Vector3.FORWARD)
	assert_true(weak.health.is_dead())
	assert_eq(_shortened(before, _cooldowns()), ["Fireball", "Teleport", "Spark", "Shards", "Nova", "Raise"] as Array[String],
			"every Spell: Teleport is one too")


func test_restless_shortens_leap_and_teleport_and_nothing_else() -> void:
	_choose(_skill("War cry"), 1)
	_activate("War cry", Vector3.FORWARD)
	var cry_only := player.activation_modifiers().filter(
			func(modifier: Modifier) -> bool: return modifier == (_skill("War cry") as WarCry).gives)
	var with_the_cry: Dictionary[String, float] = {}
	for skill in player.skills:
		with_the_cry[skill.title] = skill.snapshot(cry_only).number(Skill.COOLDOWN)
	assert_eq(_shortened(with_the_cry, _cooldowns()), ["Teleport", "Leap"] as Array[String])


func test_an_allys_kill_is_raises_so_raises_kill_trigger_fires_and_novas_finisher_does_not() -> void:
	_choose(_skill("Nova"), 1)
	_choose(_skill("Raise"), 1) # Bursting kills: Raise's own kill Trigger
	var weak := _zombie(Vector3(2.0, 0.0, 0.0))
	weak.health.current = 1.0
	var bursts := [0]
	child_entered_tree.connect(func(node: Node) -> void: bursts[0] += int(node is Burst))
	_activate("Raise", Vector3(1.0, 0.0, 0.0))
	await wait_seconds(Standee.SINK_TIME + 0.3) # it rises, then strikes
	assert_true(weak.health.is_dead(), "the Ally killed it")
	assert_eq(bursts[0] as int, 1, "Raise's kill Trigger burst where it died")
	assert_true(player.timed.is_empty(), "Finisher's Trigger is Nova's: it fires only for Nova's own Hit")


func test_nothing_the_player_lands_hits_the_ally() -> void:
	_activate("Raise", Vector3(2.0, 0.0, 0.0))
	var ally := _ally()
	ally.set_physics_process(false) # stands where it rose
	var at := ally.global_position
	assert_eq(Hurtbox.around(player.get_world_3d(), at, 1.0, Faction.hostile_mask(player.faction)).size(), 0,
			"no Hurtbox an Enemy-seeking Skill (Spark's chain, Shards, a Burst) could find")
	_activate("Spark", Vector3.RIGHT)
	_activate("Shards", Vector3.RIGHT)
	_activate("Nova", Vector3.FORWARD)
	_activate("Leap", Vector3(1.5, 0.0, 0.5))
	await wait_seconds(0.6) # the balls fly through it; Leap's Burst lands as its Standee comes down
	assert_eq(ally.health.current, ally.health.max_health, "nothing the player threw or burst hurt it")


func test_the_ally_follows_the_player_across_a_leap_and_a_teleport() -> void:
	_activate("Raise", Vector3(1.0, 0.0, 0.0))
	_activate("Leap", Vector3(-6.0, 0.0, 0.0))
	_activate("Teleport", Vector3(0.0, 0.0, -4.0))
	var ally := _ally()
	# This floor lies at y 0, not at the 0.2 a Level's bakes at: with the offset no path point is ever reached.
	(ally.get_node(^"Chase") as Chase).path_height_offset = 0.0
	var far := ally.global_position.distance_to(player.global_position)
	await wait_seconds(4.0)
	var near := ally.global_position.distance_to(player.global_position)
	assert_gt(far, 5.0)
	assert_lt(near, ally.follow_distance + 0.6, "it walked back to the player")
