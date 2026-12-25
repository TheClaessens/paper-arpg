extends GutTest
## Return to sender (.scratch/gear-and-loot/spec.md): with it on, what each Skill sends out comes back once,
## at half strength, and what came back doesn't come back again.

const Fixture := preload("res://tests/fixture.gd")

var player: Player


func before_each() -> void:
	Appearance.forget_session()
	player = Fixture.player(self)
	var tail := player.appearance.body.piece_called(&"sender")
	player.satchel.gain(tail)
	player.satchel.wear(tail)


func after_each() -> void:
	Fixture.free_thrown(self)
	for kind: String in ["Patch", "Rain", "Ally", "Sprite3D", "Splash"]:
		for left in find_children("*", kind, false, false):
			left.free()


func after_all() -> void:
	Appearance.forget_session()


func _use(title: String, aim: Vector3) -> Skill:
	var skill := Fixture.skill_titled(player, title)
	assert_true(skill.try_activate(aim, player.activation_modifiers()), title)
	return skill


func _of(kind: String) -> Array[Node]:
	return find_children("*", kind, false, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())


func test_an_echo_is_half_and_doesnt_echo() -> void:
	var made := Fixture.skill_titled(player, "Carrot Throw").snapshot(player.activation_modifiers())
	assert_true(made.comes_back())
	assert_false(made.echo().comes_back())
	assert_eq(made.echo().number(Skill.DAMAGE), made.number(Skill.DAMAGE) / 2.0)
	assert_eq(made.echo([Skill.RANGE]).number(Skill.RANGE), made.number(Skill.RANGE) / 2.0)


func test_a_thrown_carrot_hits_again_on_its_way_home_and_is_gone() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	zombie.health.set_most(1000.0)
	var whole := zombie.health.current
	await wait_physics_frames(2)
	_use("Carrot Throw", Vector3.RIGHT)
	await wait_physics_frames(25)
	await wait_physics_frames(60)
	assert_eq(zombie.health.current, whole - 15.0 - 7.5)
	assert_eq(_of("Projectile").size(), 0)


func test_a_carrot_that_missed_comes_back_too() -> void:
	_use("Carrot Throw", Vector3.RIGHT)
	await wait_physics_frames(48) # it has flown its Range
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	var whole := zombie.health.current
	await wait_physics_frames(60)
	assert_eq(zombie.health.current, whole - 7.5, "through whoever is on the way")


func test_the_rain_falls_once_more() -> void:
	_use("Carrot Rain", Vector3(3.0, 0.0, 0.0))
	var first := _of("Rain")[0] as Rain
	first.lasts = 0.1
	await wait_physics_frames(40)
	var again := _of("Rain")
	assert_eq(again.size(), 1)
	assert_ne(again[0], first)
	(again[0] as Rain).lasts = 0.1
	await wait_physics_frames(40)
	assert_eq(_of("Rain").size(), 0, "and not again")


func test_a_patch_grows_back_for_half_as_long_and_a_new_one_ends_it() -> void:
	var skill := _use("Carrot Patch", Vector3(3.0, 0.0, 0.0))
	var first := _of("Patch")[0] as Patch
	first._left = 0.01
	await wait_physics_frames(3)
	var there := _of("Patch").filter(func(patch: Patch) -> bool: return patch.is_physics_processing())
	assert_eq(there.size(), 1)
	assert_almost_eq((there[0] as Patch)._left, 4.0, 0.2)
	skill.cooldown_left = 0.0
	_use("Carrot Patch", Vector3(3.0, 0.0, 0.0))
	assert_false((there[0] as Patch).is_physics_processing(), "one at a time")


func test_a_sprout_grows_back_where_it_died() -> void:
	_use("Sprout", Vector3(3.0, 0.0, 0.0))
	var first := _of("Ally")[0] as Ally
	var most := first.health.max_health
	await wait_physics_frames(30)
	first.wither()
	first.sunk.emit()
	var again := _of("Ally").filter(func(ally: Ally) -> bool: return not ally.health.is_dead())
	assert_eq(again.size(), 1)
	assert_eq((again[0] as Ally).health.max_health, most / 2.0)
	await wait_physics_frames(30)
	(again[0] as Ally).wither()
	(again[0] as Ally).sunk.emit()
	assert_eq(_of("Ally").filter(func(ally: Ally) -> bool: return not ally.health.is_dead()).size(), 0)


func test_burrow_goes_once_more_before_its_cooldown() -> void:
	var burrow := _use("Burrow", Vector3.RIGHT)
	await wait_physics_frames(70)
	assert_true(burrow.is_ready(), "once more")
	_use("Burrow", Vector3.LEFT)
	await wait_physics_frames(70)
	assert_false(burrow.is_ready(), "then its Cooldown")


# A lid stops it once: it doesn't get behind it as it turns, nor bump into it again on the way.
func test_a_guard_stops_a_carrot_on_its_way_back_too() -> void:
	var hare: Enemy = add_child_autofree((load("res://characters/enemy/lid_hare.tscn") as PackedScene).instantiate())
	hare.global_position = Vector3(3.0, 0.0, 0.0)
	hare.set_physics_process(false)
	hare.hurtbox.guard.is_up = true
	hare.hurtbox.guard.held = Vector3.LEFT
	watch_signals(hare.hurtbox.guard)
	await wait_physics_frames(2)
	_use("Carrot Throw", Vector3.RIGHT)
	await wait_physics_frames(90)
	assert_eq(hare.health.current, hare.health.max_health)
	assert_signal_emit_count(hare.hurtbox.guard, "blocked", 1)
	assert_eq(_of("Projectile").size(), 0)
