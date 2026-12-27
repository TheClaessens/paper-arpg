extends GutTest
## A geared fox throws whenever it can. Every Boss must force it to move.

const Fixture := preload("res://tests/fixture.gd")
const FRONT := Vector3(0, 0, 5)
const LEFT := Vector3(-4, 0, 3)


func after_each() -> void:
	Appearance.forget_session()


func test_a_stationary_fox_loses_to_every_campaign_boss() -> void:
	await _fight("res://scenes/first_act/hedge_maze.tscn")
	await _fight("res://scenes/first_act/mill_pond.tscn", LEFT)
	await _fight("res://scenes/first_act/sorting_room.tscn")
	for act in range(2, 4):
		for encounter in 3:
			await _fight(Campaign.arena(act, encounter))


func test_the_fox_cannot_win_by_standing_behind_one_post() -> void:
	await _fight(Campaign.arena(2, 0), LEFT)


func test_a_stationary_fox_loses_on_every_map_and_seal() -> void:
	for place: int in MapRun.Place.values():
		for seal: int in MapRun.Seal.values():
			var run := MapRun.new(place, seal)
			if seal == MapRun.Seal.OVERPRINT and not run.is_floodgate():
				continue
			await _fight(run.arena(), FRONT, run)


func _fight(path: String, offset := FRONT, run: MapRun = null) -> void:
	Appearance.forget_session()
	var stage := Node3D.new()
	add_child(stage)
	var camera := Camera3D.new()
	camera.position = Vector3(15, 8, 15)
	camera.rotation.x = -0.75
	stage.add_child(camera)
	var arena := (load(path) as PackedScene).instantiate() as ActLevel
	var boss := arena.boss
	var fight := path.get_file()
	if run:
		run.prepare_boss(boss)
		fight += " " + MapRun.SEALS[run.seal]
	# Keep the arena, its obstacles and any Enemies the Boss calls into the fight.
	for group: Node in [arena.get_node(^"Enemies"), arena.get_node_or_null(^"Optional")]:
		if group:
			for enemy in group.get_children():
				if enemy != boss:
					enemy.free()
	var fox := Fixture.PlayerScene.instantiate() as Player
	fox.position = boss.position + offset
	stage.add_child(fox)
	fox.start_with([preload("res://skills/carrot_throw/carrot_throw.tscn")])
	var carrot := fox.skills[0]
	assert_true(Fixture.take(carrot, "Rapid carrots"))
	_wear(fox, &"zombie", &"sharp", 10, &"roots", 15)
	_wear(fox, &"candle", &"sharp", 10, &"bark", 5)
	_wear(fox, &"clockwork", &"brisk", 5, &"hare", 5)
	fox.health.restore()
	assert_eq(fox.health.current, 115.0)
	stage.add_child(arena)
	seed(2026)
	for frame in 60 * 60:
		await get_tree().physics_frame
		if fox.health.is_dead() or boss.health.is_dead():
			break
		if carrot.is_ready():
			fox.skill_bar.press(0, _aim(fox, arena))
	assert_lt(boss.health.current, boss.health.max_health, fight + " must take damage")
	assert_false(boss.health.is_dead(), fight + " lost to a stationary fox")
	assert_true(fox.health.is_dead(), fight + " failed to kill the fox within 60 seconds")
	stage.free()
	await get_tree().physics_frame


func _wear(fox: Player, piece: StringName, first: StringName, a: int, second: StringName, b: int) -> void:
	var gear := Fixture.gear(fox, piece, Rarity.Tier.RARE)
	gear.affixes[Affix.named(first)] = a
	gear.affixes[Affix.named(second)] = b
	assert_eq(fox.satchel.wear(gear), "")


func _aim(fox: Player, arena: ActLevel) -> Vector3:
	var boss := arena.boss
	var aim := boss.global_position - fox.global_position
	aim.y = 0.0
	# While the Boss guards its Roll, shoot the nearest summon in reach.
	if boss._going_on and boss._skill is Roll:
		var closest := 8.0
		for enemy in arena.get_node(^"Enemies").get_children():
			if enemy is Enemy and enemy != boss and not (enemy as Enemy).health.is_dead():
				var toward := (enemy as Enemy).global_position - fox.global_position
				if toward.length() < closest:
					closest = toward.length()
					aim = toward
	return aim.normalized()
