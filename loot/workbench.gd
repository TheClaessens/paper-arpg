class_name Workbench
extends RefCounted
## Trade and crafting in the Depot. Each action checks the current Satchel before spending anything.
## Like Satchel.wear(), it returns an empty String when done, otherwise the reason it was refused.

const GOLD: Array[int] = [25, 50, 85]
const REPLACE := 15
const MOVE_SOCKET := 100
const POWER := 60
const PRICES: Dictionary[StringName, int] = {&"compass": 40, &"paw": 85, &"tail": 75}

var _satchel: Satchel
var _act: int


func _init(satchel: Satchel, act: int) -> void:
	_satchel = satchel
	_act = act


func buy(id: StringName) -> String:
	if not PRICES.has(id):
		return "Unknown item"
	if id == &"tail" and _satchel.tail_upgrade:
		return "Already equipped"
	if _satchel.gold < PRICES[id]:
		return "Not enough Gold"
	_satchel.gold -= PRICES[id]
	match id:
		&"compass":
			_satchel.gain(Stamp.named(&"compass", 1), Satchel.Source.TRADE)
		&"paw":
			_satchel.gain(Gear.plain(_satchel.player.appearance.body.piece_called(&"zombie"), 1), Satchel.Source.TRADE)
		&"tail":
			_satchel.tail_upgrade = true
			_satchel.gear_improved()
	return ""


## Spares with Sockets pay more. Stamps go back in the Satchel before the piece goes.
static func sale_price(item: Resource) -> int:
	if item is Stamp:
		return 12 * (item as Stamp).grade
	return 22 if (item as Gear).stamps.is_empty() else 25


static func scrap_value(gear: Gear) -> int:
	return 1 if gear.stamps.is_empty() else 2


func can_spare(gear: Gear) -> bool:
	return gear in _satchel.gear and not _satchel.is_worn(gear) and gear.rarity != Rarity.Tier.LEGENDARY \
			and not gear.piece.is_natural() and not gear.piece.is_special and not gear.piece.is_starting


func sell(item: Resource) -> String:
	if item is Stamp and item in _satchel.stamps:
		_satchel.stamps.erase(item)
		if item not in _satchel.stamps:
			_satchel.unseen.erase(item)
	elif item is Gear and can_spare(item as Gear):
		_consume(item as Gear)
	else:
		return "Choose a Spare or a loose Stamp"
	_satchel.gain_gold(sale_price(item))
	return ""


func salvage(gear: Gear) -> String:
	if not can_spare(gear):
		return "Choose a Spare"
	_satchel.scrap += scrap_value(gear)
	_consume(gear)
	_satchel.changed.emit()
	return ""


func socket_error(donor: Gear, target: Gear) -> String:
	if not can_spare(donor) or donor.stamps.size() != 1:
		return "Choose a Spare with one Socket"
	if not _satchel.is_worn(target) or not target.stamps.is_empty():
		return "Choose worn Gear without a Socket"
	if _satchel.gold < MOVE_SOCKET:
		return "Not enough Gold"
	return ""


func move_socket(donor: Gear, target: Gear) -> String:
	var error := socket_error(donor, target)
	if error:
		return error
	_satchel.gold -= MOVE_SOCKET
	_consume(donor)
	target.stamps.append(null)
	_satchel.changed.emit()
	return ""


func _consume(gear: Gear) -> void:
	for stamp in gear.stamps:
		if stamp:
			_satchel.stamps.append(stamp)
	_satchel.gear.erase(gear)
	_satchel.unseen.erase(gear)


## An existing rank can be replaced. The next one costs one scrap per rank, counting from one.
func upgrade_error(gear: Gear, rank: int, choice: int) -> String:
	if not _satchel.is_worn(gear):
		return "Choose worn Gear"
	if rank < 0 or rank > gear.ranks.size() or rank >= Gear.MAX_RANKS or choice not in [0, 1]:
		return "Choose an available rank"
	if rank == 2 and _act < 3:
		return "Defeat the Mooring Crab"
	var replacing := rank < gear.ranks.size()
	if replacing and gear.ranks[rank] == choice:
		return "Already equipped"
	if _satchel.gold < (REPLACE if replacing else GOLD[rank]):
		return "Not enough Gold"
	if not replacing and _satchel.scrap < rank + 1:
		return "Not enough scrap"
	return ""


func upgrade(gear: Gear, rank: int, choice: int) -> String:
	var error := upgrade_error(gear, rank, choice)
	if error:
		return error
	if rank < gear.ranks.size():
		_satchel.gold -= REPLACE
		gear.ranks[rank] = choice
	else:
		_satchel.gold -= GOLD[rank]
		_satchel.scrap -= rank + 1
		gear.ranks.append(choice)
	_satchel.gear_improved()
	return ""


## Craft and equip on first use. Later, equip it or take it off for free.
func set_power(id: StringName) -> String:
	if id not in Satchel.POWERS:
		return "Unknown power"
	if _act < 3:
		return "Defeat the Mooring Crab"
	if id == &"echo" and _act < 4:
		return "Defeat the Blind Press"
	if id not in _satchel.powers:
		if _satchel.gold < POWER:
			return "Not enough Gold"
		_satchel.gold -= POWER
		_satchel.powers.append(id)
	_satchel.power = &"" if id == _satchel.power else id
	_satchel.changed.emit()
	return ""
