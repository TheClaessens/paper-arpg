class_name MapRun
extends RefCounted
## One use of the map device. Only the entry cost and a successful clear persist.

enum Place { FERRY, TOWER, FLOODGATE }
enum Seal { PLAIN, EXPRESS, FRAGILE, OVERPRINT }

const DESTINATIONS: Array[String] = ["Ferry Basin", "Signal Tower", "Floodgate"]
const SEALS: Array[String] = ["Plain", "Express", "Fragile", "Overprint"]
const COSTS: Array[int] = [0, 20, 30, 0]
const GOLD: Array[int] = [45, 50, 90]
const LOOKS: Array[String] = ["quay", "lantern", "burrow"]
const DROPS := preload("res://loot/tables/guardian.tres")

var destination: int
var seal: int


func _init(place: int, chosen: int) -> void:
	destination = place
	seal = chosen


func is_floodgate() -> bool:
	return destination == Place.FLOODGATE


func tier() -> int:
	return 2 if is_floodgate() else 1


func arena() -> String:
	if is_floodgate():
		return Campaign.ROOT + "floodgate.tscn"
	return Campaign.arena(3 if destination == Place.TOWER else 2, 2)


func look_file() -> String:
	return Campaign.ROOT + "looks/" + LOOKS[destination] + ".tres"


## The Floodgate opens once both Tier 1 maps are cleared.
static func is_floodgate_open(progress: SaveGame) -> bool:
	return Place.FERRY in progress.clears and Place.TOWER in progress.clears


func available(progress: SaveGame, gold: int) -> bool:
	if progress.act != 4 or destination not in Place.values() or seal not in Seal.values():
		return false
	if is_floodgate() and not is_floodgate_open(progress):
		return false
	if seal == Seal.OVERPRINT:
		return is_floodgate() and progress.prints > 0
	return gold >= COSTS[seal]


func prepare_boss(boss: Enemy) -> void:
	var health := 1.18 if is_floodgate() else 1.0
	if seal == Seal.FRAGILE:
		health *= 0.75
	var damage := 1.35 if seal in [Seal.FRAGILE, Seal.OVERPRINT] else 1.0
	var speed := 1.2 if seal in [Seal.EXPRESS, Seal.OVERPRINT] else 1.0
	boss.make_tougher(health, damage, speed)
	(boss.get_node("Skills/Pattern") as ArenaSkill).floodgate = is_floodgate()
	boss.drops = DROPS


func reward(progress: SaveGame, satchel: Satchel) -> String:
	if destination not in progress.clears:
		progress.clears.append(destination)
	var scrap := 2 * tier()
	satchel.scrap += scrap
	satchel.gain_gold(GOLD[destination])
	var body := satchel.player.appearance.body
	if destination == Place.FERRY:
		var tail := Gear.plain(body.piece_called(&"clockwork"))
		tail.affixes[Affix.named(&"hare")] = 3
		satchel.gain(tail, Satchel.Source.MAP)
	if destination == Place.TOWER:
		satchel.gain(Stamp.named(&"compass", 1), Satchel.Source.MAP)
	if seal == Seal.EXPRESS:
		satchel.gain(Stamp.named(&"compass", 1), Satchel.Source.MAP)
	if is_floodgate():
		satchel.gain(Gear.plain(body.piece_called(&"zombie"), 1), Satchel.Source.MAP)
		if seal == Seal.OVERPRINT:
			satchel.gain(Stamp.named(&"clover", 3), Satchel.Source.MAP)
		else:
			progress.prints += 1
	if seal == Seal.FRAGILE:
		satchel.gain(Gear.plain(body.piece_called(&"zombie"), 1), Satchel.Source.MAP)
	return "+%d Gold   +%d scrap" % [GOLD[destination], scrap]
