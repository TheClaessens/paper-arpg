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
const Quills := preload("res://sounds/quills.tres")
const LeapWarning := preload("res://sounds/heron_leap_warning.tres")
const WindUpSound := preload("res://sounds/wind_up.tres")
const Dive := preload("res://sounds/dive.tres")
const Land := preload("res://sounds/land.tres")
const RollSound := preload("res://sounds/roll.tres")
const Bounce := preload("res://sounds/boss_bounce.tres")

var heard: Array[AudioStream] = []
@onready var menus: GameMenuSounds = get_node(^"/root/MenuSounds")


func before_each() -> void:
	await wait_physics_frames(GameSounds.APART) # whatever the test before played may play again
	Settings.set_value(&"volume", 100.0) # the developer's own is read at launch
	heard.clear()
	Sounds.played.connect(_on_played)


func after_each() -> void:
	Sounds.played.disconnect(_on_played)
	Settings.set_value(&"volume", 100.0)
	Fixture.free_thrown(self)
	get_tree().paused = false # a test that fails in a menu would leave the next one waiting forever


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


func _boss(kind: String) -> Enemy:
	var scene := load("res://characters/enemy/%s.tscn" % kind) as PackedScene
	var boss := scene.instantiate() as Enemy
	add_child_autofree(boss)
	boss.set_physics_process(false)
	return boss


func test_each_ring_of_thorns_sounds_and_release_ends_the_warning() -> void:
	var boss := _boss("hedge_warden")
	var thorns := boss.get_node(^"Skills/Thorns") as Thorns
	var use := SkillUse.of(thorns)
	boss._start(thorns, Vector3.FORWARD)
	assert_eq(heard, [use.wind_up_sound] as Array[AudioStream])
	assert_true(Sounds._players[use.wind_up_sound].playing)
	boss._physics_process(use.wind_up + 0.01)
	assert_eq(heard, [use.wind_up_sound, Quills] as Array[AudioStream])
	assert_false(Sounds._players[use.wind_up_sound].playing)
	for ring in range(1, thorns.rings):
		await wait_physics_frames(GameSounds.APART + 1)
		assert_eq(heard.count(Quills), ring)
		boss._go_on(thorns.between + 0.01)
	assert_eq(heard.count(Quills), thorns.rings)


func test_the_heron_sounds_at_takeoff_and_landing() -> void:
	var boss := _boss("heron")
	var leap := boss.get_node(^"Skills/Leap") as Leap
	boss._start(leap, Vector3.FORWARD)
	assert_eq(heard, [LeapWarning] as Array[AudioStream])
	boss._physics_process(SkillUse.of(leap).wind_up + 0.01)
	assert_eq(heard, [LeapWarning, Dive] as Array[AudioStream])
	boss._go_on(leap.lasts / 2.0)
	assert_eq(heard, [LeapWarning, Dive] as Array[AudioStream])
	boss._go_on(leap.lasts / 2.0)
	assert_eq(heard, [LeapWarning, Dive, Land] as Array[AudioStream])


func test_leaving_during_the_herons_warning_only_cancels_that_warning() -> void:
	var boss := _boss("heron")
	var leap := boss.get_node(^"Skills/Leap") as Leap
	Sounds.play(WindUpSound)
	boss._start(leap, Vector3.FORWARD)
	assert_true(Sounds._players[LeapWarning].playing)
	remove_child(boss)
	assert_false(Sounds._players[LeapWarning].playing)
	assert_true(Sounds._players[WindUpSound].playing)
	assert_eq(heard, [WindUpSound, LeapWarning] as Array[AudioStream])


func test_a_boss_dying_during_wind_up_stops_its_warning() -> void:
	var boss := _boss("hedge_warden")
	var roll := boss.get_node(^"Skills/Roll") as Roll
	var warning := SkillUse.of(roll).wind_up_sound
	boss._start(roll, Vector3.FORWARD)
	assert_true(Sounds._players[warning].playing)
	boss.health.damage(boss.health.current)
	assert_false(Sounds._players[warning].playing)
	assert_false(boss._wind_up.is_active())
	assert_does_not_have(heard, RollSound)


func test_crumple_rolls_before_the_wall_impact_sounds() -> void:
	Fixture.wall_at(self, Vector3(0, 0.5, 3), Vector3(6, 1, 1))
	var boss := _boss("undelivered")
	var crumple := boss.get_node(^"Skills/Crumple") as Roll
	crumple.shakes_loose = null
	await wait_physics_frames(2)
	assert_true(crumple.try_activate(Vector3.BACK, []))
	assert_eq(heard, [RollSound] as Array[AudioStream])
	crumple.go_on(0.6)
	assert_eq(heard, [RollSound, Bounce] as Array[AudioStream])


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


func test_a_button_sounds_when_pressed_unless_it_has_its_own() -> void:
	var button: Button = add_child_autofree(Button.new())
	button.pressed.emit()
	assert_has(heard, menus.press_sound)
	var own := Button.new()
	own.add_to_group(GameMenuSounds.OWN_SOUND)
	add_child_autofree(own)
	own.pressed.emit()
	assert_eq(heard.size(), 1)


func test_the_focus_sounds_only_when_a_press_moves_it() -> void:
	var box: VBoxContainer = add_child_autofree(VBoxContainer.new())
	for i in 2:
		box.add_child(Button.new())
	await wait_process_frames(2) # laid out, so that down finds the other
	(box.get_child(0) as Button).grab_focus()
	assert_eq(heard, [] as Array[AudioStream], "a screen that opens takes the focus in silence")
	var down := InputEventAction.new()
	down.action = &"ui_down"
	down.pressed = true
	get_viewport().push_input(down)
	assert_true((box.get_child(1) as Button).has_focus())
	assert_has(heard, menus.focus_sound)


func test_the_pause_menu_opens_steps_back_and_closes() -> void:
	var menu: PauseMenu = (load("res://ui/pause_menu.tscn") as PackedScene).instantiate()
	menu.player = Fixture.player(self)
	menu.hud = (load("res://ui/skill_bar_hud.tscn") as PackedScene).instantiate()
	menu.hud.player = menu.player
	add_child_autofree(menu)
	add_child_autofree(menu.hud)
	(menu.get_node("%Pause") as Button).pressed.emit()
	(menu.get_node("%SkillBarTag") as Button).pressed.emit()
	menu.back()
	(menu.get_node("%Resume") as Button).pressed.emit()
	assert_eq(heard, [menu.open_sound, menus.press_sound, menu.back_sound, menu.close_sound] as Array[AudioStream])


func test_the_volume_sliders_set_and_remember_their_setting() -> void:
	var kept := Settings.file
	Settings.file = "user://test_settings.cfg"
	var slider := VolumeSlider.new()
	slider.setting = &"volume"
	slider.step = 10.0
	add_child_autofree(slider)
	assert_eq(slider.value, 100.0)
	slider.value = 40.0
	assert_eq(Settings.get_value(&"volume") as float, 40.0)
	assert_true(FileAccess.file_exists(Settings.file))
	Settings.set_value(&"volume", 70.0)
	assert_eq(slider.value, 70.0, "it follows the Console")
	DirAccess.remove_absolute(Settings.file)
	Settings.file = kept


func test_walking_sounds_each_step_and_standing_does_not() -> void:
	var player := Fixture.player(self)
	var step := player.standee.step_sound
	assert_not_null(step)
	await wait_seconds(0.3)
	assert_does_not_have(heard, step)
	player.standee.play(&"walk")
	await wait_seconds(1.0)
	assert_between(heard.count(step), 3, 5)


func test_a_wind_up_sounds_as_it_starts() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(2, 0, 0), true)
	var wind_up: WindUp = zombie.get_node("WindUp")
	zombie._start(zombie.skills[0], Vector3.LEFT)
	assert_eq(heard, [wind_up.sound] as Array[AudioStream])


# A Skill's own comes instead of the Enemy's, not on top.
func test_a_popper_hisses_rather_than_creaks() -> void:
	var popper: Enemy = add_child_autofree((load("res://characters/enemy/popper.tscn") as PackedScene).instantiate())
	popper.set_physics_process(false)
	popper._start(popper.skills[0], Vector3.LEFT)
	assert_eq(heard, [load("res://sounds/fuse.tres")] as Array[AudioStream])


# A tiny scrap comes in swarms: its Wind-up is silent.
func test_every_enemy_kind_can_be_heard() -> void:
	for file in ResourceLoader.list_directory("res://characters/enemy"):
		if not file.ends_with(".tscn") or file == "enemy.tscn":
			continue
		var enemy: Enemy = autofree((load("res://characters/enemy/" + file) as PackedScene).instantiate())
		assert_not_null(enemy.death_sound, file)
		var wind_up := enemy.get_node_or_null("WindUp") as WindUp
		for skill: Skill in enemy.get_node("Skills").get_children():
			if skill is ArenaSkill:
				# Arena Sounds follow their own marks, tested in test_arena_sounds.gd.
				assert_null(skill.sound, "%s: no extra Sound before the mark" % file)
				continue
			var use := SkillUse.of(skill)
			assert_not_null(skill.sound, "%s: %s" % [file, skill.title])
			if file != "scrap.tscn":
				assert_true((use and use.wind_up_sound) or (wind_up and wind_up.sound),
					"%s: %s winds up" % [file, skill.title])


func test_a_drop_sounds_as_it_lands() -> void:
	var player := Fixture.player(self)
	var stamp: Drop = Drops.DropScene.instantiate()
	stamp.item = Stamp.named(&"thorn", 1)
	stamp.position = Vector3(50, 0, 0) # out of reach
	add_child_autofree(stamp)
	var gear: Drop = Drops.DropScene.instantiate()
	var epic := Gear.plain(player.appearance.body.piece_called(&"candle"))
	epic.rarity = Rarity.Tier.EPIC
	gear.item = epic
	gear.position = Vector3(50, 0, 0)
	add_child_autofree(gear)
	assert_eq(heard, [stamp.common_sound, gear.rare_sound] as Array[AudioStream])


func test_gear_put_on_and_a_stamp_stuck_in_have_their_own_sounds() -> void:
	var player := Fixture.player(self)
	player.satchel.gain(Stamp.named(&"thorn", 1))
	Fixture.gear(player, &"candle")
	var screen: GearScreen = (load("res://ui/gear_screen.tscn") as PackedScene).instantiate()
	screen.player = player
	screen.show_fox(player.appearance)
	player.satchel.worn(GearPiece.Area.HEADWEAR).stamps.resize(1)
	player.satchel.unseen.clear()
	add_child_autofree(screen)
	screen.open(true)
	heard.clear()
	screen._press_socket(0)
	(screen.get_node("%Equip") as Button).pressed.emit()
	screen.back()
	await wait_physics_frames(GameSounds.APART + 1) # the same Sound sooner counts once
	(screen.get_node("%Tiles").get_child(1) as Button).pressed.emit()
	(screen.get_node("%Equip") as Button).pressed.emit()
	assert_eq(heard, [screen.press_sound, screen.stick_sound, screen.press_sound, screen.equip_sound] as Array[AudioStream])


func test_every_sound_has_its_takes() -> void:
	for file in ResourceLoader.list_directory("res://sounds"):
		if not file.ends_with(".tres"):
			continue
		var sound: AudioStreamRandomizer = load("res://sounds/" + file)
		assert_gt(sound.streams_count, 0, file)
		for i in sound.streams_count:
			assert_not_null(sound.get_stream(i), "%s, take %d" % [file, i + 1])
