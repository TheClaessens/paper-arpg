extends GutTest
## Nova: a Burst around its Character, in its Skill colour, the size of its Burst radius. It
## lands 12 Damage on every Enemy within 3.5 and in sight, pushes each 2 away and staggers it for
## 0.5 s. A Modifier that widens Bursts widens it, and nothing it kills bursts. Shove pushes 5 away
## with no Damage, and a Hit without Damage doesn't flash. Finisher: a Nova kill halves Spells'
## Cooldown for 3 s, so the next Fireball comes back in half the time.

const PlayerScene := preload("res://characters/player/player.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")
const BurstOnKill := preload("res://skills/modifiers/placeholder_burst_on_kill.tres")

var player: Player
var nova: Nova
var hits: Dictionary[Hurtbox, int] = {} # how many times a Hit landed on each Hurtbox
var rings: Array[Burst] = [] # every ring a Burst put in the test's node, as each enters


func before_all() -> void:
	child_entered_tree.connect(func(node: Node) -> void:
		if node is Burst:
			rings.append(node as Burst))


func before_each() -> void:
	hits.clear()
	rings.clear()
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on
	nova = player.get_node("Skills/Nova")


func after_each() -> void:
	Engine.time_scale = 1.0 # a Burst's impact freezes the world
	for ring in find_children("*", "Burst", false, false):
		ring.free() # the fade stops while the world is frozen


## A zombie at `x`, `z`. A Hit landing on it is counted in `hits`.
func _zombie_at(x: float, z := 0.0) -> Enemy:
	var zombie: Enemy = ZombieScene.instantiate()
	add_child_autofree(zombie)
	zombie.global_position = Vector3(x, 0.0, z)
	var hurtbox := zombie.hurtbox
	hurtbox.hit_taken.connect(func(_hit: Hit, _direction: Vector3) -> void: hits[hurtbox] = hits.get(hurtbox, 0) + 1)
	return zombie


## Opens Nova's Fork with a point granted for it and chooses its Branch `index`.
func _choose(index: int) -> void:
	player.build.points += 1
	assert_eq(player.build.raise_skill_level(nova).refusal, "")
	player.build.choose_branch(nova, 0, nova.forks[0].branches[index])


func _nova(modifiers: Array[Modifier] = []) -> void:
	assert_true(nova.try_activate(Vector3.FORWARD, player.activation_modifiers() + modifiers))


func test_it_lands_on_every_enemy_within_its_burst_radius_once() -> void:
	var near := _zombie_at(2.0)
	var edge := _zombie_at(0.0, 3.4)
	var far := _zombie_at(-5.0)
	await wait_physics_frames(2)
	_nova()
	assert_eq((hits.get(near.hurtbox, 0) as int), 1)
	assert_eq((hits.get(edge.hurtbox, 0) as int), 1)
	assert_false(far.hurtbox in hits, "out of its 3.5")
	assert_eq(near.health.current, near.health.max_health - 12.0)


func test_its_ring_is_novas_blue_and_its_burst_radius_wide() -> void:
	_nova()
	assert_eq(rings.size(), 1, "one Burst")
	var ring := rings[0]
	assert_almost_eq(ring.scale.x, 3.5, 0.001, "the 2×2 plane scaled to the radius")
	var blue := ThemeDB.get_project_theme().get_color(&"nova", &"SkillColour")
	assert_eq((ring.material_override as ShaderMaterial).get_shader_parameter(&"color") as Color, blue)


func test_it_reaches_only_what_is_in_sight() -> void:
	var behind := _zombie_at(3.0)
	var wall := StaticBody3D.new() # on the world layer, as walls are
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	add_child_autofree(wall)
	wall.global_position = Vector3(1.5, 0.5, 0.0)
	await wait_physics_frames(2)
	_nova()
	assert_false(behind.hurtbox in hits)


func test_a_modifier_that_widens_bursts_widens_it() -> void:
	var far := _zombie_at(5.0)
	await wait_physics_frames(2)
	var wider := Modifier.new()
	var change := NumberChange.new()
	change.number = Skill.BURST_RADIUS
	change.kind = NumberChange.Kind.MORE
	change.amount = 100.0
	wider.number_changes = [change]
	_nova([wider])
	assert_true(far.hurtbox in hits, "7 wide now")


func test_nothing_it_kills_bursts() -> void:
	var weak := _zombie_at(2.0)
	weak.health.current = 1.0
	var beyond := _zombie_at(5.0) # past Nova's 3.5, inside a kill Burst's 3.5 from the weak one
	await wait_physics_frames(2)
	_nova([BurstOnKill])
	assert_true(weak.health.is_dead())
	assert_false(beyond.hurtbox in hits, "the kill didn't burst")
	assert_eq(rings.size(), 1)


func test_it_throws_enemies_back_and_staggers_them_long_enough_to_throw() -> void:
	var zombie := _zombie_at(1.5)
	await wait_physics_frames(2)
	_nova()
	await wait_seconds(0.25)
	assert_true((zombie.get_node("Stagger") as Stagger).is_active(), "still staggered a quarter second on")
	await wait_seconds(0.35)
	assert_gt(zombie.global_position.x, 3.2, "pushed about 2 further away")


func test_shove_pushes_further_with_no_damage_and_no_flash() -> void:
	_choose(0)
	var zombie := _zombie_at(1.5)
	await wait_physics_frames(2)
	_nova()
	assert_eq((hits.get(zombie.hurtbox, 0) as int), 1, "it still lands")
	assert_eq(zombie.health.current, zombie.health.max_health, "no Damage")
	assert_eq(zombie.standee.get(&"_flash_left") as float, 0.0, "no flash of a wound")
	assert_true((zombie.get_node("Stagger") as Stagger).is_active(), "staggered")
	await wait_seconds(0.6)
	assert_gt(zombie.global_position.x, 5.5, "pushed 5 away")


func test_finisher_a_nova_kill_brings_the_next_fireball_back_in_half_the_time() -> void:
	_choose(1)
	var weak := _zombie_at(2.0)
	weak.health.current = 1.0
	await wait_physics_frames(2)
	_nova()
	assert_true(weak.health.is_dead())
	var fireball: Skill = player.get_node("Skills/Fireball")
	assert_true(fireball.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	assert_almost_eq(fireball.cooldown_left, fireball.cooldown / 2.0, 0.001)
	for ball in find_children("*", "Projectile", false, false):
		ball.free()


func test_finishers_gift_is_less_so_it_never_adds_up_with_a_reduced_cooldown() -> void:
	var gift := nova.forks[0].branches[1].modifier.triggers[0].give
	var fireball: Skill = player.get_node("Skills/Fireball")
	var reduced := preload("res://skills/modifiers/spell_cooldown.tres") # Spells have 50% reduced cooldown
	assert_almost_eq(fireball.number(Skill.COOLDOWN, [reduced, gift]), fireball.cooldown * 0.25, 0.001,
			"50% reduced, then 50% less: a quarter, not 0")


func test_finisher_gives_nothing_without_a_kill() -> void:
	_choose(1)
	_zombie_at(2.0)
	await wait_physics_frames(2)
	_nova()
	assert_true(player.timed.is_empty())
