class_name DepotScreen
extends Control
## The Depot's menu: a campaign route, the Map device, Trade and the Workbench. Travel choices
## report to Game, which validates and saves the departure before spending a Seal or Overprint.

signal closed
signal changed
signal depart(encounter: int)
signal map_chosen(destination: int, seal: int)
signal talk

enum Page { HOME, ROUTE, MAPS, TRADE, WORKBENCH }

const BOSSES := [["Hookjaw", "Breakwater", "Mooring Crab"], ["The Cutter", "The Binder", "Blind Press"]]
const LOCATIONS := [["Net Sheds", "Tide Steps", "Ferry Basin"], ["Route Archive", "Survey Walk", "Signal Tower"]]
const LESSONS := [
	["Lead the hook into a post.", "Follow the gap in the wave.", "Alternate posts. Save Burrow for the second wave."],
	["Cross the first lane after the cut.", "Cross each row and column after it falls.", "Stay inside the frame. Cross a lane after it folds."],
]
const POSTMASTER := [
	"The ferry’s stuck. Free the cable at the basin.",
	"The press has jammed. Bring me the chart from the tower.",
	"The chart fits. Pick a map and a seal.",
]
const MAP_BOSSES := ["Mooring Crab", "Blind Press", "Mooring Crab · Folding lanes"]
const MAP_REWARDS := ["Clockwork tail", "Compass stamp", "Socketed paw"]
const SEAL_EFFECTS := [
	"Free entry", "+20% boss speed\nExtra Compass stamp",
	"−25% boss health\n+35% boss damage\nExtra socketed paw",
	"+20% boss speed\n+35% boss damage\nExtra Clover stamp",
]
const LETTER := preload("res://standin_art/fox_gear/gear/return-to-sender.png")
const SEAL := preload("res://standin_art/rounds/wax_seal.png")
const SIGN := preload("res://standin_art/rounds/sign.png")
const CHEST := preload("res://standin_art/loot/chest-open.png")
const WORKBENCH := preload("res://standin_art/fox_gear/gear/postmark-paw.png")
const PORTRAIT := preload("res://standin_art/briar/portraits/bunny_neutral.png")

var _player: Player
var _progress: SaveGame
var _page := Page.HOME
var _encounter := 0
var _destination := 0
var _seal := 0
var _by_pointer := true

@onready var _frame: Control = %Frame
@onready var _back: Button = %Back
@onready var _heading: Label = %Heading
@onready var _gold: Label = %Gold
@onready var _status: Label = %Status
@onready var _hints: ControllerHints = %Hints
@onready var _home: Control = %Home
@onready var _journey: DepotOption = %Journey
@onready var _route: Control = %Route
@onready var _stops: Array[DepotOption] = [%StopOne as DepotOption, %StopTwo as DepotOption, %StopThree as DepotOption]
@onready var _maps: Control = %Maps
@onready var _pins: Array[DepotOption] = [%Ferry as DepotOption, %Tower as DepotOption, %Floodgate as DepotOption]
@onready var _seals: Array[DepotOption] = [%Plain as DepotOption, %Express as DepotOption, %Fragile as DepotOption, %Overprint as DepotOption]
@onready var _counter: DepotCounter = %Counter


func _ready() -> void:
	_back.pressed.connect(back)
	_journey.pressed.connect(_journey_pressed)
	(%TradeChoice as Button).pressed.connect(_show.bind(Page.TRADE))
	(%WorkbenchChoice as Button).pressed.connect(_show.bind(Page.WORKBENCH))
	(%TalkChoice as Button).pressed.connect(_talk_pressed)
	(%Fight as Button).pressed.connect(_depart_pressed)
	(%OpenMap as Button).pressed.connect(_map_pressed)
	for index in _stops.size():
		_stops[index].pressed.connect(_pick_encounter.bind(index))
	for index in _pins.size():
		_pins[index].pressed.connect(_pick_destination.bind(index))
	for index in _seals.size():
		_seals[index].pressed.connect(_pick_seal.bind(index))
	_counter.changed.connect(_counter_changed)
	_counter.message.connect(show_status)
	get_viewport().size_changed.connect(_layout)
	_layout()
	set_process(false)


func open(player: Player, progress: SaveGame, initial_page := Page.HOME) -> void:
	if Console.is_open():
		return
	_player = player
	_progress = progress
	_encounter = clampi(progress.step, 0, 2)
	_destination = 0
	_seal = 0
	get_tree().paused = true
	show()
	_show(initial_page)


func close() -> void:
	if not visible:
		return
	hide()
	if Console.is_open():
		# The Console restores the pause it found, so release the Depot's pause once it closes.
		set_process(true)
	else:
		get_tree().paused = false
	closed.emit()


func _process(_delta: float) -> void:
	if not Console.is_open():
		set_process(false)
		get_tree().paused = false


func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER


func back() -> void:
	if Console.is_open():
		return
	if _page in [Page.TRADE, Page.WORKBENCH] and _counter.back(_by_pointer):
		return
	if _page == Page.HOME:
		close()
	else:
		_show(Page.HOME)


func _input(event: InputEvent) -> void:
	if not visible or Console.is_open():
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_by_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_by_pointer = false
	if event.is_action(&"ui_cancel") or event.is_action(&"pause"):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			back()


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_frame.position = inside.position
	_frame.size = inside.size


func _show(page: Page) -> void:
	_page = page
	_home.visible = page == Page.HOME
	_route.visible = page == Page.ROUTE
	_maps.visible = page == Page.MAPS
	_counter.visible = page in [Page.TRADE, Page.WORKBENCH]
	_gold.text = "%d Gold" % _player.satchel.gold
	_back.tooltip_text = "Close" if page == Page.HOME else "Back to Depot"
	match page:
		Page.HOME:
			_heading.text = "Depot"
			_show_home()
			_journey.grab_focus(_by_pointer)
		Page.ROUTE:
			_heading.text = "Act II" if _progress.act == 2 else "Act III"
			_show_route()
			_stops[_encounter].grab_focus(_by_pointer)
		Page.MAPS:
			_heading.text = "Map device"
			_show_maps()
			_pins[_destination].grab_focus(_by_pointer)
		Page.TRADE, Page.WORKBENCH:
			_heading.text = "Trade" if page == Page.TRADE else "Workbench"
			_counter.open(_player.satchel, _progress.act, page == Page.TRADE, _by_pointer)


func _show_home() -> void:
	(%PostmasterLine as Label).text = POSTMASTER[clampi(_progress.act - 2, 0, 2)]
	if _progress.act < 4:
		var act_index := clampi(_progress.act - 2, 0, 1)
		var heading := "Act II · The ferry" if act_index == 0 else "Act III · The tower"
		_journey.show_choice(heading, BOSSES[act_index][clampi(_progress.step, 0, 2)] as String, LETTER, &"red_dark", false)
		show_status("%d / 2 mini-bosses" % _progress.step)
	else:
		_journey.show_choice("Map device", "%d / 3 cleared" % _progress.clears.size(), SIGN, &"red_dark", false)
		show_status("Campaign complete")
	(%TradeChoice as DepotOption).show_choice("Trade", "Buy and sell", CHEST, &"teal", false)
	(%WorkbenchChoice as DepotOption).show_choice("Workbench", "Upgrade · Salvage · Sockets", WORKBENCH, &"indigo", false)
	(%TalkChoice as DepotOption).show_choice("Talk", "Postmaster", PORTRAIT, &"paper", false)


func _journey_pressed() -> void:
	_show(Page.ROUTE if _progress.act < 4 else Page.MAPS)


func _pick_encounter(index: int) -> void:
	_encounter = index
	_show_route()


func _show_route() -> void:
	var act_index := clampi(_progress.act - 2, 0, 1)
	for index in _stops.size():
		var state := "Cleared" if index < _progress.step else "Locked" if index > _progress.step else "Mini-boss" if index < 2 else "Act boss"
		var face := &"yellow" if index == _encounter else &"paper" if index < 2 else &"red_dark"
		_stops[index].show_choice(BOSSES[act_index][index] as String,
			"%s · %s" % [LOCATIONS[act_index][index], state], LETTER if index < 2 else SEAL, face, index > _progress.step)
	(%Location as Label).text = LOCATIONS[act_index][_encounter] as String
	(%Boss as Label).text = BOSSES[act_index][_encounter] as String
	(%Lesson as Label).text = LESSONS[act_index][_encounter] as String
	var replay := _encounter < _progress.step
	var reward := "%d Gold · %d scrap" % [Campaign.gold(_encounter, replay), Campaign.scrap(_encounter, replay)]
	if _encounter == 2:
		reward += "\n" + ("Shell recipe · Rank 3" if act_index == 0 else "Echo recipe · Map device")
	(%Reward as Label).text = reward
	(%Fight as DepotOption).show_choice("Replay" if replay else "Depart", "", null, &"red_dark", false)
	show_status("")


func _depart_pressed() -> void:
	if Console.is_open() or _encounter > _progress.step:
		return
	close()
	depart.emit(_encounter)


func _talk_pressed() -> void:
	if Console.is_open():
		return
	close()
	talk.emit()


func _pick_destination(destination: int) -> void:
	_destination = destination
	if _destination != MapRun.Place.FLOODGATE and _seal == MapRun.Seal.OVERPRINT:
		_seal = 0
	_show_maps()


func _pick_seal(seal: int) -> void:
	_seal = seal
	_show_maps()


func _floodgate_open() -> bool:
	return MapRun.Place.FERRY in _progress.clears and MapRun.Place.TOWER in _progress.clears


func _show_maps() -> void:
	var locked := _destination == MapRun.Place.FLOODGATE and not _floodgate_open()
	for index in _pins.size():
		var status := "Cleared" if index in _progress.clears else "Tier 1" if index < MapRun.Place.FLOODGATE else "Tier 2" if _floodgate_open() else "Locked"
		_pins[index].show_choice(MapRun.DESTINATIONS[index] as String, status, null,
			&"yellow" if index == _destination else &"indigo", false)
	(%Clears as Label).text = "%d / 3 cleared" % _progress.clears.size()
	(%MapTitle as Label).text = MAP_BOSSES[_destination] as String
	var attempt := MapRun.new(_destination, _seal)
	var print_reward := " · Overprint" if attempt.is_floodgate() and _seal != MapRun.Seal.OVERPRINT else ""
	(%MapReward as Label).text = "%d Gold · %d scrap · %s%s" % [
		MapRun.GOLD[_destination], 2 * attempt.tier(), MAP_REWARDS[_destination], print_reward,
	]
	(%MapReward as Label).visible = not locked
	(%MapLock as Label).visible = locked
	(%Seals as Control).visible = not locked
	var seal_effect := %SealEffect as Label
	seal_effect.visible = not locked
	seal_effect.text = SEAL_EFFECTS[_seal] as String
	for index in _seals.size():
		_seals[index].visible = index != MapRun.Seal.OVERPRINT or (attempt.is_floodgate() and _progress.prints > 0)
		var cost := "%d Gold" % MapRun.COSTS[index] if index < MapRun.Seal.OVERPRINT else "×%d" % _progress.prints
		_seals[index].show_choice("%s · %s" % [MapRun.SEALS[index], cost], "", null,
			&"yellow" if index == _seal else &"paper", false)
	var launch := %OpenMap as DepotOption
	launch.visible = not locked
	var price := "1 Overprint" if _seal == MapRun.Seal.OVERPRINT else "%d Gold" % MapRun.COSTS[_seal]
	launch.show_choice("Open map · %s" % price, "", null, &"red_dark", not attempt.available(_progress, _player.satchel.gold))
	show_status("One attempt. Seals are spent on entry.")


func _map_pressed() -> void:
	if Console.is_open() or not MapRun.new(_destination, _seal).available(_progress, _player.satchel.gold):
		return
	map_chosen.emit(_destination, _seal)


func _counter_changed() -> void:
	_gold.text = "%d Gold" % _player.satchel.gold
	changed.emit()


func show_status(words: String) -> void:
	_status.text = words
