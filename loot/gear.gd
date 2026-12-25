class_name Gear
extends Resource
## One piece of Gear as found (see GLOSSARY.md): which GearPiece it is, its Rarity, the prefixes and suffixes
## it rolled, and what sits in its Gear Sockets. Two of the same GearPiece are two of these, and nothing one
## holds is the other's.

## How many prefixes and suffixes each Rarity has. A common one has one or the other.
const AFFIXES: Array[int] = [1, 2, 3, 2]

var piece: GearPiece
var rarity := Rarity.Tier.COMMON
## Its prefixes and suffixes, with how much of its Stat each gives.
var affixes: Dictionary[Affix, int] = {}
## The Stamp in each of its Gear Sockets, or null for an empty one.
var stamps: Array[Stamp] = []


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
	return total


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
		"stamps": stamps.map(func(stamp: Stamp) -> String: return stamp.word() if stamp else ""),
	}
