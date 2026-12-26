extends GutTest
## Floating numbers (see GLOSSARY.md): what a Hit and healing show over a Character.

const Fixture := preload("res://tests/fixture.gd")

var player: Player
var zombie: Enemy


func before_each() -> void:
	player = Fixture.player(self)
	zombie = Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)


func after_each() -> void:
	for number in _numbers():
		number.free()


func _numbers() -> Array[FloatingNumber]:
	var all: Array[FloatingNumber] = []
	for number: FloatingNumber in get_tree().get_nodes_in_group(FloatingNumber.GROUP):
		if not number.is_queued_for_deletion():
			all.append(number)
	return all


func _hit(on: Character, damage: float, feedback: HitFeedback = null) -> void:
	var skill := player.get_node("Skills/CarrotThrow") as Skill
	skill.damage = damage
	Hit.new(skill.snapshot([]), null, false, 0, feedback).land({on.hurtbox: Vector3.RIGHT})


func test_a_hit_shows_its_damage_and_the_number_goes() -> void:
	_hit(zombie, 15.0)
	assert_eq(_numbers().size(), 1)
	assert_eq(_numbers()[0].text, "15")
	await wait_seconds(1.0)
	assert_eq(_numbers().size(), 0)


func test_quick_hits_add_up_and_slow_ones_do_not() -> void:
	zombie.health.max_health = 1000.0
	zombie.health.restore()
	_hit(zombie, 15.0)
	_hit(zombie, 30.0)
	assert_eq(_numbers().size(), 1)
	assert_eq(_numbers()[0].text, "45")
	await wait_seconds(FloatingNumber.FRESH_TIME + 0.1)
	_hit(zombie, 5.0)
	assert_eq(_numbers().map(func(number: FloatingNumber) -> String: return number.text), ["5", "45"], "the newest first")
	await wait_seconds(1.0)
	_hit(zombie, 5.0) # after the ones before it are freed
	assert_eq(_numbers().size(), 1)


func test_a_kill_shows_the_whole_hit() -> void:
	_hit(zombie, 5000.0)
	assert_true(zombie.health.is_dead())
	assert_eq(_numbers()[0].text, "5000")


func test_a_hit_with_no_damage_and_a_health_cost_show_none() -> void:
	_hit(zombie, 0.0)
	player.health.damage(10.0)
	assert_eq(_numbers().size(), 0)


func test_healing_shows_what_it_really_gave() -> void:
	player.health.heal(5.0)
	assert_eq(_numbers().size(), 0, "full Health")
	player.health.damage(3.0)
	player.health.heal(5.0)
	assert_eq(_numbers()[0].text, "+3")
	assert_eq(_numbers()[0].modulate, FloatingNumbers.HEALING)


func test_the_players_own_damage_looks_different() -> void:
	_hit(player, 10.0)
	_hit(zombie, 10.0)
	assert_ne(_numbers()[0].modulate, _numbers()[1].modulate)


func test_a_super_carrots_hit_stands_out_once() -> void:
	var heavy: HitFeedback = load("res://skills/carrot_throw/super_hit_feedback.tres")
	_hit(zombie, 10.0, heavy)
	var size := _numbers()[0].pixel_size
	assert_eq(_numbers()[0].modulate, FloatingNumbers.BIG)
	_hit(zombie, 10.0, heavy)
	assert_eq(_numbers()[0].pixel_size, size, "added to, it grows no more")
	await wait_seconds(1.0) # its hitstop ends


func _camera() -> Camera3D:
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 10.0, 10.0)
	camera.rotation.x = -PI / 4.0
	add_child_autofree(camera)
	camera.make_current()
	return camera


func _show(amount: float, at: Vector3) -> FloatingNumber:
	var number: FloatingNumber = FloatingNumbers.NUMBER.instantiate()
	add_child(number)
	number.show_amount(amount, at)
	return number


# Only for the number placed last: two that touch in one view can overlap by a rounding error in the next.
func _assert_clear(number: FloatingNumber, camera: Camera3D, message := "") -> void:
	var rect := number.screen_rect(number._rest, camera)
	for other in _numbers():
		if other != number:
			assert_false(other.screen_rect(other._rest, camera).intersects(rect), message)


func test_numbers_never_lie_over_each_other() -> void:
	var camera := _camera()
	for i in 6:
		_assert_clear(_show(30.0, Vector3(i * 0.05, 1.0, 0.0)), camera)
	assert_eq(_numbers().size(), 6)


func test_numbers_keep_apart_when_the_view_changes() -> void:
	var camera := _camera()
	camera.set_orthogonal(6.0, 2.0, 38.0) # as in the game
	var changes: Dictionary[String, Callable] = {
		"moved": func() -> void: camera.position.x += 5.0,
		"shaken": func() -> void: camera.h_offset = 5.0,
		"shows more": func() -> void: camera.size = 12.0,
		"turned": func() -> void: camera.rotate_y(0.5),
		"in perspective": func() -> void: camera.set_perspective(60.0, 2.0, 38.0),
	}
	for change in changes:
		_show(30.0, Vector3(0.0, 1.0, 0.0))
		_show(30.0, Vector3(0.0, 1.0, 0.0)) # its place is found beside the first one's rectangle
		changes[change].call()
		_assert_clear(_show(30.0, Vector3(0.0, 1.0, 0.0)), camera, change)
		assert_eq(_numbers().size(), 3)
		for number in _numbers():
			number.free()


func test_a_number_that_grew_keeps_its_new_width_free() -> void:
	var camera := _camera()
	var grows := _show(5.0, Vector3(0.0, 1.0, 0.0))
	_show(5.0, Vector3(0.0, 9.0, 0.0)) # far off: it only asks where the first one is
	grows.show_amount(4000000.0, Vector3(0.0, 1.0, 0.0))
	_assert_clear(_show(5.0, Vector3(1.0, 1.0, 0.0)), camera) # clear of the 5, not of the 4000005


func test_a_number_behind_the_camera_takes_no_place() -> void:
	var camera := _camera()
	camera.set_orthogonal(6.0, 2.0, 38.0)
	var at := Vector3(0.0, 1.0, 0.0)
	_show(30.0, at + camera.global_basis.z * 40.0)
	assert_eq(_show(30.0, at)._rest, at)
