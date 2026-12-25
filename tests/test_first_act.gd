extends GutTest
## The first act (.scratch/first-act/spec.md, step 1), run as the title screen starts it: the Skills the
## player starts with, the Levels in their order, the ribbon, the Parcels, the Boss and its bar.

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
	var scene: PackedScene = load(LEVELS[0])
	for i in LEVELS.size():
		assert_eq(scene.resource_path, LEVELS[i])
		var level: ActLevel = autofree(scene.instantiate())
		assert_true(level.has_node("Entrance"), LEVELS[i])
		assert_eq(level.get_node("Enemies").get_child_count() == 0, i == BREATHER, LEVELS[i])
		var last := i == LAST
		assert_eq(level.boss != null, last or i in MINI_BOSSES, LEVELS[i])
		assert_eq(level.next == null, last, LEVELS[i])
		scene = level.next


# The Entrance, every Enemy, the Parcel and the Exit are joined by one navmesh. Only the fallen arch is cut in
# two, by rocks to burrow under: its Parcel lies on the near side.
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
			goals.clear()
		if level.has_node("Parcel"):
			goals.append(level.get_node("Parcel"))
		var map := level.get_world_3d().navigation_map
		var from := (level.get_node("Entrance") as Node3D).global_position
		for goal: Node3D in goals:
			var way := NavigationServer3D.map_get_path(map, from, goal.global_position, true)
			var short := INF if way.is_empty() else Vector2(way[-1].x - goal.global_position.x, way[-1].z - goal.global_position.z).length()
			assert_lt(short, 0.5, "%s: %s" % [path, goal.name])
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


# Rule 6: a Skill can't be left behind.
func test_the_exit_waits_for_the_parcel() -> void:
	var game := await _start_act()
	Console.execute("level " + LEVELS[1])
	var level := _level(game)
	await _kill_all(level)
	assert_false(level.is_open(), "its Parcel still lies there")
	(level.get_node("Parcel") as Parcel).take_away()
	assert_true(level.is_open())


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


# Rules 18 and 21: from anywhere within the Postbox's reach, every Enemy is farther than it notices.
func test_every_level_has_one_postbox_near_its_entrance_that_no_enemy_watches() -> void:
	for path in LEVELS:
		var level: ActLevel = (load(path) as PackedScene).instantiate()
		add_child(level)
		var boxes := level.find_children("*", "Postbox", true, false)
		assert_eq(boxes.size(), 1, path)
		var box := boxes[0] as Postbox
		var from_entrance := (level.get_node("Entrance") as Node3D).global_position.distance_to(box.global_position)
		assert_between(from_entrance, box.reach, 4.0, "%s: near, but the first press still throws" % path)
		assert_false((level.get_node("Garden") as Garden).postbox_at_exit, "%s: no red postbox that does nothing" % path)
		for enemy: Enemy in level.get_node("Enemies").get_children():
			var notices := (enemy.get_node("Aggro") as Aggro).radius
			var away := enemy.global_position.distance_to(box.global_position)
			assert_gt(away, notices + box.reach, "%s: %s" % [path, enemy.name])
			away = enemy.global_position.distance_to((level.get_node("Entrance") as Node3D).global_position)
			assert_gt(away, notices, "%s: %s from the Entrance" % [path, enemy.name])
		remove_child(level)
		level.free()


# Rule 13: a Hit doesn't make an Enemy notice, so the Boss must notice from farther than any throw,
# with both points of the Node "8% increased Range" in too.
func test_the_boss_notices_from_farther_than_a_carrot_flies() -> void:
	var level: ActLevel = autofree((load(LEVELS[LAST]) as PackedScene).instantiate())
	var throw: Skill = autofree(CARROT_THROW.instantiate())
	var hurtbox := level.boss.get_node("Hurtbox/CollisionShape3D") as CollisionShape3D
	var reaches := throw.range * 1.16 + (hurtbox.shape as CapsuleShape3D).radius
	assert_gt((level.boss.get_node("Aggro") as Aggro).radius, reaches)


# Rule 21.
func test_an_enemy_after_the_player_closes_the_postbox() -> void:
	var game := await _start_act()
	var box := _level(game).get_node("Postbox") as Postbox
	game.player.global_position = box.global_position + Vector3(0, 0, 1)
	await wait_physics_frames(2)
	assert_eq(game.player.reached(), box as Reachable)
	var enemy := _level(game).get_node("Enemies").get_child(0) as Enemy
	enemy.global_position = box.global_position + Vector3(0, 0, -2)
	await wait_physics_frames(5)
	assert_null(game.player.reached(), "the main slot is for fighting now")
	enemy.free()
	await wait_physics_frames(2)
	assert_eq(game.player.reached(), box as Reachable)


# Rules 19, 20 and 23.
func test_points_are_spent_at_the_postbox_only() -> void:
	var game := await _start_act()
	var skill := game.player.skills[0]
	var node := skill.tree_nodes()[0]
	game.player.build.points = 1
	await wait_physics_frames(2)
	assert_eq(game.player.build.invest(skill, node).refusal, Build.NOT_AT_POSTBOX)
	game.player.global_position = (_level(game).get_node("Postbox") as Node3D).global_position + Vector3(0, 0, 1)
	await wait_physics_frames(2)
	game.player.skill_bar.press(0)
	assert_true(get_tree().paused, "the main slot opened the pause menu")
	assert_true((game.pause_menu.get_node("%Menu") as Control).visible)
	assert_eq(game.player.build.invest(skill, node).refusal, "")
	game.pause_menu.back()
	assert_false(get_tree().paused, "Back leads straight to the game")
	game.player.global_position = (_level(game).get_node("Entrance") as Node3D).global_position
	await wait_physics_frames(2)
	assert_eq(game.player.build.take_back(skill, node).refusal, Build.NOT_AT_POSTBOX)
	var testing_aid: bool = Settings.get_value(&"customise_in_dungeon")
	assert_true(testing_aid, "the testing aid is on, and changes nothing here (rule 23)")


# Rules 10 and 12.
func test_a_parcel_gives_its_skill_once() -> void:
	var game := await _start_act()
	Console.execute("level " + LEVELS[1])
	var parcel: Parcel = _level(game).get_node("Parcel")
	game.player.global_position = parcel.global_position
	await wait_physics_frames(4)
	assert_false(is_instance_valid(parcel), "picked up")
	assert_true(game.player.knows(BURROW))
	assert_eq(game.player.skill_bar.skill_in(1).title, "Burrow", "in the first empty slot")
	Console.execute("level " + LEVELS[1])
	await wait_physics_frames(1)
	assert_false(_level(game).has_node("Parcel"), "none for a Skill the player has")
	assert_eq(game.player.skills.size(), 2)


# Rule 11.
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
	assert_gt(game.camera.size, Game.VIEW_HEIGHT, "room for the whole Boss")
	var boss := _level(game).boss
	boss.health.damage(boss.health.max_health / 4.0)
	assert_almost_eq(game.boss_bar.fraction, 0.75, 0.001)
	Console.execute("level " + LEVELS[LAST])
	assert_eq(game.boss_bar.fraction, 1.0, "a new Boss is whole")
	_level(game).boss.health.damage(INF)
	assert_false(game.boss_bar.visible, "gone with the Boss")
	Console.execute("dungeon 1")
	assert_eq(game.camera.size, Game.VIEW_HEIGHT, "as before in any other Level")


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
