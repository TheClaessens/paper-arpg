extends GutTest

const Fixture := preload("res://tests/fixture.gd")
const TRACK := preload("res://sounds/harpoon_track.tres")
const LOCK := preload("res://sounds/harpoon_lock.tres")
const RELEASE := preload("res://sounds/harpoon_release.tres")
const SNAG := preload("res://sounds/harpoon_snag.tres")
const SWELL := preload("res://sounds/wave_swell.tres")
const FRONT := preload("res://sounds/wave_front.tres")
const MARK := preload("res://sounds/fold_mark.tres")
const FOLD := preload("res://sounds/fold_strike.tres")
const CLAMP := preload("res://sounds/crash.tres")

var heard: Array[AudioStream] = []
var player: Player


func before_each() -> void:
	await wait_physics_frames(GameSounds.APART)
	heard.clear()
	player = Fixture.player(self)
	player.global_position = Vector3(7.5, 0.0, 10.5)
	player.health.immortal = true
	Sounds.played.connect(_on_played)


func after_each() -> void:
	Sounds.played.disconnect(_on_played)
	for number in find_children("*", "FloatingNumber", false, false):
		number.free()


func _on_played(sound: AudioStream) -> void:
	if sound in [TRACK, LOCK, RELEASE, SNAG, SWELL, FRONT, MARK, FOLD, CLAMP]:
		heard.append(sound)


func _boss(kind: String, speed := 1.0) -> Enemy:
	var scene := load("res://characters/enemy/%s.tscn" % kind) as PackedScene
	var boss := scene.instantiate() as Enemy
	boss.position = Vector3(7.5, 0, 5.5)
	boss.make_tougher(1.0, 1.0, speed)
	add_child_autofree(boss)
	return boss


func test_a_harpoon_tracks_locks_releases_and_snags_in_order() -> void:
	var boss := _boss("hookjaw")
	await wait_physics_frames(67)
	assert_eq(heard, [TRACK] as Array[AudioStream])
	var post := Vector3(5.5, 0, 8.5)
	player.global_position = post + (post - boss.global_position).normalized() * 2.0
	await wait_physics_frames(120)
	assert_eq(heard, [TRACK, LOCK, RELEASE, SNAG] as Array[AudioStream])


func test_each_harpoon_warns_before_its_full_hit() -> void:
	_boss("hookjaw")
	await wait_physics_frames(425)
	var volley: Array[AudioStream] = []
	for shot in 4:
		volley.append_array([TRACK, LOCK, RELEASE])
	assert_eq(heard, volley)
	assert_eq(player.health.current, player.health.max_health - 4.0 * 20.0)


func test_death_cancels_the_locked_harpoons_release() -> void:
	var boss := _boss("hookjaw")
	await wait_physics_frames(110)
	assert_eq(heard, [TRACK, LOCK] as Array[AudioStream])
	assert_true(Sounds._players[LOCK].playing)
	boss.health.damage(boss.health.current)
	assert_false(Sounds._players[LOCK].playing)
	await wait_physics_frames(90)
	assert_eq(heard, [TRACK, LOCK] as Array[AudioStream])


func test_leaving_during_a_swell_stops_its_warning() -> void:
	var boss := _boss("breakwater")
	await wait_physics_frames(64)
	assert_true(Sounds._players[SWELL].playing)
	remove_child(boss)
	assert_false(Sounds._players[SWELL].playing)


func test_a_wave_sounds_at_the_swell_and_when_the_front_starts() -> void:
	_boss("breakwater")
	await wait_physics_frames(90)
	assert_eq(heard, [SWELL] as Array[AudioStream])
	await wait_physics_frames(70)
	assert_eq(heard, [SWELL, FRONT] as Array[AudioStream])
	await wait_physics_frames(150)
	assert_eq(heard, [SWELL, FRONT, SWELL, FRONT] as Array[AudioStream])
	assert_eq(player.health.current, player.health.max_health - 2.0 * 23.0)


func _assert_press_cues(speed: float) -> void:
	var boss := _boss("blind_press", speed)
	boss.health.damage(boss.health.max_health * 0.7)
	await wait_physics_frames(330)
	assert_eq(heard, [MARK, CLAMP, FOLD, FOLD, FOLD, FOLD, FOLD, FOLD] as Array[AudioStream])


func test_the_press_sounds_the_frame_and_all_six_folds() -> void:
	await _assert_press_cues(1.0)


func test_the_press_sounds_the_frame_and_all_six_folds_at_express_speed() -> void:
	await _assert_press_cues(1.2)


func test_the_floodgate_sounds_its_fold_before_the_cable_releases() -> void:
	var boss := _boss("mooring_crab", 1.2)
	(boss.get_node(^"Skills/Pattern") as ArenaSkill).floodgate = true
	await wait_physics_frames(80)
	assert_eq(heard.count(MARK), 1)
	assert_eq(heard.count(FOLD), 1)
	assert_eq(heard.count(TRACK), 1)
	assert_eq(heard.count(RELEASE), 0)
