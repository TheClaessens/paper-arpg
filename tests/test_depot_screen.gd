extends GutTest

const Fixture := preload("res://tests/fixture.gd")
const DepotScene := preload("res://ui/depot_screen.tscn")

var player: Player
var progress: SaveGame
var depot: DepotScreen
var heard: Array[AudioStream] = []


func before_each() -> void:
	await wait_physics_frames(GameSounds.APART)
	heard.clear()
	Sounds.played.connect(_on_played)
	player = Fixture.player(self)
	progress = SaveGame.new()
	progress.act = 2
	var layer: CanvasLayer = add_child_autofree(CanvasLayer.new())
	layer.layer = 129
	depot = DepotScene.instantiate() as DepotScreen
	layer.add_child(depot)
	watch_signals(depot)


func after_each() -> void:
	Sounds.played.disconnect(_on_played)
	if Console.is_open():
		Console._toggle_panel()
	get_tree().paused = false
	await wait_process_frames(1) # discard the rebuilt buttons
	Appearance.forget_session()


func _on_played(sound: AudioStream) -> void:
	heard.append(sound)


func test_back_returns_to_the_depot_then_resumes_play() -> void:
	depot.open(player, progress)
	assert_true(get_tree().paused)
	assert_eq(get_viewport().gui_get_focus_owner(), _button("Journey"))
	_press("Journey")

	var back := InputEventAction.new()
	back.action = &"ui_cancel"
	back.pressed = true
	get_viewport().push_input(back, true)
	assert_true(_button("Journey").is_visible_in_tree())
	assert_true(get_tree().paused)
	get_viewport().push_input(back, true)
	assert_false(depot.visible)
	assert_false(get_tree().paused)
	assert_signal_emitted(depot, "closed")


func test_closing_the_workbench_under_the_open_console_releases_its_pause() -> void:
	depot.open(player, progress, DepotScreen.Page.WORKBENCH)
	Console._toggle_panel()
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	get_viewport().push_input(escape, true)
	assert_true(Console.is_open())
	assert_true(_button("SalvageTab").is_visible_in_tree())
	assert_signal_not_emitted(depot, "closed")

	depot.close() # Game closes the Depot before changing Levels.
	assert_false(depot.visible)
	assert_signal_emit_count(depot, "closed", 1)
	assert_true(get_tree().paused)
	await wait_process_frames(1)
	assert_true(get_tree().paused)

	Console._toggle_panel()
	assert_false(get_tree().paused)
	get_tree().paused = true # Start can reopen Pause in the same frame.
	await wait_process_frames(1)
	assert_true(get_tree().paused)


func test_the_route_offers_the_current_encounter_and_replays() -> void:
	progress.step = 1
	depot.open(player, progress)
	_press("Journey")
	assert_eq(get_viewport().gui_get_focus_owner(), _button("StopTwo"))
	assert_false(_button("StopOne").disabled)
	assert_true(_button("StopThree").disabled)
	_press("StopOne")
	assert_eq(_button("Fight").tooltip_text, "Replay")
	_press("Fight")
	assert_signal_emitted_with_parameters(depot, "depart", [0])
	assert_eq(progress.step, 1, "Game receives the choice without changing the saved route")
	assert_false(get_tree().paused)


func test_floodgate_requires_both_tier_one_clears_and_overprint_is_optional() -> void:
	progress.act = 4
	progress.clears = [1]
	progress.prints = 1
	depot.open(player, progress)
	_press("Journey")
	_press("Floodgate")
	assert_false(_button("OpenMap").is_visible_in_tree())
	_press("Tower")
	assert_true(_button("OpenMap").is_visible_in_tree())
	_press("Ferry")
	assert_true(_button("OpenMap").is_visible_in_tree())
	progress.clears.append(0)
	_press("Floodgate")
	assert_true(_button("Overprint").is_visible_in_tree())
	_press("Overprint")
	_press("OpenMap")
	assert_signal_emitted_with_parameters(depot, "map_chosen", [2, 3])
	assert_eq(progress.prints, 1, "Only Game spends the entry")


func test_plain_map_launches_without_gold() -> void:
	progress.act = 4
	player.satchel.gold = 0
	depot.open(player, progress)
	_press("Journey")
	_press("Express")
	assert_true(_button("OpenMap").disabled)
	_press("Plain")
	assert_false(_button("OpenMap").disabled)
	_press("OpenMap")
	assert_signal_emitted_with_parameters(depot, "map_chosen", [0, 0])


func test_trade_buys_a_loose_stamp_and_updates_gold() -> void:
	var card := (load("res://ui/loot_card.tscn") as PackedScene).instantiate() as LootCard
	card.player = player
	add_child_autofree(card)
	player.satchel.gold = 40
	depot.open(player, progress, DepotScreen.Page.TRADE)
	var purchase := _choice("Compass Stamp")
	assert_not_null(purchase)
	heard.clear()
	purchase.pressed.emit()
	assert_eq(heard, [preload("res://sounds/gold.tres")] as Array[AudioStream])
	assert_true(card._waiting.is_empty())
	assert_eq(player.satchel.gold, 0)
	assert_eq(player.satchel.stamps.count(Stamp.named(&"compass", 1)), 1)
	assert_eq((depot.get_node("%Gold") as Label).text, "0 Gold")
	assert_signal_emitted(depot, "changed")
	assert_true(_choice("Compass Stamp").disabled)


func test_a_stale_purchase_only_plays_a_refusal() -> void:
	player.satchel.gold = 40
	depot.open(player, progress, DepotScreen.Page.TRADE)
	var purchase := _choice("Compass Stamp")
	assert_false(purchase.disabled)
	player.satchel.gold = 0
	heard.clear()
	purchase.pressed.emit()
	assert_eq(heard, [preload("res://sounds/ui_refuse.tres")] as Array[AudioStream])
	assert_eq(player.satchel.gold, 0)
	assert_signal_not_emitted(depot, "changed")


func test_workbench_adds_one_rank_then_shows_the_receipt() -> void:
	player.satchel.gold = 50
	player.satchel.scrap = 2
	var gear := player.satchel.worn(GearPiece.Area.HEADWEAR)
	depot.open(player, progress, DepotScreen.Page.WORKBENCH)
	var upgrade := _choice("Upgrade · 25 Gold · 1 scrap")
	assert_not_null(upgrade)
	heard.clear()
	upgrade.pressed.emit()
	assert_eq(heard, [preload("res://sounds/point_spent.tres")] as Array[AudioStream])
	assert_eq(gear.ranks.size(), 1)
	assert_eq(player.satchel.gold, 25)
	assert_eq(player.satchel.scrap, 1)
	assert_null(_choice("Upgrade · 50 Gold · 2 scrap"))
	assert_not_null(_choice("Done"))
	assert_signal_emitted(depot, "changed")


func _button(name: String) -> DepotOption:
	return depot.get_node("%" + name) as DepotOption


func _press(name: String) -> void:
	var button := _button(name)
	assert_true(button.is_visible_in_tree())
	assert_false(button.disabled)
	button.pressed.emit()


func _choice(title: String) -> DepotOption:
	for node in depot.find_children("*", "Button", true, false):
		var option := node as DepotOption
		if option and option.tooltip_text.nocasecmp_to(title) == 0 and option.is_visible_in_tree():
			return option
	return null


func test_trade_confirms_the_selected_spare_and_keeps_its_stamp() -> void:
	var gear := Fixture.gear(player, &"zombie", Rarity.Tier.COMMON, 1)
	var stamp := Stamp.named(&"compass", 1)
	gear.stamps[0] = stamp
	gear.affixes[Affix.named(&"sharp")] = 8
	depot.open(player, progress, DepotScreen.Page.TRADE)
	_choice(gear.title()).pressed.emit()
	_choice("Cancel").pressed.emit()
	assert_has(player.satchel.gear, gear)
	_choice(gear.title()).pressed.emit()
	heard.clear()
	_choice("Sell · 25 Gold").pressed.emit()
	assert_eq(heard, [preload("res://sounds/gold.tres")] as Array[AudioStream])
	assert_does_not_have(player.satchel.gear, gear)
	assert_has(player.satchel.stamps, stamp)
	assert_eq(player.satchel.gold, 25)
	assert_signal_emit_count(depot, "changed", 1)


func test_salvage_cancellation_does_not_sound_like_a_transaction() -> void:
	var spare := Fixture.gear(player, &"zombie")
	depot.open(player, progress, DepotScreen.Page.WORKBENCH)
	_press("SalvageTab")
	_choice(spare.title()).pressed.emit()
	heard.clear()
	_choice("Cancel").pressed.emit()
	assert_does_not_have(heard, preload("res://sounds/ribbon_tear.tres"))
	assert_has(player.satchel.gear, spare)
	_choice(spare.title()).pressed.emit()
	heard.clear()
	_choice("Salvage · 1 scrap").pressed.emit()
	assert_eq(heard, [preload("res://sounds/ribbon_tear.tres")] as Array[AudioStream])
	assert_does_not_have(player.satchel.gear, spare)


func test_fitting_a_stamp_and_crafting_a_power_have_their_own_sound() -> void:
	progress.act = 3
	player.satchel.gold = 60
	var gear := player.satchel.worn(GearPiece.Area.HEADWEAR)
	gear.stamps.append(null)
	player.satchel.gain(Stamp.named(&"compass", 1))
	depot.open(player, progress, DepotScreen.Page.WORKBENCH)
	_press("SocketsTab")
	heard.clear()
	_choice("Insert Compass Stamp · Grade 1 ×1").pressed.emit()
	assert_eq(heard, [preload("res://sounds/stick.tres")] as Array[AudioStream])
	_press("PowersTab")
	heard.clear()
	_choice("Craft · 60 Gold").pressed.emit()
	assert_eq(heard, [preload("res://sounds/equip.tres")] as Array[AudioStream])
	assert_eq(player.satchel.power, &"shell")
