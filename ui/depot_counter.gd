class_name DepotCounter
extends VBoxContainer
## Trade and Workbench pages. Lists are drawn from the actual Satchel; Workbench checks each action.

signal changed
signal message(words: String)

enum Tab { UPGRADE, SALVAGE, SOCKETS, POWERS }

const Option := preload("res://ui/depot_option.tscn")
const PAW := preload("res://standin_art/fox_gear/gear/zombie-hare-paw.png")
const TAIL := preload("res://standin_art/fox_gear/gear/clockwork-tail.png")
const SHELL := preload("res://standin_art/rounds/wax_seal.png")
const ECHO := preload("res://standin_art/fox_gear/gear/postmark-paw.png")
const TAB_WORDS := ["Upgrade", "Salvage", "Sockets", "Boss powers"]
const AREAS: Array[GearPiece.Area] = [GearPiece.Area.CASTING_PAW, GearPiece.Area.HEADWEAR, GearPiece.Area.BACK]

@export var trade_sound: AudioStream
@export var rank_sound: AudioStream
@export var salvage_sound: AudioStream
@export var fit_sound: AudioStream
@export var lift_sound: AudioStream
@export var press_sound: AudioStream
@export var power_sound: AudioStream
@export var refuse_sound: AudioStream

var _satchel: Satchel
var _bench: Workbench
var _act := 2
var _trade := false
var _tab := Tab.UPGRADE
var _area := GearPiece.Area.CASTING_PAW
var _rank := 0
var _choice := 0
var _socket := 0
var _confirmation := false
var _receipt := false

@onready var _tabs: HBoxContainer = %WorkbenchTabs
@onready var _tab_buttons: Array[DepotOption] = [
	%UpgradeTab as DepotOption, %SalvageTab as DepotOption, %SocketsTab as DepotOption, %PowersTab as DepotOption,
]
@onready var _left: VBoxContainer = %CounterChoices
@onready var _right: VBoxContainer = %CounterDetails


func _ready() -> void:
	for index in _tab_buttons.size():
		_tab_buttons[index].pressed.connect(_pick_tab.bind(index))


func open(satchel: Satchel, act: int, trade: bool, by_pointer: bool) -> void:
	_satchel = satchel
	_bench = Workbench.new(satchel, act)
	_act = act
	_trade = trade
	_tab = Tab.UPGRADE
	_area = GearPiece.Area.CASTING_PAW
	for area in AREAS:
		if _satchel.worn(area):
			_area = area
			break
	_choose_gear(_area)
	_focus(by_pointer)


func back(by_pointer: bool) -> bool:
	if not _confirmation and not _receipt:
		return false
	_refresh()
	_focus(by_pointer)
	return true


func _pick_tab(index: Tab) -> void:
	_tab = index
	_choose_gear(_area)


func _choose_gear(area: GearPiece.Area) -> void:
	_area = area
	var worn := _satchel.worn(_area)
	_rank = mini(worn.ranks.size(), Gear.MAX_RANKS - 1) if worn else 0
	_choice = 1 - worn.ranks[_rank] if worn and _rank < worn.ranks.size() else 0
	_socket = 0
	_refresh()


func _pick_rank(index: int, worn: Gear) -> void:
	_rank = index
	_choice = 1 - worn.ranks[index] if index < worn.ranks.size() else 0
	_refresh()


func _pick_stat(choice: int) -> void:
	_choice = choice
	_refresh()


func _pick_socket(index: int) -> void:
	_socket = index
	_refresh()


func _refresh(error := "") -> void:
	_confirmation = false
	_receipt = false
	var focused := get_viewport().gui_get_focus_owner() as DepotOption
	var focused_title := focused.tooltip_text if focused and is_ancestor_of(focused) else ""
	var show_focus := focused != null and focused.has_focus(true)
	_rebuild()
	if not focused_title.is_empty() and not _restore_focus(focused_title, not show_focus):
		_focus(not show_focus)
	message.emit(error if error else "%d scrap" % _satchel.scrap)


func _restore_focus(title: String, by_pointer: bool) -> bool:
	for node in find_children("*", "Button", true, false):
		var button := node as DepotOption
		if button and button.tooltip_text == title and button.is_visible_in_tree() and not button.disabled:
			button.grab_focus(by_pointer)
			return true
	return false


func _rebuild() -> void:
	_clear(_left)
	_clear(_right)
	_tabs.visible = not _trade
	if _trade:
		_show_trade()
		return
	for index in _tab_buttons.size():
		_tab_buttons[index].show_choice(TAB_WORDS[index] as String, "", null,
			&"yellow" if index == _tab else &"indigo", false)
	match _tab:
		Tab.UPGRADE:
			_show_worn()
			_show_upgrade()
		Tab.SALVAGE:
			_show_salvage()
		Tab.SOCKETS:
			_show_worn()
			_show_sockets()
		Tab.POWERS:
			_show_powers()


func _focus(by_pointer: bool) -> void:
	if not _trade:
		_tab_buttons[_tab].grab_focus(by_pointer)
		return
	for child in _left.get_children():
		var button := child as DepotOption
		if button and not button.disabled:
			button.grab_focus(by_pointer)
			return
	for child in _right.get_children():
		var button := child as DepotOption
		if button and not button.disabled:
			button.grab_focus(by_pointer)
			return


func _show_trade() -> void:
	_label(_left, "Buy", &"PaperHeading")
	var compass := Stamp.named(&"compass", 1)
	_product(&"compass", compass.title, compass.line, compass.texture)
	_product(&"paw", "Zombie hare paw", "1 Socket", PAW)
	_product(&"tail", "Tail upgrade", "+6% move speed", TAIL)
	_label(_right, "Sell", &"PaperHeading")
	for gear in _satchel.gear:
		if _bench.can_spare(gear):
			var price := Workbench.sale_price(gear)
			_option(_right, gear.title(), "Sell · %d Gold" % price, gear.piece.texture,
				_sell.bind(gear), &"paper")
	for stamp in _loose_stamps():
		_transaction(_right, _stamp_title(stamp), "Sell · %d Gold" % Workbench.sale_price(stamp),
			stamp.texture, _bench.sell.bind(stamp), trade_sound, &"paper")
	if _right.get_child_count() == 1:
		_label(_right, "No Spares or loose Stamps.")


func _product(id: StringName, title: String, detail: String, image: Texture2D) -> void:
	var price: int = Workbench.PRICES[id]
	var owned := id == &"tail" and _satchel.tail_upgrade
	_transaction(_left, title, "Equipped" if owned else "%s · %d Gold" % [detail, price], image,
		_bench.buy.bind(id), trade_sound, &"teal", owned or _satchel.gold < price)


func _sell(gear: Gear) -> void:
	_confirm("Sell %s?" % gear.title(), _details(gear), "Sell · %d Gold" % Workbench.sale_price(gear),
		_bench.sell.bind(gear), trade_sound)


static func _details(gear: Gear) -> String:
	var lines := gear.stat_lines()
	if gear.stamps.size() > 0:
		lines.append("Sockets · %d" % gear.stamps.size())
		for stamp in gear.stamps:
			if stamp:
				lines.append("Return %s" % stamp.title)
	return "\n".join(lines)


func _show_worn() -> void:
	for area in AREAS:
		var gear := _satchel.worn(area)
		if gear:
			var title := "%s +%d" % [gear.title(), gear.ranks.size()] if _tab == Tab.UPGRADE and not gear.ranks.is_empty() else gear.title()
			_option(_left, title, "Equipped", gear.piece.texture,
				_choose_gear.bind(area), &"yellow" if area == _area else &"paper")
	if _left.get_child_count() == 0:
		_label(_left, "No Gear equipped.")


func _show_upgrade() -> void:
	var worn := _satchel.worn(_area)
	if worn == null:
		_label(_right, "Choose equipped Gear.")
		return
	_label(_right, worn.title(), &"PaperHeading")
	var ranks := HBoxContainer.new()
	_right.add_child(ranks)
	for index in Gear.MAX_RANKS:
		var text := "%d · %s" % [index + 1,
			worn.rank_name(worn.ranks[index]) if index < worn.ranks.size() else "Add" if index == worn.ranks.size() else "—"]
		_option(ranks, text, "", null, _pick_rank.bind(index, worn),
			&"yellow" if index == _rank else &"paper", index > worn.ranks.size())
	var choices := HBoxContainer.new()
	_right.add_child(choices)
	for index in 2:
		_option(choices, worn.rank_name(index), "", null, _pick_stat.bind(index),
			&"teal" if index == _choice else &"paper")
	_label(_right, worn.rank_preview(_rank, _choice))
	var action := "Replace · %d Gold" % Workbench.REPLACE
	if _rank == worn.ranks.size():
		action = "Upgrade · %d Gold · %d scrap" % [Workbench.GOLD[_rank], _rank + 1]
	var error := _bench.upgrade_error(worn, _rank, _choice)
	var button := _option(_right, action, error, null, _upgrade.bind(worn), &"red_dark", not error.is_empty())
	button.add_to_group(GameMenuSounds.OWN_SOUND)


func _upgrade(gear: Gear) -> void:
	if Console.is_open():
		return
	var hidden_focus := _hidden_focus()
	var error := _bench.upgrade(gear, _rank, _choice)
	if error:
		Sounds.play(refuse_sound)
		_refresh(error)
		return
	_receipt = true
	_clear(_right)
	_label(_right, gear.title(), &"PaperHeading")
	_label(_right, "Rank %d" % gear.ranks.size())
	_label(_right, "\n".join(gear.stat_lines()))
	var done := _option(_right, "Done", "", null, _choose_gear.bind(_area), &"teal")
	done.grab_focus(hidden_focus)
	_complete(rank_sound)


func _show_salvage() -> void:
	_label(_left, "Salvage", &"PaperHeading")
	for gear in _satchel.gear:
		if _bench.can_spare(gear):
			_option(_left, gear.title(), "+%d scrap" % Workbench.scrap_value(gear), gear.piece.texture,
				_confirm_salvage.bind(gear), &"paper")
	if _left.get_child_count() == 1:
		_label(_left, "No Spares.")
	_label(_right, "Salvaging destroys one Spare. Inserted Stamps return to the Satchel.")


func _confirm_salvage(gear: Gear) -> void:
	_confirm("Salvage %s?" % gear.title(), _details(gear),
		"Salvage · %d scrap" % Workbench.scrap_value(gear), _bench.salvage.bind(gear), salvage_sound)


func _show_sockets() -> void:
	var worn := _satchel.worn(_area)
	if worn == null:
		_label(_right, "Choose equipped Gear.")
		return
	_label(_right, worn.title(), &"PaperHeading")
	if worn.stamps.is_empty():
		_show_donors(worn)
		return
	var sockets := HBoxContainer.new()
	_right.add_child(sockets)
	for index in worn.stamps.size():
		var stamp := worn.stamps[index]
		_option(sockets, "Socket %d" % (index + 1), stamp.title if stamp else "Empty", null,
			_pick_socket.bind(index), &"yellow" if index == _socket else &"paper")
	var current := worn.stamps[_socket]
	if current:
		_transaction(_right, "Remove %s" % current.title, "Returns to the Satchel", current.texture,
			_satchel.take_out.bind(worn, _socket), lift_sound, &"paper")
	for stamp in _loose_stamps():
		_transaction(_right, "Insert %s" % _stamp_title(stamp), stamp.line, stamp.texture,
			_satchel.stick.bind(worn, stamp, _socket), fit_sound, &"teal", stamp == current)
		if _satchel.can_press(stamp):
			_transaction(_right, "Press %s" % stamp.title, "Spend 3 loose Stamps of this grade", stamp.texture,
				_satchel.press.bind(stamp), press_sound, &"paper")


func _show_donors(worn: Gear) -> void:
	_label(_right, "Move a Socket · %d Gold" % Workbench.MOVE_SOCKET)
	for donor in _satchel.gear:
		if _bench.can_spare(donor) and donor.stamps.size() == 1:
			var error := _bench.socket_error(donor, worn)
			_option(_right, donor.title(), error if error else "Consume this Spare", donor.piece.texture,
				_confirm_socket.bind(donor, worn), &"paper", not error.is_empty())
	if _right.get_child_count() == 2:
		_label(_right, "A Spare with one Socket is needed.")


func _confirm_socket(donor: Gear, worn: Gear) -> void:
	_confirm("Move Socket to %s?" % worn.title(),
		"Consume %s\n%s" % [donor.title(), _details(donor)],
		"Move Socket · %d Gold" % Workbench.MOVE_SOCKET, _bench.move_socket.bind(donor, worn), fit_sound)


func _show_powers() -> void:
	_label(_left, "Boss powers", &"PaperHeading")
	_label(_left, "Craft once. Switch for free. One active power.")
	_power(&"shell", "Shell", "Block 10 damage on the next hit. Recharges in 10 s.", SHELL, 3, "Mooring Crab")
	_power(&"echo", "Echo", "Every fifth throw fires twice.", ECHO, 4, "Blind Press")


func _power(id: StringName, title: String, detail: String, image: Texture2D, act: int, boss: String) -> void:
	var made := id in _satchel.powers
	var equipped := id == _satchel.power
	var command := "Remove" if equipped else "Equip" if made else "Craft · %d Gold" % Workbench.POWER
	_label(_right, title, &"PaperHeading")
	_label(_right, detail)
	if _act < act:
		_label(_right, "Defeat the %s." % boss)
	else:
		_transaction(_right, command, "Equipped" if equipped else "", image,
			_bench.set_power.bind(id), power_sound, &"teal", not made and _satchel.gold < Workbench.POWER)


func _confirm(title: String, detail: String, action: String, perform: Callable, success: AudioStream) -> void:
	var hidden_focus := _hidden_focus()
	_confirmation = true
	_clear(_right)
	_label(_right, title, &"PaperHeading")
	_label(_right, detail)
	var cancel := _option(_right, "Cancel", "", null, _dismiss, &"paper")
	_transaction(_right, action, "", null, perform, success, &"red_dark")
	cancel.grab_focus(hidden_focus)


func _dismiss() -> void:
	_refresh()


func _apply(perform: Callable, success: AudioStream) -> void:
	if Console.is_open():
		return
	var error := perform.call() as String
	_refresh(error)
	if error.is_empty():
		_complete(success)
	else:
		Sounds.play(refuse_sound)


func _hidden_focus() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused == null or not focused.has_focus(true)


func _complete(success: AudioStream) -> void:
	Sounds.play(success)
	message.emit("%d scrap" % _satchel.scrap)
	changed.emit()


func _stamp_title(stamp: Stamp) -> String:
	return "%s · Grade %d ×%d" % [stamp.title, stamp.grade, _satchel.stamps.count(stamp)]


func _loose_stamps() -> Array[Stamp]:
	var found: Array[Stamp] = []
	for stamp in _satchel.stamps:
		if stamp not in found:
			found.append(stamp)
	return found


static func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


static func _label(container: Container, text: String, variation := &"PaperLine") -> void:
	var label := Label.new()
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	container.add_child(label)


static func _option(container: Container, title: String, detail: String, image: Texture2D,
		action: Callable, face: StringName, off := false) -> DepotOption:
	var button := Option.instantiate() as DepotOption
	container.add_child(button)
	button.show_choice(title, detail, image, face, off)
	button.pressed.connect(action)
	return button


func _transaction(container: Container, title: String, detail: String, image: Texture2D,
		perform: Callable, success: AudioStream, face: StringName, off := false) -> void:
	var button := _option(container, title, detail, image, _apply.bind(perform, success), face, off)
	button.add_to_group(GameMenuSounds.OWN_SOUND)
