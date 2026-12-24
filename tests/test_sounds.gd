extends GutTest
## Sounds: which moment plays which one, and how the Sounds autoload plays them.

const Fixture := preload("res://tests/fixture.gd")

const Hurt := preload("res://sounds/hurt.tres")
const HitSound := preload("res://sounds/hit.tres")
const Down := preload("res://sounds/down.tres")
const ThrowSound := preload("res://sounds/throw.tres")
const SuperThrow := preload("res://sounds/super_throw.tres")
const Pickup := preload("res://sounds/pickup.tres")
const SuperGain := preload("res://sounds/super_gain.tres")
const LevelUp := preload("res://sounds/level_up.tres")

var heard: Array[AudioStream] = []


func before_each() -> void:
	await wait_physics_frames(GameSounds.APART) # whatever the test before played may play again
	heard.clear()
	Sounds.played.connect(_on_played)


func after_each() -> void:
	Sounds.played.disconnect(_on_played)
	Settings.set_value(&"volume", 100.0)
	Fixture.free_thrown(self)
	Engine.time_scale = 1.0


func _on_played(sound: AudioStream) -> void:
	heard.append(sound)


func _hit_for(damage: float, dealer: Character) -> Hit:
	return Hit.new(Snapshot.of([], {Skill.DAMAGE: damage, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0}, []), dealer, false)


func test_no_sound_plays_nothing() -> void:
	Sounds.play(null)
	assert_eq(heard, [] as Array[AudioStream])


func test_the_same_sound_twice_at_once_plays_once() -> void:
	Sounds.play(HitSound)
	Sounds.play(HitSound)
	Sounds.play(Down)
	assert_eq(heard, [HitSound, Down] as Array[AudioStream])
	await wait_physics_frames(GameSounds.APART + 1)
	Sounds.play(HitSound)
	assert_eq(heard.size(), 3, "a moment later it plays again")


func test_the_volume_setting_sets_the_bus() -> void:
	var bus := AudioServer.get_bus_index(GameSounds.BUS)
	assert_gt(bus, 0, "the bus layout has the bus")
	assert_eq(Settings.set_from_text(&"volume", "50"), OK)
	assert_almost_eq(AudioServer.get_bus_volume_linear(bus), 0.5, 0.001)
	assert_false(AudioServer.is_bus_mute(bus))
	Settings.set_from_text(&"volume", "0")
	assert_true(AudioServer.is_bus_mute(bus))
	Settings.set_from_text(&"volume", "900")
	assert_almost_eq(AudioServer.get_bus_volume_linear(bus), 1.0, 0.001, "never louder than full")


func test_a_hit_on_an_enemy_sounds_and_so_does_its_death() -> void:
	var player := Fixture.player(self)
	var zombie := Fixture.zombie_at(self, Vector3(2, 0, 0), true)
	var pushes: Dictionary[Hurtbox, Vector3] = {zombie.hurtbox: Vector3.RIGHT}
	_hit_for(1.0, player).land(pushes)
	assert_eq(heard, [HitSound] as Array[AudioStream])
	await wait_physics_frames(GameSounds.APART + 1)
	heard.clear()
	_hit_for(9999.0, player).land(pushes)
	assert_has(heard, HitSound)
	assert_has(heard, Down)


func test_a_hit_on_the_player_sounds_as_being_hurt() -> void:
	var player := Fixture.player(self)
	var pushes: Dictionary[Hurtbox, Vector3] = {player.hurtbox: Vector3.RIGHT}
	_hit_for(1.0, null).land(pushes)
	assert_eq(heard, [Hurt] as Array[AudioStream])


func test_a_throw_that_spends_a_super_carrot_sounds_heavier() -> void:
	var player := Fixture.player(self)
	var skill: Skill = player.get_node("Skills/CarrotThrow")
	assert_true(skill.try_activate(Vector3.RIGHT, []))
	assert_eq(heard, [ThrowSound] as Array[AudioStream])
	assert_false(skill.try_activate(Vector3.RIGHT, []))
	assert_eq(heard.size(), 1, "a refused activation is silent")
	skill.cool_down(100.0)
	player.build.points = 2
	for title: String in ["Leftover carrot", "Super throw"]: # so that it can spend one
		assert_eq(player.build.invest(skill, Fixture.node_titled(skill, title)).refusal, "")
	player.super_carrots.gain(1)
	heard.clear()
	assert_true(skill.try_activate(Vector3.RIGHT, []))
	assert_eq(heard, [SuperThrow] as Array[AudioStream])


func test_gains_sound() -> void:
	var player := Fixture.player(self)
	player.super_carrots.gain(1)
	assert_eq(heard, [SuperGain] as Array[AudioStream])
	player.super_carrots.lose_all()
	assert_eq(heard.size(), 1, "losing them is silent")
	player.character_level.earn(player.character_level.needed())
	assert_has(heard, LevelUp)


func test_picking_up_a_carrot_sounds() -> void:
	var player := Fixture.player(self)
	var carrot: LeftBehindCarrot = (load("res://skills/carrot_throw/left_behind_carrot.tscn") as PackedScene).instantiate()
	add_child(carrot)
	carrot._on_body_entered(player)
	assert_has(heard, Pickup)


func test_every_sound_has_its_takes() -> void:
	for file in ResourceLoader.list_directory("res://sounds"):
		if not file.ends_with(".tres"):
			continue
		var sound: AudioStreamRandomizer = load("res://sounds/" + file)
		assert_gt(sound.streams_count, 0, file)
		for i in sound.streams_count:
			assert_not_null(sound.get_stream(i), "%s, take %d" % [file, i + 1])
