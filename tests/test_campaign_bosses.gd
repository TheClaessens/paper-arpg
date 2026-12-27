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
		assert_eq(boss.recovery_fraction(), 0.0, kind)
		match kind:
			"mooring_crab": assert_eq(pattern.phase_marks(), [0.68, 0.36])
			"blind_press": assert_eq(pattern.phase_marks(), [0.68, 0.33])
			_: assert_true(pattern.phase_marks().is_empty(), kind)
		var hit := (player.get_node(^"Skills/Attack") as Skill).snapshot([])
		assert_eq(boss.damage_of(hit), hit.number(Skill.DAMAGE), kind)
		var frames := 0
		while boss.recovery_fraction() == 0.0 and frames < 450:
			await wait_physics_frames(2)
			frames += 2
		assert_lt(player.health.current, player.health.max_health, kind)
		assert_almost_eq(boss.damage_of(hit), hit.number(Skill.DAMAGE) * 1.7, 0.001, kind)
		var opening := boss.recovery_fraction()
		assert_gt(opening, 0.95, kind)
		await wait_physics_frames(10)
		assert_lt(boss.recovery_fraction(), opening, kind)
		boss.health.damage(boss.health.current)
		assert_eq(boss.recovery_fraction(), 0.0, kind)
		assert_false((pattern.get_node(^"Marks") as Node3D).visible, kind)
		player.health.restore()


# Allow 0.2 s to read a mark, then walk at the fox's base speed.
func _walk(player: Player, destination: Vector3) -> void:
	await wait_physics_frames(12)
	for frame in 48:
		var remaining := destination - player.global_position
		if remaining.is_zero_approx():
			break
		player.move_and_collide(remaining.limit_length(4.0 / 60.0))
		await wait_physics_frames(1)
	assert_almost_eq(player.global_position.distance_to(destination), 0.0, 0.001)


func test_each_harpoon_locks_again_and_all_four_can_be_sidestepped_on_foot() -> void:
	var player := _player()
	var boss := _boss("hookjaw")
	var skill := _pattern(boss)
	for shot in range(1, 5):
		for frame in 150:
			if skill._step == ArenaSkill.Step.LOCK and skill._shot == shot:
				break
			await wait_physics_frames(1)
		assert_eq(skill._step, ArenaSkill.Step.LOCK)
		assert_eq(skill._shot, shot)
		assert_eq(skill._snag, -1)
		var relative := ArenaSkill._flat(player.global_position - boss.global_position)
		assert_almost_eq(relative.cross(skill._way), 0.0, 0.001)
		var side := skill._way.orthogonal() * (-1.0 if shot % 2 else 1.0)
		await _walk(player, player.global_position + ArenaSkill._world(side))
	await wait_physics_frames(45)
	assert_eq(skill._step, ArenaSkill.Step.RECOVER)
	assert_eq(player.health.current, player.health.max_health)


func test_a_snag_on_the_second_shot_stops_the_third_and_gives_full_recovery() -> void:
	var player := _player()
	var boss := _boss("hookjaw")
	var skill := _pattern(boss)
	await wait_physics_frames(108)
	assert_eq(skill._step, ArenaSkill.Step.LOCK)
	var post := Vector3(5.5, 0.0, 8.5)
	await _walk(player, post + (post - boss.global_position).normalized() * 0.6)
	await wait_physics_frames(95)
	assert_eq(skill._shot, 2)
	assert_eq(skill._step, ArenaSkill.Step.SNAG)
	assert_eq(skill._duration, 2.7)
	assert_gt(boss.recovery_fraction(), 0.0)
	assert_eq(player.health.current, player.health.max_health)


func test_a_post_does_not_shelter_a_stationary_fox_forever() -> void:
	var player := _player()
	player.global_position = Vector3(4.5, 0.0, 8.5)
	var boss := _boss("hookjaw")
	var skill := _pattern(boss)
	await wait_physics_frames(180)
	assert_eq(skill._step, ArenaSkill.Step.SNAG)
	assert_eq(skill._spent, 0)
	assert_eq(player.health.current, player.health.max_health)
	var first := boss.global_position.x
	assert_gt(first, player.global_position.x)
	await wait_physics_frames(360)
	assert_lt(boss.global_position.x, first, "approach from the left after firing from the right")
	assert_lt(skill._posts[0].scale.y, 1.0)
	assert_lt(player.health.current, player.health.max_health)


func test_a_sidestep_after_lock_does_not_change_hookjaws_next_approach() -> void:
	var player := _player()
	player.global_position = Vector3(4.5, 0.0, 8.5)
	var boss := _boss("hookjaw")
	var skill := _pattern(boss)
	await wait_physics_frames(120)
	assert_eq(skill._step, ArenaSkill.Step.LOCK)
	assert_lt(skill._way.x, 0.0)
	player.global_position.x = boss.global_position.x + 1.0
	await wait_physics_frames(60)
	assert_eq(skill._step, ArenaSkill.Step.SNAG)
	assert_eq(skill._next_side, -1.0)


func test_a_post_behind_the_fox_ends_the_volley_after_the_hit() -> void:
	var player := _player()
	player.global_position = Vector3(7.5, 0.0, 8.5)
	var skill := _pattern(_boss("hookjaw"))
	await wait_physics_frames(180)
	assert_eq(skill._step, ArenaSkill.Step.SNAG)
	assert_eq(skill._shot, 1)
	assert_eq(player.health.current, player.health.max_health - 20.0)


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
	assert_eq(skill._shot, 1)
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


func test_breakwater_marks_two_walkable_gaps_one_at_a_time_before_recovery() -> void:
	var player := _player()
	var start := ArenaSkill._flat(player.global_position)
	var boss := _boss("breakwater")
	var skill := _pattern(boss)
	await wait_physics_frames(62)
	for crossing in 2:
		assert_eq(skill._waves.size(), 1)
		if skill._waves.is_empty():
			return
		var wave := skill._waves[0]
		assert_lt(wave.age, 0.1)
		assert_eq(wave.warning, 1.03)
		assert_eq(boss.recovery_fraction(), 0.0)
		var relative := ArenaSkill._flat(player.global_position) - wave.centre
		var turn := angle_difference(relative.angle(), wave.gap)
		if crossing == 0:
			assert_lt(turn, 0.0)
		else:
			assert_gt(turn, 0.0)
		var goal := wave.centre + Vector2.from_angle(wave.gap) * relative.length()
		if crossing == 1:
			# Mirroring from the new position sends the fox back where it started.
			assert_lt(goal.distance_to(start), 0.01)
		await _walk(player, ArenaSkill._world(goal))
		for frame in 180:
			if wave.has_left_room():
				break
			await wait_physics_frames(1)
		assert_true(wave.has_left_room())
		assert_eq(player.health.current, player.health.max_health)
	await wait_physics_frames(25)
	assert_gt(boss.recovery_fraction(), 0.0)


func test_breakwater_leaves_the_crossing_by_the_fox_when_an_ally_draws_aggro() -> void:
	var player := _player()
	var boss := _boss("breakwater")
	var ally := preload("res://skills/sprout/small_sprout.tscn").instantiate() as Ally
	ally.be_with(player, (player.get_node(^"Skills/Sprout") as Skill).snapshot([]))
	ally.position = Vector3(7.5, 0, 7)
	ally.draw_radius = 4.0
	add_child_autofree(ally)
	ally.set_physics_process(false)
	ally.come_up()
	await wait_physics_frames(62)
	assert_eq(boss.quarry(), ally)
	var wave := _pattern(boss)._waves[0]
	var start := ArenaSkill._flat(player.global_position)
	var gap := wave.centre + Vector2.from_angle(wave.gap) * start.distance_to(wave.centre)
	await _walk(player, ArenaSkill._world(gap))
	await wait_physics_frames(50)
	assert_eq(player.health.current, player.health.max_health)
	assert_lt(ally.health.current, ally.health.max_health)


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
	assert_eq(boss.recovery_fraction(), 0.0, "the wave outlasts the bonus")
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


func test_crossing_behind_the_harpoon_tip_is_safe() -> void:
	var player := _player()
	var boss := _boss("hookjaw")
	var skill := _pattern(boss)
	await wait_physics_frames(115)
	assert_eq(skill._step, ArenaSkill.Step.LOCK)
	player.go_underground()
	while skill._step == ArenaSkill.Step.LOCK:
		await wait_physics_frames(1)
	await wait_physics_frames(8)
	assert_eq(skill._step, ArenaSkill.Step.FIRE)
	player.come_up()
	await wait_physics_frames(3)
	assert_eq(player.health.current, player.health.max_health)


func test_a_diagonal_sidestep_counts_where_the_tip_passed() -> void:
	var skill := _pattern(_boss("hookjaw"))
	skill._way = Vector2.RIGHT
	skill._previous_tip = 2.0
	skill._tip = 2.6
	# Both cross the half-unit edge during the step. The tip passes first.
	assert_true(skill._tip_hits(Vector2(2.1, 0.48), Vector2(2.14, 0.52)))
	assert_false(skill._tip_hits(Vector2(2.1, 0.52), Vector2(2.14, 0.48)))
	assert_false(skill._tip_hits(Vector2(1.95, 0.1), Vector2(1.98, 0.1)))


func test_the_claw_lands_at_release_and_stops_hurting_afterwards() -> void:
	var player := _player()
	var boss := _boss("mooring_crab")
	var skill := _pattern(boss)
	await wait_physics_frames(90)
	assert_eq(skill._step, ArenaSkill.Step.LOCK)
	var behind := boss.global_position - ArenaSkill._world(skill._way)
	player.global_position = behind
	while skill._step == ArenaSkill.Step.LOCK:
		await wait_physics_frames(1)
	assert_eq(player.health.current, player.health.max_health - 38.0)
	await wait_physics_frames(8)
	assert_eq(player.health.current, player.health.max_health - 38.0)


func test_floodgate_never_strikes_during_a_wave_even_on_overprint() -> void:
	var player := _player()
	player.health.immortal = true
	var boss := _boss("mooring_crab", 1.2, 1.35)
	var skill := _pattern(boss)
	skill.floodgate = true
	boss.health.damage(boss.health.max_health * 0.7)
	var overlaps := 0
	var waves := 0
	for frame in 900:
		await wait_physics_frames(1)
		if not skill._waves.is_empty():
			waves += 1
			if skill._extra_age < skill._extra.opens and skill._extra_age >= skill._extra.lanes[0].at:
				overlaps += 1
	assert_gt(waves, 60)
	assert_eq(overlaps, 0)


# Sweep a fox-sized body straight to the moving gap, including the arena props
# and walls. Allow a short reaction, with neither Burrow nor a movement upgrade.
func _can_walk_to_gap(world: World3D, wave: ArenaWave, start: Vector2, factor: float) -> bool:
	var body := SphereShape3D.new()
	body.radius = 0.25
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = Hurtbox.WORLD
	query.shape = body
	query.transform.origin = ArenaSkill._world(start) + Vector3.UP * 0.3
	wave.advance(wave.warning)
	# All of the first front hits together at release, including a fox standing just
	# clear of the red disc. The following steps only sweep new ground at the rim.
	var crossing := wave.core + 0.05
	while wave.radius <= start.distance_to(wave.centre) + 2.0:
		var reach := 4.0 * (wave.age / factor - 0.18)
		for i in range(-18, 19):
			var way := Vector2.from_angle(wave.gap + wave.half_gap * i / 20.0)
			var point := wave.centre + way * crossing
			if point.distance_to(start) > reach:
				continue
			query.motion = ArenaSkill._world(point - start)
			if world.direct_space_state.cast_motion(query)[0] >= 1.0:
				return true
		if crossing >= wave.radius + ArenaWave.THICKNESS * 0.5:
			wave.advance(factor / 60.0)
		crossing = wave.radius + ArenaWave.THICKNESS * 0.5
	return false


func test_waves_leave_a_walkable_gap_on_both_sides_of_the_room() -> void:
	var room := (load("res://scenes/campaign/floodgate.tscn") as PackedScene).instantiate() as Node3D
	add_child_autofree(room)
	await wait_physics_frames(5)
	var world := room.get_world_3d()
	var starts: Array[Vector2] = []
	for x: float in [1.75, 2.5, 3.25, 4.5, 7.5, 10.5, 11.75, 12.5, 13.25]:
		for z: float in [2.4, 3.5, 4.5, 8.0, 10.0, 11.3, 12.5, 15.5]:
			if LandingSpot.on_floor(world, Vector3(x, 0, z)):
				starts.append(Vector2(x, z))
	assert_gt(starts.size(), 40)
	for phase: int in [0, 1, 2, 3]:
		for side: float in [-1.0, 1.0]:
			for centre: Vector2 in [Vector2(7.5, 9.0), Vector2(3.8, 3), Vector2(11.2, 15)]:
				for start in starts:
					if start.distance_to(centre) < 0.75:
						continue # inside the Boss
					var wave := ArenaWave.new(centre, start, Vector2.ZERO, phase, side, phase == 3)
					if not _can_walk_to_gap(world, wave, start, 1.0 if phase == 0 else 1.2):
						fail_test("No crossing from %s with Boss at %s, phase %d" % [start, centre, phase])


func test_binder_cuts_off_a_retreat_and_leaves_the_spent_lanes_clear() -> void:
	var start := ArenaFolds.FLOOR.get_center()
	for mirrored: bool in [true, false]:
		for direction: Vector2 in [Vector2(1, 1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1)]:
			var folds := ArenaFolds.new()
			folds.mark(start, mirrored, true, direction.normalized() * 4.0)
			var retreat := start + direction * 4.0
			for i in 2:
				var early := folds.lanes[i]
				var late := folds.lanes[i + 2]
				assert_eq(early.row, late.row)
				assert_ne(early.row, folds.lanes[i + 1].row)
				assert_false(folds.hits(1, retreat, early.at))
				assert_true(folds.hits(1, retreat, late.at))
				assert_false(folds.hits(2, start, late.at))


func test_binder_at_a_wall_keeps_a_walkable_way_back() -> void:
	for mirrored: bool in [true, false]:
		for corner: Vector2 in [Vector2(1.5, 1.5), Vector2(13.5, 16.5)]:
			var folds := ArenaFolds.new()
			var inward := (ArenaFolds.FLOOR.get_center() - corner).sign()
			folds.mark(corner, mirrored, true, -inward * 2.0)
			# From the corner, walk diagonally two units on each axis. Step back
			# through the first lane when it clears, then through the second.
			var out := corner + inward * 2.0
			for i in 2:
				var early := folds.lanes[i]
				var late := folds.lanes[i + 2]
				assert_false(folds.hits(1, out, early.at))
				assert_true(folds.hits(2, out, late.at))
				assert_false(folds.hits(1, corner, late.at))


func test_last_press_numbers_stay_apart_in_both_directions() -> void:
	var marks := ArenaMarks.new()
	add_child_autofree(marks)
	for mirrored: bool in [true, false]:
		var folds := ArenaFolds.new()
		folds.press(Vector2.ZERO, mirrored, 3)
		for i in folds.lanes.size():
			marks.clear()
			folds.draw(marks, folds.lanes[i].at - 0.15)
			marks.finish()
			assert_eq(marks._used, 4 if i < 5 else 2)
			for j in marks._used:
				var label := marks._labels[j]
				assert_eq(label.text, str(i + (3 if j < marks._used - 2 else 2)))
				for k in j:
					assert_gt(label.position.distance_to(marks._labels[k].position), 1.25)
