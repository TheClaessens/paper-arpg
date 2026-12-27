class_name Gear
extends Resource
## One piece of Gear as found (see GLOSSARY.md): which GearPiece it is, its Rarity, the prefixes and suffixes
## it rolled, and what sits in its Gear Sockets. Two of the same GearPiece are two of these, and nothing one
## holds is the other's.

## How many prefixes and suffixes each Rarity has. A common one has one or the other.
const AFFIXES: Array[int] = [1, 2, 3, 2]
const MAX_RANKS := 3

var piece: GearPiece
var rarity := Rarity.Tier.COMMON
## Its prefixes and suffixes, with how much of its Stat each gives.
var affixes: Dictionary[Affix, int] = {}
## The Stamp in each of its Gear Sockets, or null for an empty one.
var stamps: Array[Stamp] = []
## One choice per Workbench rank. A replacement keeps the position and cost of the other ranks.
var ranks: Array[int] = []


## A plain one of `of_piece`, common and with no Stats, with `sockets` empty Gear Sockets: how the fox starts.
static func plain(of_piece: GearPiece, sockets := 0) -> Gear:
	var gear := Gear.new()
	gear.piece = of_piece
	gear.stamps.resize(sockets)
	return gear


## One of `of_piece` as it drops, its Stats rolled by `rolls`: a rare one a prefix and a suffix, an epic one a
## second of either too. An epic or a legendary one rolls the upper half of each. A legendary one always
## has a Gear Socket.
static func rolled(of_piece: GearPiece, tier: Rarity.Tier, sockets: int, rolls: RandomNumberGenerator) -> Gear:
	var gear := plain(of_piece, maxi(sockets, 1) if tier == Rarity.Tier.LEGENDARY else sockets)
	gear.rarity = tier
	var kinds: Array[Array] = [Affix.PREFIXES.duplicate(), Affix.SUFFIXES.duplicate()]
	var first := rolls.randi_range(0, 1)
	for index in AFFIXES[tier]:
		var kind := kinds[(first + index) % 2]
		var affix := Affix.named(kind.pop_at(rolls.randi_range(0, kind.size() - 1)) as StringName)
		var least := affix.least if tier < Rarity.Tier.EPIC else ceili((affix.least + affix.most) / 2.0)
		gear.affixes[affix] = rolls.randi_range(least, affix.most)
	return gear


## Whether its power works, and shows: only a legendary one's does.
func has_power() -> bool:
	return rarity == Rarity.Tier.LEGENDARY and not piece.power_line.is_empty()


## How much it gives of Stat `id`.
func stat(id: Stat.Id) -> int:
	var total := 0
	for affix in affixes:
		if affix.stat == id:
			total += affixes[affix]
	if id == _rank_stat():
		total += _bonus(ranks)
	return total


## The first choice raises a Stat. The second blocks Damage or shortens one Skill's Cooldown.
func rank_name(choice: int) -> String:
	match piece.area:
		GearPiece.Area.HEADWEAR:
			return "Health" if choice == 0 else "Block"
		GearPiece.Area.CASTING_PAW:
			return "Damage" if choice == 0 else "Throw"
		_:
			return "Speed" if choice == 0 else "Burrow"


func _rank_stat() -> Stat.Id:
	match piece.area:
		GearPiece.Area.HEADWEAR:
			return Stat.Id.HEALTH
		GearPiece.Area.CASTING_PAW:
			return Stat.Id.DAMAGE
		_:
			return Stat.Id.SPEED


func _bonus(choices: Array[int]) -> int:
	var count := choices.count(0)
	match piece.area:
		GearPiece.Area.HEADWEAR:
			return count * 11
		GearPiece.Area.CASTING_PAW:
			return count * 10 + (10 if count and choices[0] == 0 else 0)
		_:
			return count * 5


## Points of Damage blocked on headwear, seconds off Carrot Throw on a paw or Burrow on the back.
func second_bonus(choices: Array[int] = ranks) -> float:
	var count := choices.count(1)
	match piece.area:
		GearPiece.Area.HEADWEAR:
			return count * 2.0
		GearPiece.Area.CASTING_PAW:
			return count * 0.03
		_:
			return count * 0.2


func _second_name() -> String:
	match piece.area:
		GearPiece.Area.HEADWEAR:
			return "Damage blocked"
		GearPiece.Area.CASTING_PAW:
			return "Throw cooldown"
		_:
			return "Burrow cooldown"


func _second_line(choices: Array[int]) -> String:
	if piece.area == GearPiece.Area.HEADWEAR:
		return "%+d" % int(second_bonus(choices))
	return "−%.2f s" % second_bonus(choices) if 1 in choices else "0 s"


## Only the Stats this rank changes, including the values already rolled on the piece.
func rank_preview(rank: int, choice: int) -> String:
	if rank < 0 or rank > ranks.size() or rank >= MAX_RANKS or choice not in [0, 1]:
		return ""
	var next := ranks.duplicate()
	if rank == next.size():
		next.append(choice)
	else:
		next[rank] = choice
	var id := _rank_stat()
	var lines := PackedStringArray()
	var before := stat(id)
	var after := before - _bonus(ranks) + _bonus(next)
	if before != after:
		lines.append("%s %s → %s" % [Stat.WORDS[id].capitalize(), Stat.change(id, before), Stat.change(id, after)])
	if second_bonus(ranks) != second_bonus(next):
		lines.append("%s %s → %s" % [_second_name(), _second_line(ranks), _second_line(next)])
	return "\n".join(lines)


## Its name, as the player reads it: its first prefix and its first suffix around the piece's own name, as in
## "Sharp candle helmet of Roots". A legendary one has only its own name.
func title() -> String:
	if rarity == Rarity.Tier.LEGENDARY:
		return piece.title
	var before := ""
	var after := ""
	for affix in affixes:
		if affix.is_prefix() and before.is_empty():
			before = affix.word + " "
		elif not affix.is_prefix() and after.is_empty():
			after = " " + affix.word
	return before + (piece.title if before.is_empty() else piece.title[0].to_lower() + piece.title.substr(1)) + after


## What each prefix and suffix gives, as the player reads it, prefixes first.
func stat_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for prefixes: bool in [true, false]:
		for affix in affixes:
			if affix.is_prefix() == prefixes:
				lines.append(Stat.amount_line(affix.stat, affixes[affix]))
	if 0 in ranks:
		lines.append(Stat.amount_line(_rank_stat(), _bonus(ranks)))
	if 1 in ranks:
		lines.append("%s %s" % [_second_name(), _second_line(ranks)])
	return lines


## Everything in it as plain values, for a Save. Its Stats are pairs in a list: JSON sorts a Dictionary, and
## their order makes the name.
func save_data() -> Dictionary:
	var rolled_stats: Array[Array] = []
	for affix in affixes:
		rolled_stats.append([String(affix.id), affixes[affix]])
	return {
		"piece": String(piece.word),
		"rarity": String(Rarity.WORDS[rarity]),
		"stats": rolled_stats,
		"ranks": ranks.duplicate(),
		"stamps": stamps.map(func(stamp: Stamp) -> String: return stamp.word() if stamp else ""),
	}
