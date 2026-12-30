extends GutTest
## The Tips: which one is wanted, what ends it, and what its arrows point at in the pause menu.

const Fixture := preload("res://tests/fixture.gd")
const GameScene := preload("res://scenes/game.tscn")
const GATE := preload("res://scenes/first_act/garden_gate.tscn")
const BURROW := preload("res://skills/burrow/burrow.tscn")
const SPROUT := preload("res://skills/sprout/sprout.tscn")

var game: Game
var tips: Tips
var player: Player
var menu: PauseMenu


func before_each() -> void:
	game = autofree(GameScene.instantiate()) as Game
	game.opening_level = GATE
	game.starting_skills = [preload("res://skills/carrot_throw/carrot_throw.tscn")]
	add_child(game)
	tips = game.tips
	player = game.player
	menu = game.pause_menu


func after_each() -> void:
	get_tree().paused = false
	Settings.set_value(&"tips", true)


func _finish_first(count: int) -> void:
	for tip: Tips.Tip in Tips.Tip.values().slice(0, count):
		tips.finish(tip)


func test_it_starts_with_walking_and_goes_on_to_throwing() -> void:
	assert_eq(tips.wanted(), Tips.Tip.WALK)
	tips.finish(Tips.Tip.WALK)
	assert_eq(tips.wanted(), Tips.Tip.THROW)
	player.skill_activated.emit(0)
	assert_eq(tips.wanted(), -1, "nothing more to teach yet")


func test_a_tap_on_the_plate_skips_it() -> void:
	tips._process(0.1)
	assert_true((tips.get_node(^"Plate") as Control).visible)
	(tips.get_node(^"Plate") as Button).pressed.emit()
	assert_true(tips.is_done(Tips.Tip.WALK))


func test_the_setting_takes_them_away() -> void:
	Settings.set_value(&"tips", false)
	assert_eq(tips.wanted(), -1)


func test_none_outside_the_act() -> void:
	tips.teaches = false
	assert_eq(tips.wanted(), -1)


func test_the_arrows_lead_to_the_first_point_and_leave_the_choice_open() -> void:
	_finish_first(5)
	player.build.points = 1
	assert_eq(tips.wanted(), Tips.Tip.SPEND_POINT)
	assert_eq(menu.targets(Tips.Tip.SPEND_POINT), [menu.get_node(^"%Pause")] as Array[Control], "the way in")
	tips._process(5.0)
	var pointed_at: Array[Control] = tips.get("_targets")
	assert_eq(pointed_at, [menu.get_node(^"%Pause")] as Array[Control], "and its arrow points there")
	menu.open()
	assert_eq(menu.targets(Tips.Tip.SPEND_POINT), [menu.get_node(^"%SkillBarTag")] as Array[Control])
	(menu.get_node(^"%SkillBarTag") as Button).pressed.emit()
	var ways := menu.targets(Tips.Tip.SPEND_POINT)
	assert_eq(ways.size(), 1)
	(ways[0] as Button).pressed.emit()
	var nodes := menu.targets(Tips.Tip.SPEND_POINT)
	assert_gt(nodes.size(), 1, "the opening is a choice")
	(nodes[0] as Button).pressed.emit()
	(menu.targets(Tips.Tip.SPEND_POINT)[0] as Button).pressed.emit()
	assert_eq(player.build.points, 0)
	tips._process(0.1)
	assert_true(tips.is_done(Tips.Tip.SPEND_POINT))


func test_the_arrows_lead_to_the_first_gear_and_its_first_stamp() -> void:
	_finish_first(6)
	Fixture.gear(player, &"postmark", Rarity.Tier.COMMON, 1)
	player.satchel.gain(Stamp.named(&"thorn", 1))
	assert_eq(tips.wanted(), Tips.Tip.WEAR_GEAR)
	menu.open()
	(menu.targets(Tips.Tip.WEAR_GEAR)[0] as Button).pressed.emit()
	(menu.targets(Tips.Tip.WEAR_GEAR)[0] as Button).pressed.emit()
	tips._process(0.1)
	assert_true(tips.is_done(Tips.Tip.WEAR_GEAR))
	assert_eq(tips.wanted(), Tips.Tip.STICK_STAMP)
	await wait_process_frames(3) # the updated comparison has placed its Sockets in the scroll
	var sockets := menu.targets(Tips.Tip.STICK_STAMP)
	assert_eq(sockets.size(), 1)
	if sockets.is_empty():
		return
	var scroll := menu.get_node("%GearScreen/%About") as ScrollContainer
	assert_true(scroll.get_global_rect().encloses(sockets[0].get_global_rect()))
	(sockets[0] as Button).pressed.emit()
	(menu.targets(Tips.Tip.STICK_STAMP)[0] as Button).pressed.emit()
	tips._process(0.1)
	assert_true(tips.is_done(Tips.Tip.STICK_STAMP))


# The Tips look through the Satchel only after it changed, so these look before each change too.
func test_the_gear_tips_follow_each_change_of_the_satchel() -> void:
	var satchel := player.satchel
	_finish_first(6)
	tips._process(0.1)
	assert_eq(tips.wanted(), -1, "nothing found yet")
	var paw := Fixture.gear(player, &"postmark", Rarity.Tier.COMMON, 1)
	assert_eq(tips.wanted(), Tips.Tip.WEAR_GEAR)
	tips._process(0.1)
	assert_false(tips.is_done(Tips.Tip.WEAR_GEAR), "found, not worn")
	satchel.wear(paw)
	tips._process(0.1)
	assert_true(tips.is_done(Tips.Tip.WEAR_GEAR))
	assert_eq(tips.wanted(), -1, "no Stamp yet")
	satchel.gain(Stamp.named(&"thorn", 1))
	satchel.gain(Stamp.named(&"heart", 1))
	assert_eq(tips.wanted(), Tips.Tip.STICK_STAMP)
	satchel.stick(paw, satchel.stamps[0])
	assert_eq(tips.wanted(), -1, "no empty Gear Socket")
	satchel.take_out(paw, 0)
	assert_eq(tips.wanted(), Tips.Tip.STICK_STAMP, "empty again")
	tips._process(0.1)
	assert_false(tips.is_done(Tips.Tip.STICK_STAMP), "none is stuck now")
	satchel.stick(paw, satchel.stamps[0])
	tips._process(0.1)
	assert_true(tips.is_done(Tips.Tip.STICK_STAMP))


func test_a_loaded_satchel_ends_the_gear_tips_it_did() -> void:
	var satchel := player.satchel
	var paw := Fixture.gear(player, &"postmark", Rarity.Tier.COMMON, 1)
	satchel.wear(paw)
	satchel.gain(Stamp.named(&"thorn", 1))
	satchel.stick(paw, satchel.stamps[0])
	var data := satchel.save_data()
	satchel.start_anew()
	_finish_first(6)
	tips._process(0.1)
	assert_eq(tips.wanted(), -1)
	satchel.load_data(data)
	tips._process(0.1)
	assert_true(tips.is_done(Tips.Tip.WEAR_GEAR))
	assert_true(tips.is_done(Tips.Tip.STICK_STAMP))


func test_a_new_list_of_done_tips_gets_what_was_done_before() -> void:
	var paw := Fixture.gear(player, &"postmark")
	player.satchel.wear(paw)
	tips._process(0.1)
	tips.done = ["STICK_STAMP"] # as the game scene hands over the Save's
	tips._process(0.1)
	assert_true(tips.is_done(Tips.Tip.WEAR_GEAR), "the Satchel didn't change, and it is still worn")


func test_learning_is_taught_as_the_first_skill_waits() -> void:
	_finish_first(2)
	assert_eq(tips.wanted(), -1)
	player.character_level.current = 2
	assert_eq(tips.wanted(), Tips.Tip.LEARN)
	game.learn_button._process(0.0)
	assert_eq(game.learn_button.targets().size(), 1)
	player.learning.learn(BURROW, 1)
	assert_eq(tips.wanted(), Tips.Tip.BURROW)
	tips._process(0.1)
	assert_true(tips.is_done(Tips.Tip.LEARN))


func test_burrow_in_the_main_slot_is_taught_too() -> void:
	_finish_first(3)
	player.learn(BURROW)
	player.skill_bar.set_skill(0, player.skills.back() as Skill)
	tips._process(0.1)
	assert_true(tips.visible)
	player.skill_activated.emit(0)
	assert_true(tips.is_done(Tips.Tip.BURROW))


func test_burrow_is_taught_as_it_arrives() -> void:
	_finish_first(3)
	player.learn(BURROW)
	assert_eq(tips.wanted(), Tips.Tip.BURROW)
	player.skill_activated.emit(1)
	assert_true(tips.is_done(Tips.Tip.BURROW))


func test_picking_up_is_taught_once_something_lies_there() -> void:
	_finish_first(4)
	assert_eq(tips.wanted(), -1)
	var drop: Drop = Drops.DropScene.instantiate()
	drop.item = Stamp.named(&"thorn", 1)
	drop.position = player.global_position + Vector3(4.0, 0.0, 0.0)
	add_child_autofree(drop)
	assert_eq(tips.wanted(), Tips.Tip.PICK_UP)
	assert_eq(menu.targets(Tips.Tip.PICK_UP), [] as Array[Control], "not near yet")
	drop.position = player.global_position + Vector3(0.5, 0.0, 0.0)
	player.pick_up.look()
	menu.hud.pick_up._process(0.0)
	assert_eq(menu.targets(Tips.Tip.PICK_UP), [menu.hud.pick_up] as Array[Control])
	player.pick_up.take()
	assert_true(tips.is_done(Tips.Tip.PICK_UP))


func test_opening_the_skill_bar_ends_its_tip() -> void:
	_finish_first(5)
	player.learn(BURROW)
	player.learn(SPROUT)
	assert_eq(tips.wanted(), Tips.Tip.SKILL_BAR)
	menu.open()
	(menu.targets(Tips.Tip.SKILL_BAR)[0] as Button).pressed.emit()
	tips._process(0.1)
	assert_true(tips.is_done(Tips.Tip.SKILL_BAR))


func test_the_first_visit_guides_a_spare_skill_to_an_empty_slot_only_once() -> void:
	_finish_first(8)
	player.learn(BURROW)
	player.learn(SPROUT)
	player.skill_bar.set_skill(1, null)
	menu.open()
	(menu.targets(Tips.Tip.SKILL_BAR)[0] as Button).pressed.emit()
	await wait_process_frames(2)
	var view := menu.get_node("%SkillBarView") as SkillBarView
	var arrows: Array[Control] = tips.get("_targets")
	assert_eq(arrows.size(), 1)
	if arrows.is_empty():
		return
	assert_true(arrows[0] is SkillTile)
	(arrows[0] as Button).pressed.emit()
	tips._process(0.1)
	var empty := view.get_node("Fan/Cell1") as Button
	arrows = tips.get("_targets")
	assert_eq(arrows, [empty] as Array[Control])
	empty.pressed.emit()
	tips._process(0.1)
	assert_eq(player.skill_bar.skill_in(1), view.selected)
	arrows = tips.get("_targets")
	assert_eq(arrows, [] as Array[Control])
	menu.back()
	(menu.targets(Tips.Tip.SKILL_BAR)[0] as Button).pressed.emit()
	tips._process(0.1)
	arrows = tips.get("_targets")
	assert_eq(arrows, [] as Array[Control])


func test_what_was_done_is_kept_in_the_save() -> void:
	var was := SaveGame.path
	SaveGame.path = "user://test_tips.json"
	var save := SaveGame.new()
	save.tips.append("WALK")
	assert_eq(save.write(), OK)
	assert_eq(SaveGame.read().tips, ["WALK"] as Array[String])
	DirAccess.remove_absolute(SaveGame.path)
	SaveGame.path = was
