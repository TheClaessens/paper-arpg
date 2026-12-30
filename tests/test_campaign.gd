extends GutTest
## Play the Depot route with a real Save. Defeat enemies directly and walk over each open Exit.
## Exclude random drops here to check the guaranteed rewards exactly.

const ACT := preload("res://scenes/first_act/first_act.tscn")
const BURROW := preload("res://skills/burrow/burrow.tscn")

var _path := SaveGame.path
var game: Game


func before_each() -> void:
	SaveGame.path = "user://test_campaign.json"
	SaveGame.current = SaveGame.new()
	SaveGame.current.act = 2
	_start()


func _start() -> void:
	var act := ACT.instantiate()
	add_child_autofree(act)
	game = act.get_node("Game")


func _resume() -> void:
	game.get_parent().free()
	SaveGame.current = SaveGame.read()
	_start()


func after_each() -> void:
	get_tree().paused = false
	SaveGame.current = null
	DirAccess.remove_absolute(SaveGame.path)
	SaveGame.path = _path
	Appearance.forget_session()


func _press(id: String) -> void:
	var button := game.depot_screen.get_node("%" + id) as Button
	assert_true(button.is_visible_in_tree(), id)
	assert_false(button.disabled, id)
	button.pressed.emit()


func _routes() -> void:
	await wait_physics_frames(3)
	assert_true(game._level is Depot)
	game.player.global_position = (game._level.get_node("Routes") as Node3D).global_position
	await wait_physics_frames(4)
	assert_true(game.depot_screen.visible)
	_press("Journey")


func _clear() -> void:
	var level := game._level as ActLevel
	assert_false(level.is_open())
	for foe: Enemy in level.get_node("Enemies").get_children():
		foe.drops = null
		foe.health.damage(INF)
	await wait_physics_frames(55)
	assert_true(level.is_open())
	game.player.global_position = (level.get_node("Exit") as Node3D).global_position
	await wait_physics_frames(5)
	assert_ne(game._level, level)
	assert_false(game.depot_screen.visible, "arriving at the Postbox does not open a counter")


func test_the_six_departures_keep_the_same_character_and_open_the_map_device() -> void:
	var banked: Array[AudioStream] = []
	var listen := func(sound: AudioStream) -> void:
		if sound in [Game.CLEAR_SOUND, Game.UNLOCK_SOUND]:
			banked.append(sound)
	Sounds.played.connect(listen)
	game.player.learn(BURROW)
	game.player.satchel.scrap = 3
	var initial := game.player
	for act: int in [2, 3]:
		for encounter in 3:
			await _routes()
			_press("Fight")
			assert_eq(game._level.scene_file_path, Campaign.approach(act, encounter))
			assert_eq(SaveGame.read().level_file(), game._level.scene_file_path)
			await _clear()
			assert_eq(game._level.scene_file_path, Campaign.arena(act, encounter))
			assert_not_null((game._level as ActLevel).boss)
			assert_eq(SaveGame.read().level_file(), game._level.scene_file_path)
			banked.clear()
			await _clear()
			assert_eq(banked, [Game.UNLOCK_SOUND if encounter == 2 else Game.CLEAR_SOUND] as Array[AudioStream])
			assert_eq(game.progress.step, (encounter + 1) % 3)
			assert_eq(SaveGame.read().level_file(), Game.DEPOT)
			assert_eq(game.player, initial)
		assert_eq(game.progress.act, act + 1)
	Sounds.played.disconnect(listen)
	assert_eq(game.player.satchel.gold, 350)
	assert_eq(game.player.satchel.scrap, 21)
	_resume()
	assert_true(game.player.knows(BURROW))
	assert_eq(game.progress.act, 4)
	await _routes()
	assert_true((game.depot_screen.get_node("%OpenMap") as Button).is_visible_in_tree())


func test_locked_departures_replay_and_retry() -> void:
	game._depart(1)
	game._open_map(0, 0)
	assert_true(game._level is Depot)
	game.progress.step = 1
	game._depart(0)
	await _clear()
	var arena := game._level.scene_file_path
	game.player.health.damage(INF)
	game._restart_level()
	assert_eq(game._level.scene_file_path, arena)
	assert_false(game.player.health.is_dead())
	_resume()
	assert_eq(game._level.scene_file_path, arena)
	await _clear()
	assert_eq(game.progress.step, 1)
	assert_eq(game.player.satchel.gold, 15)
	assert_eq(game.player.satchel.scrap, 1)


func test_the_depot_counters_and_conversation() -> void:
	game.player.global_position = (game._level.get_node("Bench") as Node3D).global_position
	await wait_physics_frames(5)
	assert_true((game.depot_screen.get_node("%Counter") as Control).is_visible_in_tree())
	game.depot_screen.back()
	_press("TalkChoice")
	assert_true(game.conversation_view.visible)
	assert_false(game.depot_screen.visible)
	game.conversation_view.close()
	assert_false(get_tree().paused)
	assert_true(game.view.visible)


func _play_map(pin: String, seal: String) -> void:
	await _routes()
	_press(pin)
	_press(seal)
	_press("OpenMap")
	var dungeon := game._level as MapDungeon
	assert_true(dungeon.plan.is_laid_out)
	var run := dungeon.run
	dungeon.keeper.drops = null
	dungeon.keeper.health.damage(INF)
	await wait_physics_frames(55)
	game.player.global_position = (dungeon.get_node("Exit") as Node3D).global_position
	await wait_physics_frames(5)
	assert_eq(game._level.scene_file_path, run.arena())
	var boss := (game._level as ActLevel).boss
	assert_eq(boss.drops, MapRun.DROPS)
	assert_eq((boss.get_node("Skills/Pattern") as ArenaSkill).floodgate, run.is_floodgate())
	assert_eq(SaveGame.read().level_file(), Game.DEPOT)
	var payout: Array[AudioStream] = []
	var listen := func(sound: AudioStream) -> void:
		if sound in [Game.CLEAR_SOUND, game.loot_card.stamp_sound, game.loot_card.gear_sound]:
			payout.append(sound)
	Sounds.played.connect(listen)
	await _clear()
	Sounds.played.disconnect(listen)
	assert_eq(payout, [Game.CLEAR_SOUND] as Array[AudioStream])
	assert_true(game._level is Depot)
	_resume()


func test_map_rewards_and_seals_survive_a_reload_in_either_order() -> void:
	game.progress.act = 4
	var gear_count := game.player.satchel.gear.size()
	game.player.satchel.gold = 50
	game._open_map(2, 0)
	assert_true(game._level is Depot)
	await _play_map("Tower", "Express")
	assert_eq(game.progress.clears, [1] as Array[int])
	assert_eq(game.player.satchel.stamps.count(Stamp.named(&"compass", 1)), 2)
	game._open_map(2, 0)
	assert_true(game._level is Depot)
	await _play_map("Ferry", "Fragile")
	assert_eq(game.player.satchel.gear.size(), gear_count + 2)
	assert_eq(game.player.satchel.gold, 95)
	await _play_map("Floodgate", "Plain")
	assert_eq(game.progress.prints, 1)
	await _play_map("Floodgate", "Overprint")
	assert_eq(game.progress.prints, 0)
	assert_eq(game.progress.clears, [1, 0, 2] as Array[int])
	assert_eq(game.player.satchel.stamps.count(Stamp.named(&"clover", 3)), 1)
	assert_eq(game.player.satchel.gear.size(), gear_count + 4)
	assert_eq(game.player.satchel.gold, 275)
	assert_eq(game.player.satchel.scrap, 12)


func test_an_interrupted_map_loses_the_entry_only() -> void:
	game.progress.act = 4
	game.progress.clears = [0, 1]
	game.progress.prints = 1
	game._open_map(0, 3)
	game._open_map(2, 2)
	assert_true(game._level is Depot)
	game._open_map(2, 3)
	assert_true(game._level is MapDungeon)
	_resume()
	assert_true(game._level is Depot)
	assert_eq(game.progress.prints, 0)
	assert_eq(game.progress.clears, [0, 1] as Array[int])
	assert_eq(game.player.satchel.scrap, 0)
	game._open_map(2, 0)
	assert_true(game._level is MapDungeon)


func test_no_entry_fee_if_the_save_fails() -> void:
	game.progress.act = 4
	game.player.satchel.gold = 20
	await _routes()
	_press("Tower")
	_press("Express")
	var blocked := SaveGame.path + ".new"
	DirAccess.make_dir_absolute(blocked)
	_press("OpenMap")
	DirAccess.remove_absolute(blocked)
	assert_true(game.depot_screen.visible)
	assert_eq((game.depot_screen.get_node("%Status") as Label).text, "Couldn’t save")
	assert_push_error("The Save couldn't be written")
	assert_eq(game.player.satchel.gold, 20)
	assert_true(game._level is Depot)


func test_an_arena_death_after_the_boss_dies_still_loses_the_map() -> void:
	game.progress.act = 4
	game.player.satchel.gold = 30
	game._open_map(0, MapRun.Seal.FRAGILE)
	var dungeon := game._level as MapDungeon
	dungeon.keeper.drops = null
	dungeon.keeper.health.damage(INF)
	await wait_physics_frames(55)
	game.player.global_position = (dungeon.get_node("Exit") as Node3D).global_position
	await wait_physics_frames(5)
	var arena := game._level as ActLevel
	arena.boss.drops = null
	arena.boss.health.damage(INF)
	await wait_physics_frames(55)
	assert_true(arena.is_open())
	arena.exit_reached.emit()
	game.player.health.damage(INF)
	await wait_physics_frames(3)
	game._restart_level()
	assert_true(game._level is Depot)
	assert_true(game.progress.clears.is_empty())
	assert_eq(game.player.satchel.gold, 0)
	assert_eq(game.player.satchel.scrap, 0)
