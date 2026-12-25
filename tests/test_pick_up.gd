extends GutTest
## Picking up a Drop (.scratch/gear-and-loot/spec.md): only the nearest within reach shows its title, and the
## Pick-up button, F or the right trigger takes that one. Gold flies to the player by itself.

const Fixture := preload("res://tests/fixture.gd")
const DropScene := preload("res://props/drop.tscn")
const GoldScene := preload("res://props/gold.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")

var player: Player


func before_each() -> void:
	Appearance.forget_session()
	player = Fixture.player(self)


func after_all() -> void:
	Appearance.forget_session()


func _drop(at: Vector3, kind := &"thorn") -> Drop:
	var drop: Drop = DropScene.instantiate()
	drop.item = Stamp.named(kind, 1)
	drop.position = at
	add_child_autofree(drop)
	return drop


func _title_shows(drop: Drop) -> bool:
	return (drop.get_node("Look/Place/Title") as Control).visible


func test_only_the_nearest_within_reach_shows_its_title_and_is_taken() -> void:
	var near := _drop(Vector3(0.8, 0.0, 0.0))
	var nearer := _drop(Vector3(-0.5, 0.0, 0.0), &"heart")
	var far := _drop(Vector3(5.0, 0.0, 0.0), &"clover")
	player.pick_up.look()
	assert_eq([_title_shows(near), _title_shows(nearer), _title_shows(far)], [false, true, false])
	watch_signals(player.pick_up)
	player.pick_up.take()
	assert_signal_emitted(player.pick_up, "took")
	assert_eq(player.satchel.stamps, [Stamp.named(&"heart", 1)] as Array[Stamp])
	assert_true(_title_shows(near), "then the next one")
	player.pick_up.take()
	player.pick_up.take()
	assert_eq(player.satchel.stamps.size(), 2, "the far one stays")
	assert_null(player.pick_up.nearest())


func test_walking_away_hides_the_title() -> void:
	var drop := _drop(Vector3(0.8, 0.0, 0.0))
	player.pick_up.look()
	player.global_position = Vector3(-3.0, 0.0, 0.0)
	player.pick_up.look()
	assert_false(_title_shows(drop))
	assert_null(player.pick_up.nearest())


func test_a_drop_gone_with_its_level_is_no_longer_near() -> void:
	var drop := _drop(Vector3(0.8, 0.0, 0.0))
	player.pick_up.look()
	drop.free()
	player.pick_up.take()
	player.pick_up.look()
	assert_null(player.pick_up.nearest())


func test_nothing_is_near_underground_or_dead() -> void:
	_drop(Vector3(0.5, 0.0, 0.0))
	player.go_underground()
	player.pick_up.look()
	assert_null(player.pick_up.nearest())
	player.come_up()
	player.pick_up.look()
	assert_not_null(player.pick_up.nearest())
	player.health.damage(9999.0)
	player.pick_up.look()
	assert_null(player.pick_up.nearest())


func test_f_takes_it_and_a_trigger_pulled_once_takes_one() -> void:
	for at in 3:
		_drop(Vector3(0.3 * at, 0.0, 0.5))
	player.pick_up.look()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true
	get_viewport().push_input(key, true)
	key = key.duplicate()
	key.pressed = false
	get_viewport().push_input(key, true)
	assert_eq(player.satchel.stamps.size(), 1)
	for pull: float in [0.2, 0.6, 0.8, 1.0, 0.7, 0.0]:
		var trigger := InputEventJoypadMotion.new()
		trigger.axis = JOY_AXIS_TRIGGER_RIGHT
		trigger.axis_value = pull
		get_viewport().push_input(trigger, true)
	assert_eq(player.satchel.stamps.size(), 2)


func test_a_press_let_go_of_while_paused_doesnt_swallow_the_next() -> void:
	for at in 2:
		_drop(Vector3(0.3 * at, 0.0, 0.5))
	player.pick_up.look()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true
	get_viewport().push_input(key, true)
	get_tree().paused = true # as a Reveal does; the release goes unheard
	get_tree().paused = false
	get_viewport().push_input(key.duplicate() as InputEvent, true)
	assert_eq(player.satchel.stamps.size(), 2)


func test_the_button_shows_while_one_is_near_and_a_finger_takes_it() -> void:
	var hud: SkillBarHud = HudScene.instantiate()
	hud.player = player
	add_child_autofree(hud)
	hud.show_device(InputDevice.Device.CONTROLLER)
	await wait_process_frames(2)
	assert_false(hud.pick_up.visible)
	_drop(Vector3(0.5, 0.0, 0.0))
	player.pick_up.look()
	await wait_process_frames(2)
	assert_true(hud.pick_up.visible)
	var badge := hud.get_node("PickUpBadge") as Control
	assert_eq((badge.get_node("%Name") as Label).text, "RT")
	assert_true(badge.visible)
	var middle := hud.pick_up.position + hud.pick_up.size / 2.0
	for slot in SkillBar.SLOTS:
		var other := hud.get_node("Slot%d" % slot) as SkillSlotButton
		assert_gte(middle.distance_to(other.centre()), (hud.pick_up.size.x + other.size.x) / 2.0, "clear of slot %d" % slot)
	var touch := InputEventScreenTouch.new()
	touch.index = 1 # the thumb on the Touch stick is the first
	touch.pressed = true
	touch.position = middle
	get_viewport().push_input(touch, true)
	assert_eq(player.satchel.stamps.size(), 1)
	await wait_process_frames(2)
	assert_false(hud.pick_up.visible)


func test_gold_flies_to_a_player_near_it() -> void:
	var gold: Gold = GoldScene.instantiate()
	gold.amount = 12
	gold.position = Vector3(1.2, 0.0, 0.0)
	add_child(gold)
	await wait_physics_frames(30)
	assert_eq(player.satchel.gold, 12)
	assert_false(is_instance_valid(gold))


func test_gold_far_away_stays() -> void:
	var gold: Gold = GoldScene.instantiate()
	gold.position = Vector3(6.0, 0.0, 0.0)
	add_child_autofree(gold)
	await wait_physics_frames(10)
	assert_eq(player.satchel.gold, 0)
	gold.collect(player)
	assert_eq(player.satchel.gold, 1, "until the player leaves the Level")
