extends GutTest
## The first act (.scratch/first-act/spec.md, step 1), run as the title screen starts it: the Skills the
## player starts with, the Levels in their order, the ribbon, the Boss and its bar.

const FIRST_ACT := preload("res://scenes/first_act/first_act.tscn")
const CARROT_THROW := preload("res://skills/carrot_throw/carrot_throw.tscn")
const BURROW := preload("res://skills/burrow/burrow.tscn")
const SPROUT := preload("res://skills/sprout/sprout.tscn")
const LEVELS: Array[String] = [
	"res://scenes/first_act/garden_gate.tscn",
	"res://scenes/first_act/fallen_arch.tscn",
	"res://scenes/first_act/kitchen_garden.tscn",
	"res://scenes/first_act/greenhouse.tscn",
	"res://scenes/first_act/hedge_maze.tscn",
	"res://scenes/first_act/mill_pond.tscn",
	"res://scenes/first_act/long_garden.tscn",
	"res://scenes/first_act/sorting_hall.tscn",
	"res://scenes/first_act/sorting_room.tscn",
]
const BREATHER := 7 # the sorting hall has no Enemies
const MINI_BOSSES: Array[int] = [4, 5]
const LAST := 8


# Rule 5.
func test_the_act_starts_with_carrot_throw_alone() -> void:
	var game := await _start_act()
	assert_eq(game.player.skills.size(), 1, "no other Skill, so none in the Skill drawer")
	assert_true(game.player.knows(CARROT_THROW))
	assert_eq(game.player.skill_bar.skill_in(0), game.player.skills[0], "in the main slot")
	assert_eq(game.player.satchel.stamps, [] as Array[Stamp], "an empty Satchel")
	for slot in range(1, SkillBar.SLOTS):
		assert_null(game.player.skill_bar.skill_in(slot), "Slot %d is empty" % (slot + 1))


# Rule 4: the order, each Level whole, the Boss in the last one only.
func test_the_levels_lead_to_each_other_and_end_with_the_boss() -> void:
	var file := LEVELS[0]
	for i in LEVELS.size():
		assert_eq(file, LEVELS[i])
		var level: ActLevel = autofree((load(file) as PackedScene).instantiate())
		assert_true(level.has_node("Entrance"), LEVELS[i])
		assert_eq(level.get_node("Enemies").get_child_count() == 0, i == BREATHER, LEVELS[i])
		var last := i == LAST
		assert_eq(level.boss != null, last or i in MINI_BOSSES, LEVELS[i])
		assert_eq(level.next == "", last, LEVELS[i])
		file = level.next


# The Entrance, every Enemy and the Exit are joined by one navmesh. Only the fallen arch is cut in two, by
# rocks to burrow under: where the player learns Burrow lies on the near side.
func test_every_level_can_be_walked_from_its_entrance() -> void:
	for path in LEVELS:
		var level: ActLevel = (load(path) as PackedScene).instantiate()
		add_child(level)
		await wait_physics_frames(3)
		var goals: Array[Node] = [level.get_node("Exit")]
		goals.append_array(level.get_node("Enemies").get_children())
		if level.has_node("Optional"):
			goals.append_array(level.get_node("Optional").get_children())
		if path == LEVELS[1]:
			goals.assign([level.get_node("AtRocks")])
		var map := level.get_world_3d().navigation_map
		var from := (level.get_node("Entrance") as Node3D).global_position
		# The navmesh joins the map on another thread, which on a busy Mac takes more than those three frames.
		await wait_until(func() -> bool: return NavigationServer3D.map_get_closest_point_owner(map, from).is_valid(), 5.0)
		for goal: Node3D in goals:
			var way := NavigationServer3D.map_get_path(map, from, goal.global_position, true)
			var short := INF if way.is_empty() else Vector2(way[-1].x - goal.global_position.x, way[-1].z - goal.global_position.z).length()
			# The Exit's middle is on its stairs, and a baked floor ends at their foot.
			assert_lt(short, 0.6 if goal.name == &"Exit" else 0.5, "%s: %s" % [path, goal.name])
		remove_child(level)
		level.free()


# Rules 6 and 9.
func test_the_exit_opens_with_the_last_enemy_dead_and_leads_on() -> void:
	var game := await _start_act()
	var level := _level(game)
	var exit: Area3D = level.get_node("Exit")
	game.player.global_position = exit.global_position
	await wait_physics_frames(3)
	assert_eq(_level(game), level, "closed: standing in it leads nowhere")
	assert_false(level.is_open())
	game.player.build.points = 2
	await _kill_all(level)
	await wait_physics_frames(3)
	assert_eq(_level(game).scene_file_path, LEVELS[1], "on to the next, though the player stood there already")
	assert_eq(game.player.build.points, 2, "points carry over")
	assert_eq(game.player.global_position, (_level(game).get_node("Entrance") as Node3D).global_position)


# Side rooms are the player's choice.
func test_optional_enemies_do_not_hold_the_exit() -> void:
	var game := await _start_act()
	Console.execute("level " + LEVELS[4])
	var level := _level(game)
	assert_gt(level.get_node("Optional").get_child_count(), 0)
	await _kill_all(level)
	assert_true(level.is_open())


# The later Levels are harder: tougher Enemies, but the same Boss.
func test_a_level_makes_its_enemies_tougher_but_not_its_boss() -> void:
	var game := await _start_act()
	Console.execute("level " + LEVELS[5])
	var level := _level(game)
	assert_eq(level.boss.health.max_health, 480.0)
	var zombie: Enemy = level.get_node("Enemies/Zombie")
	assert_almost_eq(zombie.health.max_health, 67.5, 0.1, "50 and a third")


# Its body would keep an Ally with a short Range off.
func test_a_small_sprout_can_hit_the_boss() -> void:
	var game := await _start_act()
	Console.execute("level " + LEVELS[LAST])
	var boss := _level(game).boss
	game.player.global_position = boss.global_position + Vector3(0.0, 0.0, 6.0)
	game.player.learn(SPROUT)
	game.player.skill_bar.skill_in(1).try_activate(Vector3.FORWARD, [])
	await wait_seconds(4.0)
	assert_lt(boss.health.current, boss.health.max_health)


# Rule 18: the player comes back beside it, where nothing notices them.
func test_every_level_has_one_postbox_near_its_entrance_that_no_enemy_watches() -> void:
	for path in LEVELS:
		var level: ActLevel = (load(path) as PackedScene).instantiate()
		add_child(level)
		var boxes := level.find_children("Postbox*", "StaticBody3D", true, false)
		assert_eq(boxes.size(), 1, path)
		var box := boxes[0] as StaticBody3D
		var entrance := (level.get_node("Entrance") as Node3D).global_position
		assert_between(entrance.distance_to(box.global_position), 1.0, 4.0, "%s: near" % path)
		assert_false((level.get_node("Garden") as Garden).postbox_at_exit, "%s: no second one" % path)
		for enemy: Enemy in level.get_node("Enemies").get_children():
			var notices := (enemy.get_node("Aggro") as Aggro).radius
			assert_gt(enemy.global_position.distance_to(entrance), notices, "%s: %s" % [path, enemy.name])
		remove_child(level)
		level.free()


# Rule 13: a Hit doesn't make an Enemy notice, so the Boss must notice from farther than any throw,
# with both points of the Node "+8% range" in too.
func test_the_boss_notices_from_farther_than_a_carrot_flies() -> void:
	var level: ActLevel = autofree((load(LEVELS[LAST]) as PackedScene).instantiate())
	var throw: Skill = autofree(CARROT_THROW.instantiate())
	var hurtbox := level.boss.get_node("Hurtbox/CollisionShape3D") as CollisionShape3D
	var reaches := throw.range * 1.16 + (hurtbox.shape as CapsuleShape3D).radius
	assert_gt((level.boss.get_node("Aggro") as Aggro).radius, reaches)


# Rules 19 and 20.
func test_the_main_slot_throws_beside_a_postbox_and_points_go_in_anywhere() -> void:
	var game := await _start_act()
	var skill := game.player.skills[0]
	var node := skill.tree_nodes()[0]
	game.player.build.points = 1
	game.player.global_position = (_level(game).get_node("Postbox") as Node3D).global_position + Vector3(0, 0, 1)
	await wait_physics_frames(2)
	assert_null(game.player.reached(), "the main slot is for fighting")
	game.player.global_position += Vector3(0, 0, 4)
	await wait_physics_frames(2)
	assert_eq(game.player.build.invest(skill, node).refusal, "")
	assert_eq(game.player.build.take_back(skill, node).refusal, "")


func test_a_skill_learned_with_every_slot_full_goes_in_none() -> void:
	var game := await _start_act()
	var throw := game.player.skills[0]
	for slot in SkillBar.SLOTS:
		game.player.skill_bar.set_skill(slot, throw)
	game.player.learn(BURROW)
	assert_true(game.player.knows(BURROW))
	for slot in SkillBar.SLOTS:
		assert_eq(game.player.skill_bar.skill_in(slot), throw)


# Rules 15 and 16, and 17's whole Boss after a restart.
func test_the_boss_bar_follows_the_boss() -> void:
	var game := await _start_act()
	assert_false(game.boss_bar.visible, "no Boss at the garden gate")
	assert_eq(game.camera.size, Game.VIEW_HEIGHT)
	Console.execute("level " + LEVELS[LAST])
	assert_false(game.boss_bar.visible, "it has not noticed the player")
	game.player.global_position = _level(game).boss.global_position + Vector3(0.0, 0.0, 6.0)
	await wait_physics_frames(3)
	assert_true(game.boss_bar.visible)
	assert_has(game.boss_bar._marks, 0.7)
	assert_has(game.boss_bar._marks, 0.35)
	assert_eq(game.boss_bar._marks.size(), 2)
	assert_gt(game.camera.size, Game.VIEW_HEIGHT, "room for the whole Boss")
	var boss := _level(game).boss
	boss.health.damage(boss.health.max_health / 4.0)
	assert_almost_eq(game.boss_bar.fraction, 0.75, 0.001)
	assert_eq(game.boss_bar._health.text, "75%")
	boss.health.damage(boss.health.current - 0.1)
	assert_eq(game.boss_bar._health.text, "1%")
	Console.execute("level " + LEVELS[LAST])
	assert_eq(game.boss_bar.fraction, 1.0, "a new Boss is whole")
	assert_eq(game.boss_bar._health.text, "100%")
	_level(game).boss.health.damage(INF)
	assert_false(game.boss_bar.visible, "gone with the Boss")
	Console.execute("dungeon 1")
	assert_eq(game.camera.size, Game.VIEW_HEIGHT, "as before in any other Level")


func test_boss_bar_matches_the_extra_damage_and_clears_on_departure() -> void:
	var game := await _start_act()
	game.player.health.immortal = true
	Console.execute("level " + Campaign.arena(2, 2))
	var bar := game.boss_bar
	var boss := _level(game).boss
	var skill := boss.skills[0] as ArenaSkill
	assert_eq(bar._marks, [0.68, 0.36] as Array[float])
	assert_false(bar._recovery.visible)
	SkillUse.of(skill).speed_factor = 1.2
	game.player.global_position = Vector3(7.5, 0, 10.5)
	await wait_until(func() -> bool: return bar._recovery.is_visible_in_tree(), 6.0)
	assert_eq(bar._bonus.text, "+70%")
	var start := boss.recovery_fraction()
	await wait_physics_frames(8)
	assert_between(boss.recovery_fraction(), 0.01, start - 0.05)
	assert_false(bar._name.get_rect().intersects(bar._recovery.get_rect()))
	assert_false(bar._health.get_rect().intersects(bar._recovery.get_rect()))
	Console.execute("level " + Campaign.arena(3, 2))
	assert_false(bar._recovery.visible)
	assert_eq(bar._marks, [0.68, 0.33] as Array[float])
	var press := _level(game).boss.health
	press.damage(press.max_health * 0.72)
	assert_eq(bar._health.text, "28%")
	Console.execute("level " + Campaign.arena(3, 0))
	assert_eq(bar._marks.size(), 0)


# Rule 14: crouched through the Wind-up, then a Hit all around.
func test_the_boss_slams_all_around_after_its_wind_up() -> void:
	var game := await _start_act()
	Console.execute("level " + LEVELS[LAST])
	var boss := _level(game).boss
	game.player.global_position = boss.global_position + Vector3(1.6, 0.0, 0.0)
	await wait_physics_frames(20)
	assert_eq(game.player.health.current, 100.0, "still winding up")
	game.player.global_position = boss.global_position + Vector3(-1.6, 0.0, 0.0)
	await wait_physics_frames(60)
	assert_eq(game.player.health.current, 75.0, "behind it is no safer")
	assert_true(game.boss_bar._recovery.is_visible_in_tree())
	assert_eq(game.boss_bar._bonus.text, "+70%")
	assert_between(boss.recovery_fraction(), 0.01, 0.6)
	game.player.health.damage(INF)
	assert_false(game.boss_bar.visible)
	assert_false(game.boss_bar._recovery.visible)


# Rule 21: whoever died beside an Enemy comes back to one that has not noticed them.
func test_no_enemy_notices_where_the_player_died() -> void:
	var game := await _start_act()
	Console.execute("level " + LEVELS[LAST])
	game.player.global_position = _level(game).boss.global_position + Vector3(0.0, 0.0, 6.0)
	await wait_physics_frames(3)
	assert_not_null(_level(game).boss.quarry(), "it noticed the player")
	game.player.health.damage(INF)
	game._restart_level()
	await wait_physics_frames(5)
	assert_null(_level(game).boss.quarry(), "the new one did not")
	game.player.global_position = _level(game).boss.global_position + Vector3(0.0, 0.0, 6.0)
	await wait_physics_frames(3)
	assert_not_null(_level(game).boss.quarry(), "until the player is near again")


func _start_act() -> Game:
	var act := FIRST_ACT.instantiate()
	add_child_autofree(act)
	await wait_physics_frames(1)
	return act.get_node("Game")


func _level(game: Game) -> ActLevel:
	return game.world.get_child(1)


## Kills every Enemy of `level` and waits until they have sunk.
func _kill_all(level: ActLevel) -> void:
	for enemy: Enemy in level.get_node("Enemies").get_children():
		enemy.health.damage(INF)
	await wait_seconds(0.8)
