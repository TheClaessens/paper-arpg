extends GutTest
## The reach rule: a Chase stops within `reach_distance` of its target and walks again only past
## `resume_distance`, so a small step by the target doesn't flick it between walking and standing.

var chase: Chase


func before_each() -> void:
	chase = autofree(Chase.new())
	chase.reach_distance = 1.0
	chase.resume_distance = 1.3


func test_keeps_chasing_outside_reach() -> void:
	assert_true(chase.should_chase(true, 1.1))


func test_stops_within_reach() -> void:
	assert_false(chase.should_chase(true, 0.9))


func test_stays_stopped_until_past_resume() -> void:
	assert_false(chase.should_chase(false, 1.2))


func test_chases_again_past_resume() -> void:
	assert_true(chase.should_chase(false, 1.4))


# A new path only once the target has moved REPATH_DISTANCE from where the path leads, and always
# when there is no path yet, wherever the target stands.

func test_searches_a_path_when_it_has_none() -> void:
	assert_true(Chase.should_repath(Vector3.INF, Vector3.ZERO))


func test_keeps_its_path_while_the_target_moves_a_little() -> void:
	assert_false(Chase.should_repath(Vector3.ZERO, Vector3(0.2, 0.0, 0.0)))


func test_searches_again_once_the_target_moves_far_enough() -> void:
	assert_true(Chase.should_repath(Vector3.ZERO, Vector3(0.3, 0.0, 0.0)))


# Standing: no path search, and it holds its ground against Characters still chasing.

func test_stands_with_no_target() -> void:
	chase.avoidance_priority = 0.5
	assert_eq(chase.direction(Vector3.ZERO, Vector3.INF), Vector3.ZERO)
	assert_eq(chase.avoidance_priority, 1.0)


func test_stands_within_reach() -> void:
	chase.avoidance_priority = 0.5
	assert_eq(chase.direction(Vector3.ZERO, Vector3(0.5, 0.0, 0.0)), Vector3.ZERO)
	assert_eq(chase.avoidance_priority, 1.0)
