extends GutTest

const Fixture := preload("res://tests/fixture.gd")
const KINDS := ["hookjaw", "breakwater", "mooring_crab", "cutter", "binder", "blind_press"]


func after_each() -> void:
	get_tree().paused = false
	for number in find_children("*", "FloatingNumber", false, false):
		number.free()


func _boss(kind: String, speed := 1.0, damage := 1.0) -> Enemy:
	var scene := load("res://characters/enemy/%s.tscn" % kind) as PackedScene
	var boss := scene.instantiate() as Enemy
	boss.position = Vector3(7.5, 0, 5.5)
	boss.make_tougher(1.0, damage, speed)
	add_child_autofree(boss)
	return boss


func _player() -> Player:
	var player := Fixture.player(self)
	player.global_position = Vector3(7.5, 0, 10.5)
	return player


func _pattern(boss: Enemy) -> ArenaSkill:
	return boss.get_node(^"Skills/Pattern") as ArenaSkill


func test_every_kind_warns_before_hitting_an_idle_player_and_leaves_an_opening() -> void:
	var player := _player()
	player.health.immortal = true
	for kind: String in KINDS:
		var boss := _boss(kind)
		await wait_physics_frames(30)
		assert_eq(player.health.current, player.health.max_health, kind)
		var pattern := _pattern(boss)
		var hit := (player.get_node(^"Skills/Attack") as Skill).snapshot([])
		assert_eq(boss.damage_of(hit), hit.number(Skill.DAMAGE), kind)
		var use := SkillUse.of(pattern)
		var frames := 0
		while use.damage_taken == 1.0 and frames < 450:
			await wait_physics_frames(2)
			frames += 2
		assert_lt(player.health.current, player.health.max_health, kind)
		assert_almost_eq(boss.damage_of(hit), hit.number(Skill.DAMAGE) * 1.7, 0.001, kind)
		boss.health.damage(boss.health.current)
		assert_false((pattern.get_node(^"Marks") as Node3D).visible, kind)
		player.health.restore()


func test_a_locked_harpoon_does_not_follow_a_sidestep() -> void:
	var player := _player()
	var boss := _boss("hookjaw")
	await wait_physics_frames(115)
	assert_eq(_pattern(boss)._step, ArenaSkill.Step.LOCK)
	player.global_position.x += 3.0
	await wait_physics_frames(90)
	assert_eq(player.health.current, player.health.max_health)


func test_the_crab_holds_its_phase_through_a_volley_and_snags_only_on_a_fresh_post() -> void:
	var player := _player()
	var boss := _boss("mooring_crab")
	var skill := _pattern(boss)
	boss.health.damage(boss.health.max_health * 0.4)
	await wait_physics_frames(54)
	assert_eq(skill._phase, 2)
	boss.health.damage(boss.health.max_health * 0.3)
	var post := Vector3(5.5, 0.0, 8.5)
	player.global_position = post + (post - boss.global_position).normalized() * 2.0
	await wait_physics_frames(90)
	assert_eq(skill._phase, 2)
	assert_eq(skill._step, ArenaSkill.Step.SNAG)
	assert_eq(skill._spent, 0)
	assert_eq(player.health.current, player.health.max_health)
	assert_eq(skill._duration, 2.45)
	assert_false(skill._second)
	await wait_physics_frames(380)
	assert_eq(skill._phase, 3)
	assert_ne(skill._snag, 0)


func test_the_wave_checks_each_crossing_once_even_when_the_fox_is_underground() -> void:
	var player := _player()
	_boss("breakwater")
	await wait_physics_frames(112)
	player.go_underground()
	await wait_physics_frames(55)
	player.come_up()
	await wait_physics_frames(60)
	assert_eq(player.health.current, player.health.max_health)


func test_the_press_clamps_before_the_six_interleaved_strikes_and_clears_after_them() -> void:
	var folds := ArenaFolds.new()
	folds.press(Vector2(5, 6), false, 3)
	assert_eq(folds.lanes.size(), 6)
	for i in 6:
		assert_eq(folds.lanes[i].row, i % 2 == 0)
	var outside := Vector2(2, 2)
	assert_false(folds.hits(1, outside, 1.79))
	assert_true(folds.hits(1, outside, 1.81))
	assert_false(folds.hits(1, outside, 1.82))
	assert_false(folds.hits(1, outside, folds.opens))
	var first := folds.lanes[0]
	var point := first.rect.get_center()
	assert_true(folds.hits(1, point, first.at))
	assert_false(folds.hits(1, point, first.at + 0.01))
	assert_false(folds.hits(2, point, first.at + 0.4))


func test_express_advances_every_warning_and_the_floodgate_lane_uses_map_damage() -> void:
	var player := _player()
	var boss := _boss("mooring_crab", 1.2, 1.35)
	var skill := _pattern(boss)
	skill.floodgate = true
	await wait_physics_frames(60)
	assert_eq(player.health.current, player.health.max_health)
	await wait_physics_frames(12)
	assert_eq(skill._step, ArenaSkill.Step.LOCK)
	assert_almost_eq(player.health.current, player.health.max_health - 22.0 * 1.35, 0.01)


func _sorting_room() -> Game:
	var game := (load("res://scenes/game.tscn") as PackedScene).instantiate() as Game
	game.opening_level = load("res://scenes/first_act/sorting_room.tscn")
	add_child_autofree(game)
	return game


func test_an_airmail_hat_can_start_the_sorting_room_from_the_entrance() -> void:
	var game := _sorting_room()
	var level := game.world.get_child(-1) as ActLevel
	var player := game.player
	Fixture.gear(player, &"airmail", Rarity.Tier.LEGENDARY)
	await wait_process_frames(90)
	(game.gear_reveal.get_node(^"%WearIt") as Button).pressed.emit()
	await wait_physics_frames(5)
	assert_false(game.boss_bar.visible)
	assert_ne(Music.music, level.boss_music)
	var carrot := player.get_node(^"Skills/CarrotThrow") as Skill
	var to_boss := level.boss.global_position - player.global_position
	assert_true(carrot.try_activate(to_boss, player.activation_modifiers()))
	await wait_physics_frames(75)
	assert_lt(level.boss.health.current, level.boss.health.max_health)
	assert_true(game.boss_bar.visible)
	assert_eq(Music.music, level.boss_music)


func test_every_boss_notices_one_surviving_hit_and_ignores_pushes_and_lethal_openers() -> void:
	var player := Fixture.player(self)
	var bar := (load("res://ui/boss_bar.tscn") as PackedScene).instantiate() as BossBar
	add_child_autofree(bar)
	var rooms: Array[String] = [
		"res://scenes/first_act/hedge_maze.tscn",
		"res://scenes/first_act/mill_pond.tscn",
		"res://scenes/first_act/sorting_room.tscn",
	]
	for act in range(2, 4):
		for encounter in 3:
			rooms.append(Campaign.arena(act, encounter))
	var push := Hit.new(Snapshot.of([], {Skill.DAMAGE: 0.0}, []), player, false)
	var wound := Hit.new(Snapshot.of([], {Skill.DAMAGE: 1.0}, []), player, false)
	var lethal := Hit.new(Snapshot.of([], {Skill.DAMAGE: 5000.0}, []), null, false)
	for path in rooms:
		var file := load(path) as PackedScene
		var level := file.instantiate() as ActLevel
		player.global_position = (level.get_node(^"Entrance") as Marker3D).position
		add_child(level)
		bar.show_boss(level.boss)
		await wait_physics_frames(4)
		var boss := level.boss
		var notices: Array[bool] = []
		boss.noticed.connect(func() -> void: notices.append(true))
		boss.hurtbox.take_hit(push, Vector3.FORWARD)
		assert_eq(notices.size(), 0, path)
		assert_false(bar.visible, path)
		boss.hurtbox.take_hit(wound, Vector3.FORWARD)
		assert_true(bar.visible, path)
		assert_eq(boss.quarry(), player, path)
		boss.hurtbox.take_hit(wound, Vector3.FORWARD)
		player.global_position = boss.global_position + Vector3.BACK
		await wait_physics_frames(3)
		assert_eq(notices.size(), 1, path)
		level.free()
		level = file.instantiate() as ActLevel
		add_child(level)
		bar.show_boss(level.boss)
		notices.clear()
		level.boss.noticed.connect(func() -> void: notices.append(true))
		level.boss.hurtbox.take_hit(lethal, Vector3.FORWARD)
		assert_eq(notices.size(), 0, path)
		assert_false(bar.visible, path)
		level.free()
		await wait_physics_frames(2)


func test_a_ranged_hit_leaves_ordinary_aggro_unchanged() -> void:
	var player := _player()
	var zombie := Fixture.zombie_at(self, Vector3.ZERO)
	var hit := (player.get_node(^"Skills/Attack") as Skill).snapshot([])
	zombie.hurtbox.take_hit(Hit.new(hit, player, false), Vector3.FORWARD)
	assert_lt(zombie.health.current, zombie.health.max_health)
	assert_null(zombie.quarry())


func test_losing_the_fox_to_burrow_never_suspends_or_restarts_a_wave() -> void:
	var player := _player()
	var boss := _boss("mooring_crab")
	var skill := _pattern(boss)
	await wait_physics_frames(205)
	assert_eq(skill._step, ArenaSkill.Step.RECOVER)
	var wave := skill._waves[0]
	var before := wave.radius
	player.go_underground()
	await wait_physics_frames(30)
	assert_eq(skill._step, ArenaSkill.Step.WAIT)
	assert_eq(SkillUse.of(skill).damage_taken, 1.0, "the wave outlasts the bonus")
	assert_gt(wave.radius, before)
	var marks := skill.get_node(^"Marks") as ArenaMarks
	assert_gt(marks.mesh.get_surface_count(), 0, "the last wave stays visible")
	await wait_physics_frames(90)
	assert_true(wave.has_left_room())
	assert_true(skill._waves.is_empty())
	assert_eq(marks.mesh.get_surface_count(), 0)
	player.come_up()
	await wait_physics_frames(40)
	assert_true(skill._waves.is_empty(), "the next activation starts with no old front")


func test_floodgate_mirrors_the_posts_for_movement_display_and_snagging() -> void:
	var player := _player()
	var boss := _boss("mooring_crab")
	var skill := _pattern(boss)
	skill.floodgate = true
	await wait_physics_frames(54)
	var post := Vector3(9.5, GroundMark.HEIGHT, 8.5)
	assert_eq(skill._posts[0].global_position, post)
	assert_eq(skill._posts[1].global_position, Vector3(5.5, GroundMark.HEIGHT, 11.5))
	assert_gte(boss.global_position.distance_to(post), 2.1)
	player.global_position = post + (post - boss.global_position).normalized() * 2.0
	player.global_position.y = 0.0
	await wait_physics_frames(90)
	assert_eq(skill._step, ArenaSkill.Step.SNAG)
	assert_eq(skill._spent, 0)
