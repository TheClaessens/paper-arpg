extends GutTest
## An Enemy made tougher than its kind (Enemy.make_tougher()): in a Dungeon at a greater Depth, for one.

const ZombieScene := preload("res://characters/enemy/zombie.tscn")


func _zombie(health := 1.0, damage := 1.0, speed := 1.0) -> Enemy:
	var zombie: Enemy = ZombieScene.instantiate()
	zombie.make_tougher(health, damage, speed)
	return add_child_autofree(zombie)


func _damage(zombie: Enemy) -> float:
	return zombie.skills[0].snapshot(zombie.activation_modifiers()).number(Skill.DAMAGE)


func test_it_has_more_health_damage_and_speed() -> void:
	var usual := _zombie()
	var tough := _zombie(3.0, 1.5, 1.2)
	assert_almost_eq(tough.health.max_health, usual.health.max_health * 3.0, 0.001)
	assert_eq(tough.health.current, tough.health.max_health, "and starts at full Health")
	assert_almost_eq(_damage(tough), _damage(usual) * 1.5, 0.001)
	assert_almost_eq((tough.get_node("Movement") as Movement).speed, (usual.get_node("Movement") as Movement).speed * 1.2, 0.001)


func test_only_that_one_is_tougher() -> void:
	_zombie(3.0, 1.5)
	var usual := _zombie()
	assert_eq(usual.health.max_health, 50.0)
	assert_eq(_damage(usual), 10.0)


func test_made_tougher_twice_the_factors_multiply() -> void:
	var zombie: Enemy = ZombieScene.instantiate()
	zombie.make_tougher(2.0, 1.5)
	zombie.make_tougher(3.0, 2.0)
	add_child_autofree(zombie)
	assert_almost_eq(zombie.health.max_health, 300.0, 0.001)
	assert_almost_eq(_damage(zombie), 30.0, 0.001)
