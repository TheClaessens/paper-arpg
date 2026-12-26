extends GutTest
## Plough, Burrow's second Node (.scratch/burrow/plough.md): it hits whoever it tunnels past and pushes
## them to the side. On a floor of its own, 20 by 20 around the origin.

const Fixture := preload("res://tests/fixture.gd")
const Floor := preload("res://tests/floor.gd")
const Carrot := preload("res://skills/carrot_throw/left_behind_carrot.tscn")
## Longer than a whole burrow, in physics frames.
const WHOLE := 90

var player: Player
var burrow: Burrow
var _floor: NavigationRegion3D


func before_each() -> void:
	_floor = await Floor.add(self, [Rect2(-10, -10, 20, 20)])
	player = Fixture.player(self)
	burrow = player.get_node("Skills/Burrow")


func after_each() -> void:
	await Floor.remove(self, _floor) # first: a Skill still under way leaves things while this waits
	for left in find_children("*", "DugEarth", false, false) + find_children("*", "CPUParticles3D", false, false) \
			+ find_children("*", "CarrotSmash", false, false):
		left.free()
	Fixture.free_thrown(self)


func _take(title: String) -> void:
	assert_true(Fixture.take(burrow, title))


## A standing Enemy at `x`, `z` with plenty of Health.
func _enemy(x: float, z: float) -> Enemy:
	var enemy := Fixture.zombie_at(self, Vector3(x, 0.0, z), true)
	enemy.health.max_health = 200.0
	enemy.health.restore()
	return enemy


## Burrows along `aim` and waits until it is up.
func _dig(aim: Vector3) -> void:
	await wait_physics_frames(2) # the physics world learns where everyone stands
	assert_true(burrow.try_activate(aim, player.activation_modifiers()))
	await wait_physics_frames(WHOLE)


func _lost(enemy: Enemy) -> float:
	return 200.0 - enemy.health.current


func test_it_hits_each_enemy_in_its_path_once() -> void:
	_take("Plough")
	var by_the_hole := _enemy(-0.8, 0.0)
	var left := _enemy(2.0, -0.5)
	var right := _enemy(4.0, 0.5)
	var past_the_end := _enemy(6.9, 0.0)
	var beside := _enemy(3.0, 2.5)
	await _dig(Vector3(6.0, 0.0, 0.0))
	for enemy: Enemy in [by_the_hole, left, right, past_the_end]:
		assert_eq(_lost(enemy), 15.0)
	assert_eq(_lost(beside), 0.0, "past its Path width")


func test_without_the_node_it_hits_nobody() -> void:
	var enemy := _enemy(3.0, 0.5)
	assert_eq(burrow.path_width(), 0.0)
	await _dig(Vector3(6.0, 0.0, 0.0))
	assert_eq(_lost(enemy), 0.0)


func test_it_pushes_each_to_its_own_side() -> void:
	_take("Plough")
	var pushed: Dictionary[Enemy, Vector3] = {}
	for z: float in [-0.5, 0.5]:
		var enemy := _enemy(3.0, z)
		enemy.hurtbox.hit_taken.connect(func(_hit: Hit, direction: Vector3) -> void: pushed[enemy] = direction)
	await _dig(Vector3(6.0, 0.0, 0.0))
	assert_eq(pushed.size(), 2)
	for enemy in pushed:
		assert_almost_eq(pushed[enemy], Vector3(0.0, 0.0, signf(enemy.global_position.z)), Vector3.ONE * 0.001)


func test_it_hits_them_as_it_passes() -> void:
	_take("Plough")
	var near := _enemy(1.5, 0.5)
	var far := _enemy(5.5, 0.7)
	await wait_physics_frames(2)
	burrow.try_activate(Vector3(6.0, 0.0, 0.0), player.activation_modifiers())
	while _lost(near) == 0.0 and player.is_underground:
		await wait_physics_frames(1)
	assert_eq(_lost(near), 15.0)
	assert_eq(_lost(far), 0.0, "not there yet")


func test_a_wall_protects_whoever_is_behind_it() -> void:
	_take("Plough")
	Fixture.wall_at(self, Vector3(3.0, 0.5, 0.6), Vector3(4.0, 1.0, 0.2))
	var behind := _enemy(3.0, 1.05)
	await _dig(Vector3(6.0, 0.0, 0.0))
	assert_eq(_lost(behind), 0.0)


func test_with_both_nodes_each_hit_deals_its_own_damage() -> void:
	_take("Plough")
	_take("Popping carrot")
	var carrot: LeftBehindCarrot = Carrot.instantiate()
	carrot.position = Vector3(5.0, 0.0, 0.0)
	add_child(carrot)
	var in_the_path := _enemy(1.5, 0.5)
	var by_the_carrot := _enemy(5.0, 1.8)
	await _dig(Vector3(5.0, 0.0, 0.0))
	assert_eq(_lost(in_the_path), 15.0)
	assert_eq(_lost(by_the_carrot), 60.0, "by the pop and by the carrot")


func test_a_modifier_of_damage_changes_both_hits() -> void:
	_take("Plough")
	_take("Popping carrot")
	var change := NumberChange.new()
	change.number = Skill.DAMAGE
	change.kind = NumberChange.Kind.INCREASED
	change.amount = 100.0
	var stronger := Modifier.new()
	stronger.number_changes = [change]
	var in_the_path := _enemy(3.0, 0.5)
	var where_it_comes_up := _enemy(6.0, 1.5)
	await wait_physics_frames(2)
	var modifiers := player.activation_modifiers()
	modifiers.append(stronger)
	assert_true(burrow.try_activate(Vector3(6.0, 0.0, 0.0), modifiers))
	await wait_physics_frames(WHOLE)
	assert_eq(_lost(in_the_path), 30.0)
	assert_eq(_lost(where_it_comes_up), 60.0)


func test_coming_up_early_hits_nobody_further_on() -> void:
	_take("Plough")
	var far := _enemy(5.5, 0.7)
	await wait_physics_frames(2)
	burrow.try_activate(Vector3(6.0, 0.0, 0.0), player.activation_modifiers())
	await wait_physics_frames(14) # it has begun to tunnel
	player.come_up()
	await wait_physics_frames(WHOLE)
	assert_eq(_lost(far), 0.0)


func test_the_aim_marker_shows_the_strip_only_with_the_node() -> void:
	var strip: MeshInstance3D = player.get_node("AimMarker/Strip")
	player.show_aim(burrow, Vector3(4.0, 0.0, 0.0), false)
	assert_false(strip.visible)
	_take("Plough")
	player.show_aim(burrow, Vector3(4.0, 0.0, 0.0), false)
	assert_true(strip.visible)
	assert_almost_eq(strip.position, Vector3(2.0, -0.01, 0.0), Vector3.ONE * 0.05)
	assert_almost_eq(strip.scale.z, 6.0, 0.05, "the path and its Path width past both ends")
	player.show_aim(player.get_node("Skills/CarrotThrow") as Skill, Vector3(4.0, 0.0, 0.0), false)
	assert_false(strip.visible)


func test_a_wall_it_tunnels_under_protects_whoever_stands_against_it() -> void:
	_take("Plough")
	Fixture.wall_at(self, Vector3(3.0, 0.5, 0.0), Vector3(3.0, 1.0, 0.4))
	var against := _enemy(3.0, 0.7)
	await _dig(Vector3(6.0, 0.0, 0.0))
	assert_gt(player.global_position.x, 5.0)
	assert_eq(_lost(against), 0.0)


func test_with_both_nodes_the_skill_page_names_the_numbers_of_each_hit() -> void:
	_take("Popping carrot")
	var plough := Fixture.node_titled(burrow, "Plough")
	assert_eq(burrow.shown_numbers([plough.modifiers[0]])[&"Burst Damage"], 30.0, "before it is taken")
	_take("Plough")
	var shown := burrow.shown_numbers()
	assert_eq(shown[&"Path Damage"], 15.0)
	assert_eq(shown[&"Burst Damage"], 30.0)
	assert_false(Skill.DAMAGE in shown)
