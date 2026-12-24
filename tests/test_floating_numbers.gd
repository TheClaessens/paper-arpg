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


func test_numbers_never_lie_over_each_other() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 10.0, 10.0)
	camera.rotation.x = -PI / 4.0
	add_child_autofree(camera)
	camera.make_current()
	for i in 6:
		var number: FloatingNumber = FloatingNumbers.NUMBER.instantiate()
		add_child(number)
		number.show_amount(30.0, Vector3(i * 0.05, 1.0, 0.0))
	var all := _numbers()
	for i in all.size():
		for k in i:
			assert_false(all[i].screen_rect(all[i]._rest, camera).intersects(all[k].screen_rect(all[k]._rest, camera)))
