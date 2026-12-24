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
	"res://scenes/first_act/long_garden.tscn",
	"res://scenes/first_act/sorting_room.tscn",
]


# Rule 5.
func test_the_act_starts_with_carrot_throw_alone() -> void:
	var game := await _start_act()
	assert_eq(game.player.skills.size(), 1, "no other Skill, so none in the Skill drawer")
	assert_true(game.player.knows(CARROT_THROW))
	assert_eq(game.player.skill_bar.skill_in(0), game.player.skills[0], "in the main slot")
	assert_eq(game.player.drops.chance, 0.0, "and no Drops (rule 8)")
	for slot in range(1, SkillBar.SLOTS):
		assert_null(game.player.skill_bar.skill_in(slot), "Slot %d is empty" % (slot + 1))


# Rule 4: the order, each Level whole, the Boss in the last one only.
func test_the_levels_lead_to_each_other_and_end_with_the_boss() -> void:
	var scene: PackedScene = load(LEVELS[0])
	for i in LEVELS.size():
		assert_eq(scene.resource_path, LEVELS[i])
		var level: ActLevel = autofree(scene.instantiate())
		assert_true(level.has_node("Entrance"), LEVELS[i])
		assert_gt(level.get_node("Enemies").get_child_count(), 0, LEVELS[i])
		var last := i == LEVELS.size() - 1
		assert_eq(level.boss != null, last, LEVELS[i])
		assert_eq(level.next == null, last, LEVELS[i])
		scene = level.next


# The Entrance, every Enemy, the Parcel and the Exit are joined by one navmesh.
func test_every_level_can_be_walked_from_its_entrance() -> void:
	for path in LEVELS:
		var level: ActLevel = (load(path) as PackedScene).instantiate()
		add_child(level)
		await wait_physics_frames(3)
		var goals: Array[Node] = [level.get_node("Exit")]
		goals.append_array(level.get_node("Enemies").get_children())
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


# Its body would keep an Ally with a short Range off.
func test_a_small_sprout_can_hit_the_boss() -> void:
	var game := await _start_act()
	Console.execute("level " + LEVELS[3])
	var boss := _level(game).boss
	game.player.learn(SPROUT)
	game.player.skill_bar.skill_in(1).try_activate(Vector3.FORWARD, [])
	await wait_seconds(4.0)
	assert_lt(boss.health.current, boss.health.max_health)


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
	Console.execute("level " + LEVELS[3])
	assert_true(game.boss_bar.visible)
	assert_gt(game.camera.size, Game.VIEW_HEIGHT, "room for the whole Boss")
	var boss := _level(game).boss
	boss.health.damage(boss.health.max_health / 4.0)
	assert_almost_eq(game.boss_bar.fraction, 0.75, 0.001)
	Console.execute("level " + LEVELS[3])
	assert_eq(game.boss_bar.fraction, 1.0, "a new Boss is whole")
	_level(game).boss.health.damage(INF)
	assert_false(game.boss_bar.visible, "gone with the Boss")
	Console.execute("dungeon 1")
	assert_eq(game.camera.size, Game.VIEW_HEIGHT, "as before in any other Level")


# Rule 14: crouched through the Wind-up, then a Hit all around.
func test_the_boss_slams_all_around_after_its_wind_up() -> void:
	var game := await _start_act()
	Console.execute("level " + LEVELS[3])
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
