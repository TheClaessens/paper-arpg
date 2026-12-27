extends GutTest

const Fixture := preload("res://tests/fixture.gd")
const ARENA := preload("res://scenes/campaign/arena.tscn")


func test_the_press_reverses_only_the_rows_at_a_trapped_wall() -> void:
	for phase in range(1, 4):
		for mirrored: bool in [false, true]:
			var centre := ArenaFolds.FLOOR.get_center()
			var wall := Vector2(centre.x, 16.4 if mirrored else 1.6)
			var near := ArenaFolds.new()
			var normal := ArenaFolds.new()
			var far := ArenaFolds.new()
			near.press(wall, mirrored, phase)
			normal.press(centre, mirrored, phase)
			far.press(centre * 2.0 - wall, mirrored, phase)
			assert_eq(near.field, normal.field)
			assert_eq(near.lanes.size(), normal.lanes.size())
			assert_eq(near.opens, normal.opens)
			assert_eq(near.rest, normal.rest)
			for i in near.lanes.size():
				var lane := near.lanes[i]
				var other := normal.lanes[i]
				assert_eq(far.lanes[i].rect, other.rect)
				assert_eq(lane.at, other.at)
				assert_eq(lane.row, other.row)
				if lane.row:
					assert_almost_eq(lane.rect.position.y, centre.y * 2 - other.rect.end.y, 0.001)
				else:
					assert_eq(lane.rect, other.rect)


func test_the_fox_can_walk_from_every_corner_through_every_press() -> void:
	add_child_autofree(ARENA.instantiate())
	var player := Fixture.player(self)
	await wait_physics_frames(3)
	for phase in range(1, 4):
		for mirrored: bool in [false, true]:
			for speed: float in [1.0, 1.2]:
				for south: bool in [false, true]:
					_walk_press(player, phase, mirrored, speed, 1.6, south)
					_walk_press(player, phase, mirrored, speed, 13.4, south)


# Leave the corner around the pillar, wait just outside the middle row, then cross it
# once spent. In the final phase move into the first spent column too. No Burrow or Gear.
func _walk_press(player: Player, phase: int, mirrored: bool, speed: float, x: float, south: bool) -> void:
	var start := Vector2(x, 2.4)
	var turn := Vector2(3.2 if x < 7.5 else 11.8, 2.6)
	var wait_at := Vector2(6.85, 7.45 if phase == 3 else 7.25)
	if phase == 1:
		wait_at = Vector2(5.0 if x < 7.5 else 10.0, 6.05)
	if phase == 3 and x > 7.5:
		wait_at.x = 9.35
	var opposite := ArenaFolds.FLOOR.get_center() * 2.0
	if mirrored:
		start.x = opposite.x - start.x
		turn.x = opposite.x - turn.x
		wait_at.x = opposite.x - wait_at.x
	if south:
		start.y = opposite.y - start.y
		turn.y = opposite.y - turn.y
		wait_at.y = opposite.y - wait_at.y
	var folds := ArenaFolds.new()
	folds.press(start, mirrored, phase)
	var middle := folds.lanes[1 if phase == 2 else 2]
	player.global_position = ArenaSkill._world(start)
	player.velocity = Vector3.ZERO
	var turned := false
	for frame in ceili(folds.opens * 60 / speed):
		var age := frame * speed / 60.0
		var point := ArenaSkill._flat(player.global_position)
		if folds.hits(1, point, age):
			fail_test("Hit at %s after %.2f from %s in phase %d at x%.1f" % [point, age, start, phase, speed])
			return
		if frame < 11:
			continue # 0.18 s to react
		if point.distance_to(turn) < 0.1:
			turned = true
		var goal := wait_at if turned else turn
		if age >= middle.at + ArenaFolds.STRIKE:
			goal.y += -0.7 if south else 0.7
		if phase == 3 and age >= folds.lanes[3 if x < 7.5 else 1].at + ArenaFolds.STRIKE:
			goal.x += -0.7 if mirrored else 0.7
		_walk(player, goal)
	pass_test("Walked out from %s in phase %d at x%.1f" % [start, phase, speed])


func _walk(player: Player, goal: Vector2) -> void:
	var point := ArenaSkill._flat(player.global_position)
	var direction := point.direction_to(goal) if point.distance_to(goal) > 0.1 else Vector2.ZERO
	player.velocity = player._movement.next_velocity(player.velocity, ArenaSkill._world(direction), 1.0 / 60)
	player.move_and_collide(player.velocity / 60)


func test_a_wall_does_not_hide_the_fox_or_block_a_return_through_a_spent_lane() -> void:
	add_child_autofree(ARENA.instantiate())
	var player := Fixture.player(self)
	await wait_physics_frames(3)
	var centre := ArenaFolds.FLOOR.get_center()
	for wall: Vector2 in [Vector2(7.5, 1.6), Vector2(7.5, 16.4), Vector2(1.6, 9.0), Vector2(13.4, 9.0)]:
		var inward := wall.direction_to(centre)
		for binder: bool in [false, true]:
			for speed: float in [1.0, 1.2]:
				var folds := ArenaFolds.new()
				folds.mark(wall, inward.x != 0.0, binder, Vector2.ZERO)
				assert_true(folds.hits(2, wall, folds.lanes[0].at), "Standing still takes a Hit")
				player.global_position = ArenaSkill._world(wall)
				player.velocity = Vector3.ZERO
				var step := wall + inward * 1.7
				if binder:
					step += inward.orthogonal() * 1.3
				for frame in range(11, ceili(folds.opens * 60 / speed)):
					var age := frame * speed / 60.0
					var point := ArenaSkill._flat(player.global_position)
					if folds.hits(1, point, age):
						fail_test("Hit at %s from %s after %.2f (Binder %s)" % [point, wall, age, binder])
						return
					var last := folds.lanes[1 if binder else 0]
					_walk(player, wall if age >= last.at + ArenaFolds.STRIKE else step)


func test_binder_numbers_stay_apart_at_the_corners() -> void:
	var marks := ArenaMarks.new()
	add_child_autofree(marks)
	for mirrored: bool in [false, true]:
		for start: Vector2 in [Vector2(1.6, 16.4), Vector2(13.4, 1.6)]:
			var folds := ArenaFolds.new()
			folds.mark(start, mirrored, true, Vector2.ZERO)
			marks.clear()
			folds.draw(marks, 0.0)
			marks.finish()
			assert_eq(marks._used, 4)
			for i in marks._used:
				var label := marks._labels[i]
				var lane := folds.lanes[int(label.text) - 1]
				assert_true(lane.rect.has_point(ArenaSkill._flat(label.position)))
				for j in i:
					assert_gt(label.position.distance_to(marks._labels[j].position), 1.25)
