extends GutTest
## A Wind-up counts down once: advance() answers true on the call that runs it out and never again;
## cancel() ends it with nothing answered; a frozen frame changes nothing.

var wind_up: WindUp


func before_each() -> void:
	wind_up = autofree(WindUp.new())
	wind_up.seconds = 0.5


func test_it_is_active_after_start() -> void:
	assert_false(wind_up.is_active(), "not before start()")
	wind_up.start(Vector3.RIGHT)
	assert_true(wind_up.is_active())
	assert_eq(wind_up.aim, Vector3.RIGHT, "the Aim fixed at the start")


func test_advance_answers_true_once_on_the_call_that_runs_it_out() -> void:
	wind_up.start(Vector3.RIGHT)
	assert_false(wind_up.advance(0.3), "not run out yet")
	assert_true(wind_up.is_active())
	assert_true(wind_up.advance(0.3), "runs out on this call")
	assert_false(wind_up.is_active())
	assert_false(wind_up.advance(0.3), "and never again")


func test_cancel_ends_it_without_advance_answering_true() -> void:
	wind_up.start(Vector3.RIGHT)
	wind_up.advance(0.3)
	wind_up.cancel()
	assert_false(wind_up.is_active())
	assert_false(wind_up.advance(0.3), "a cancelled Wind-up never runs out")


func test_a_frozen_frame_changes_nothing() -> void:
	wind_up.start(Vector3.RIGHT)
	for i in 10:
		assert_false(wind_up.advance(0.0))
	assert_true(wind_up.is_active(), "its clock is held")
	assert_true(wind_up.advance(0.5), "the whole Wind-up is still to go")


func test_progress_runs_from_0_to_1() -> void:
	wind_up.seconds = 0.5
	wind_up.start(Vector3.RIGHT)
	assert_eq(wind_up.progress(), 0.0)
	wind_up.advance(0.25)
	assert_almost_eq(wind_up.progress(), 0.5, 0.001)
	wind_up.advance(0.5)
	assert_eq(wind_up.progress(), 1.0)
