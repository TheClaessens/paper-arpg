extends GutTest
## Music: which place plays what, and how one gives way to the next.

const Garden := preload("res://music/garden.ogg")
const Boss := preload("res://music/boss.ogg")
const Air := preload("res://music/air.ogg")
const SORTING_ROOM := "res://scenes/first_act/sorting_room.tscn"


func before_each() -> void: # the developer's own are read at launch
	Settings.set_value(&"volume", 100.0)
	Settings.set_value(&"music_volume", 100.0)


func after_each() -> void:
	Music.play(null)
	Settings.set_value(&"music_volume", 100.0)


func _playing(stream: AudioStream) -> AudioStreamPlayer:
	for player: AudioStreamPlayer in Music.get_children():
		if player.stream == stream and not player.is_queued_for_deletion():
			return player
	return null


func test_the_same_music_again_plays_on() -> void:
	Music.play(Garden, Air)
	var player := _playing(Garden)
	assert_not_null(player)
	assert_not_null(_playing(Air), "the Air plays under it")
	Music.play(Garden, Air)
	assert_eq(_playing(Garden), player)


func test_one_gives_way_to_the_next() -> void:
	Music.play(Garden, Air)
	Music.play(Boss, Air)
	assert_eq(Music.music, Boss)
	assert_not_null(_playing(Garden), "it fades")
	await wait_seconds(GameMusic.FADE + 0.2)
	assert_null(_playing(Garden), "and is gone")
	assert_almost_eq(_playing(Boss).volume_db, 0.0, 0.01)
	assert_almost_eq(_playing(Air).volume_db, 0.0, 0.01)


func test_coming_back_while_it_fades_keeps_it() -> void:
	Music.play(Garden)
	Music.play(null)
	Music.play(Garden)
	await wait_seconds(GameMusic.FADE + 0.2)
	assert_not_null(_playing(Garden))


func test_every_file_loops() -> void:
	for file in ResourceLoader.list_directory("res://music"):
		if file.ends_with(".ogg"):
			assert_true((load("res://music/" + file) as AudioStreamOggVorbis).loop, file)


func test_the_music_volume_sets_its_own_bus() -> void:
	Settings.set_value(&"music_volume", 40.0)
	assert_almost_eq(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(GameMusic.BUS)), 0.4, 0.001)
	assert_almost_eq(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(GameSounds.BUS)), 1.0, 0.001)


func test_the_boss_brings_its_music_and_takes_it_along() -> void:
	var game: Game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	game.opening_level = load(SORTING_ROOM)
	add_child_autofree(game)
	assert_eq(Music.music, game.music, "until the Boss notices the player")
	var boss: Enemy = (game.world.get_child(-1) as ActLevel).boss
	boss.noticed.emit()
	assert_eq(Music.music, Boss)
	boss.health.damage(9999.0)
	assert_null(Music.music)
	assert_eq(Music.air, game.air, "the Air stays")
