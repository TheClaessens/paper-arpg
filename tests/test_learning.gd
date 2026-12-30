extends GutTest
## Learning Skills at Checkpoints (.scratch/learn-skills/spec.md): what is open and what waits, the way
## through the Learn screen, and the rocks in the Fallen arch.

const Fixture := preload("res://tests/fixture.gd")
const GameScene := preload("res://scenes/game.tscn")
const GATE := preload("res://scenes/first_act/garden_gate.tscn")
const ARCH := "res://scenes/first_act/fallen_arch.tscn"
const CARROT_THROW := preload("res://skills/carrot_throw/carrot_throw.tscn")
const BURROW := preload("res://skills/burrow/burrow.tscn")
const SPROUT := preload("res://skills/sprout/sprout.tscn")
const CARROT_PATCH := preload("res://skills/carrot_patch/carrot_patch.tscn")
const CARROT_RAIN := preload("res://skills/carrot_rain/carrot_rain.tscn")

var game: Game
var player: Player
var learning: Learning
var button: LearnButton
var screen: LearnScreen


func before_each() -> void:
	game = autofree(GameScene.instantiate()) as Game
	game.opening_level = GATE
	game.starting_skills = [CARROT_THROW]
	add_child(game)
	player = game.player
	learning = player.learning
	button = game.learn_button
	screen = game.learn_screen


func after_each() -> void:
	get_tree().paused = false


func _reach(level: int) -> void:
	player.character_level.current = level
	button._process(0.0)


func _card(title: String) -> LearnCard:
	for card: LearnCard in screen.get_node(^"%Cards").get_children():
		if card.title == title:
			return card
	return null


func _slot(slot: int) -> Button:
	return screen.get_node("%%Place/Tray/Cell%d" % slot) as Button


func _button_shows() -> bool:
	return (button.get_node(^"Group") as Control).visible


# Rules 1 and 2.
func test_each_checkpoint_lets_the_player_learn_one_of_all_that_are_open() -> void:
	assert_eq(learning.waiting(), 0)
	assert_eq(learning.open(), [] as Array[PackedScene])
	_reach(2)
	assert_eq(learning.waiting(), 1)
	assert_eq(learning.open(), [BURROW] as Array[PackedScene])
	learning.learn(BURROW, 1)
	assert_eq(learning.waiting(), 0)
	_reach(3)
	assert_eq(learning.waiting(), 1)
	assert_eq(learning.open(), [SPROUT, CARROT_PATCH] as Array[PackedScene])
	learning.learn(CARROT_PATCH, 2)
	assert_eq(learning.waiting(), 0, "one of the two")
	_reach(4)
	assert_eq(learning.waiting(), 0)
	_reach(5)
	assert_eq(learning.open(), [SPROUT, CARROT_RAIN] as Array[PackedScene], "what was passed over stays open")
	learning.learn(CARROT_RAIN, 3)
	_reach(7)
	assert_eq(learning.waiting(), 1)
	learning.learn(SPROUT, 4)
	_reach(50)
	assert_eq(learning.waiting(), 0, "nothing left")


# Rule 3.
func test_burrow_comes_first_whatever_the_character_level() -> void:
	_reach(5)
	assert_eq(learning.waiting(), 3)
	assert_eq(learning.open(), [BURROW] as Array[PackedScene])
	learning.learn(SPROUT, 1)
	assert_false(player.knows(SPROUT), "not open yet")
	learning.learn(BURROW, 1)
	assert_eq(learning.waiting(), 2)
	assert_eq(learning.open().size(), 3)


# Rule 9.
func test_a_skill_in_the_slot_makes_room() -> void:
	_reach(3)
	learning.learn(BURROW, 0)
	assert_eq(player.skill_bar.skill_in(0).title, "Burrow")
	assert_eq(player.skill_bar.skill_in(1).title, "Carrot Throw", "in the first empty slot")
	for slot in range(2, SkillBar.SLOTS):
		player.skill_bar.set_skill(slot, player.skills[0])
	learning.learn(SPROUT, 0)
	assert_eq(player.skill_bar.skill_in(0).title, "Sprout")
	for slot in range(1, SkillBar.SLOTS):
		assert_eq(player.skill_bar.skill_in(slot), player.skills[0], "full: Burrow stays in the drawer")


# Rule 11: an older Save, from when Skills came by Parcel, holds no word about Checkpoints.
func test_a_player_with_skills_already_keeps_them() -> void:
	player.start_with([CARROT_THROW, BURROW, SPROUT])
	_reach(5)
	assert_eq(learning.waiting(), 1)
	assert_eq(learning.open(), [CARROT_PATCH, CARROT_RAIN] as Array[PackedScene])
	_reach(4)
	assert_eq(learning.waiting(), 0)
	player.start_with([CARROT_THROW, BURROW, SPROUT, CARROT_RAIN])
	_reach(3)
	assert_eq(learning.waiting(), 0, "more than the level gives")


# Rules 6 and 13.
func test_the_button_shows_what_waits_once_the_chip_lands_on_it() -> void:
	assert_false(_button_shows())
	player.character_level.earn(5)
	button._process(0.0)
	assert_false(_button_shows(), "the chip is still to come")
	game.level_up._process(0.0)
	assert_true((game.level_up.get_node(^"%SkillChip") as Control).visible)
	game.level_up._process(LevelUp.LANDS)
	button._process(0.0)
	assert_true(_button_shows())
	assert_false((button.get_node(^"%Number") as Control).visible)
	player.character_level.earn(10)
	game.level_up._process(LevelUp.ENDS)
	game.level_up._process(LevelUp.ENDS)
	button._process(0.0)
	assert_true((button.get_node(^"%Number") as Control).visible, "two wait")


func test_a_level_without_a_checkpoint_has_no_chip_for_a_skill() -> void:
	learning.checkpoints = [learning.checkpoints[1]]
	player.character_level.earn(5)
	game.level_up._process(0.0)
	assert_false((game.level_up.get_node(^"%SkillChip") as Control).visible)


func test_a_second_finger_presses_the_button() -> void:
	_reach(2)
	for finger: int in [0, 1]:
		var touch := InputEventScreenTouch.new()
		touch.index = finger
		touch.pressed = true
		touch.position = button.at()
		button._input(touch)
		assert_eq(screen.visible, finger == 1, "the first finger is a click too")


# Rules 7 and 8.
func test_the_screen_learns_the_skill_as_it_goes_in_a_slot() -> void:
	_reach(3)
	learning.learn(BURROW, 1)
	button.pressed.emit()
	assert_true(screen.visible)
	assert_true(get_tree().paused)
	assert_eq((_card("Burrow").get_node(^"Tag/Margin/Text") as Label).text, "LEARNED")
	assert_eq((_card("Carrot Rain").get_node(^"Tag/Margin/Text") as Label).text, "LEVEL 5")
	assert_true(_card("Carrot Rain").disabled)
	assert_false(_card("Sprout").disabled)
	_card("Carrot Patch").pressed.emit()
	(screen.get_node(^"%Learn") as Button).pressed.emit()
	assert_true((screen.get_node(^"%Place") as Control).visible)
	screen.back()
	assert_true((screen.get_node(^"%Pick") as Control).visible, "one step back")
	assert_false(player.knows(CARROT_PATCH), "nothing learned yet")
	(screen.get_node(^"%Learn") as Button).pressed.emit()
	watch_signals(screen)
	_slot(3).pressed.emit()
	assert_signal_emitted(screen, "learned")
	assert_eq(player.skill_bar.skill_in(3).title, "Carrot Patch")
	assert_false(screen.visible)
	assert_false(get_tree().paused)
	button._process(0.0)
	assert_false(_button_shows(), "nothing waits any more")
	screen.open()
	assert_false(screen.visible, "nothing to learn")


func test_until_burrow_is_learned_the_others_say_so() -> void:
	_reach(3)
	screen.open()
	assert_eq((_card("Sprout").get_node(^"Tag/Margin/Text") as Label).text, "AFTER BURROW")


func test_pause_goes_back_and_does_not_open_the_pause_menu() -> void:
	_reach(2)
	screen.open()
	var press := InputEventAction.new()
	press.action = &"pause"
	press.pressed = true
	get_viewport().push_input(press)
	assert_false(screen.visible)
	assert_false(get_tree().paused, "the pause menu stayed closed")


# Rules 10 and 14.
func test_the_rocks_give_the_experience_still_missing() -> void:
	Console.execute("level " + ARCH)
	await wait_physics_frames(2)
	var level := game.world.get_child(1)
	player.character_level.earn(2)
	player.global_position = (level.get_node("AtRocks") as Node3D).global_position
	await wait_until(func() -> bool: return player.character_level.current == 2, 3.0)
	assert_eq(player.character_level.current, 2)
	assert_eq(player.character_level.experience, 0, "no more than was missing")
	assert_eq(learning.waiting(), 1)
	await wait_seconds(0.3)
	assert_eq(player.character_level.experience, 0, "never again")


func test_every_skill_of_a_checkpoint_has_its_card() -> void:
	for checkpoint in learning.checkpoints:
		for scene in checkpoint.skills:
			var skill: Skill = autofree(scene.instantiate())
			assert_ne(skill.description, "", skill.title)
			assert_not_null(skill.preview, skill.title)
			assert_not_null(skill.icon, skill.title)


func test_a_preview_that_stops_before_its_first_frame_leaves_a_usable_learn_card() -> void:
	_reach(2)
	screen.open()
	var card := _card("Burrow")
	var picture := card.get_node("Picture") as SkillPicture
	var film := card.get_node("Preview/%Player") as VideoStreamPlayer
	assert_true(film.is_playing())
	assert_false(picture.visible)
	film.stop()
	await wait_process_frames(2)
	assert_true(picture.is_visible_in_tree())
	assert_eq(picture.look, SkillPicture.Look.FULL)
	assert_false(card.disabled)


func test_a_drag_or_interruption_cannot_teach_a_skill_on_release() -> void:
	_reach(2)
	screen.learn_sound = null
	screen.open()
	screen._show_slots()
	await wait_process_frames(2)
	var at := _slot(1).get_global_rect().get_center()
	var move := Vector2(32, 0)
	Fixture.finger(self, at, true, true)
	Fixture.finger_moves(self, at + move, move, true)
	Fixture.finger(self, at, false, true)
	assert_false(player.knows(BURROW), "dragged, even though the pointer returned")
	Fixture.finger(self, at, true, true)
	screen.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	Fixture.finger(self, at, false, true)
	assert_false(player.knows(BURROW), "interrupted")
	Fixture.finger(self, at, true, true)
	Fixture.finger(self, at, false, true)
	assert_true(player.knows(BURROW), "a fresh tap still works")


func test_putting_a_skill_in_a_slot_plays_only_the_sound_of_learning() -> void:
	_reach(2)
	screen.open()
	screen._show_slots()
	watch_signals(Sounds)
	_slot(1).pressed.emit()
	assert_signal_emit_count(Sounds, "played", 1)
	assert_signal_emitted_with_parameters(Sounds, "played", [preload("res://sounds/learn.tres")])
