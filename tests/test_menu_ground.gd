extends GutTest
## The Menu ground's dots: their corners, which its picture hangs on, and when it is drawn.


func _ground(size: Vector2) -> MenuGround:
	var ground := MenuGround.new()
	ground.size = size
	add_child_autofree(ground)
	return ground


func test_a_row_has_a_round_dot_every_24_units_up_to_the_width() -> void:
	var row := MenuGround._row_of_dots(61.0)
	assert_eq(row.size(), 3 * 64, "dots at 12, 36 and 60, each with the 64 corners of draw_circle()")
	for index in row.size():
		var dot := index / 64
		var expected := Vector2(12 + 24 * dot, 0) + Vector2.from_angle(index % 64 * TAU / 64) * 1.2
		assert_almost_eq(row[index], expected, Vector2.ONE * 0.00001)
	assert_eq(MenuGround._row_of_dots(60.0).size(), 2 * 64, "no dot with its centre on the edge")


func test_a_ground_too_narrow_for_a_dot_draws_without_an_error() -> void:
	var ground := _ground(Vector2(10, 648))
	watch_signals(ground)
	ground.queue_redraw()
	await wait_process_frames(2)
	assert_signal_emitted(ground, "draw")
	assert_engine_error_count(0)


func test_it_is_drawn_anew_when_its_size_changes_and_not_while_it_stays() -> void:
	var ground := _ground(Vector2(1152, 648))
	await wait_process_frames(2)
	watch_signals(ground)
	await wait_process_frames(3)
	assert_signal_emit_count(ground, "draw", 0)
	ground.size = Vector2(1408, 648)
	await wait_process_frames(2)
	assert_signal_emit_count(ground, "draw", 1)
