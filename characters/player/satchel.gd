class_name Satchel
extends Node
## The player's Satchel (see GLOSSARY.md): the Gear, the Stamps and the Gold they have found, which piece of
## Gear is worn, and what all that changes. Each piece of Gear found is a Gear of its own, so the player can
## have several of the same. The Appearance draws what is worn and knows it only by its word; the Satchel
## knows which of the pieces it is, and is the one thing that changes it for the player, anywhere, as the
## Build changes. Each change says why it was refused, or nothing when it is
## done. The Stats of worn Gear, the power of a legendary piece and the Stamps join every
## activation (see modifiers()).

## The player gained `item`: a Stamp, or a piece of Gear (Gear).
signal gained(item: Resource, source: Source)
## The player gained `amount` of Gold.
signal gold_gained(amount: int)
## The fox wears something else.
signal worn_changed
## `stamp` was put in a Socket of `gear`.
signal stamped(gear: Gear, stamp: Stamp)
## Anything in it changed, those four included.
signal changed

enum Source { PICKUP, TRADE, MAP }

## The most Sockets one piece keeps from a save: before each piece found was its own, copies opened them.
const MOST_SOCKETS := 3
## How many Stamps of one kind and grade are pressed into one of the next grade.
const PRESSED := 3
## The least time between two answers of a worn piece's quills, in seconds, and how far they reach.
const QUILLS_REST := 1.0
const QUILLS_RADIUS := 2.2
## How far a picked-up carrot finds an Enemy to fly at, with a piece that throws it.
const CARROT_REACH := 9.0
## How long a kill makes the fox faster, with a Stamp for it, in seconds.
const HASTE_SECONDS := 3.0
## Every number of a Skill that is a Damage.
const DAMAGES: Array[StringName] = [Skill.DAMAGE, CarrotPatch.NETTLE_DAMAGE, Sprout.LAST_DAMAGE]
const POWERS: Array[StringName] = [&"shell", &"echo"]
const SHELL_RECHARGE := 10.0
const SHELL_BLOCK := 10.0
const ECHO_EVERY := 5

## How likely the fox's Hits are critical without any Gear, in percent.
@export var critical_chance := Stat.STARTS[Stat.Id.CRITICAL_CHANCE]
## The Sound of a worn piece's quills answering a Hit, or null.
@export var quills_sound: AudioStream

## The Player it belongs to, which hands itself over in its _ready().
var player: Player

## Every piece of Gear the player has, in the order they got them.
var gear: Array[Gear] = []
## How much Gold they have.
var gold := 0
var scrap := 0
## The permanent speed upgrade bought in the Depot, crafted Boss powers and the one in use.
var tail_upgrade := false
var powers: Array[StringName] = []
var power: StringName
## The Stamps in no Socket, one entry per copy.
var stamps: Array[Stamp] = []
## What the player gained and hasn't looked at on the Gear screen yet.
var unseen: Array[Resource] = []
## The chests opened, by Level and place: they stay open when their Level restarts.
var opened: Dictionary[String, bool] = {}

var _worn: Dictionary[GearPiece.Area, Gear] = {} # which of them is on; a bare head or a natural part has none
var _grown := 0 # kills since the Level or map started, for a piece that grows with them
var _shell_left := 0.0
var _throws := 0
var _quills_left := 0.0 # until quills can answer again
var _base_health := 0.0 # the fox's highest Health without any Gear


func _enter_tree() -> void:
	Console.register(&"loot", _cmd_loot, &"Player", "all|gold|stamp|gear [<amount|stamp|piece>] [<rarity>]", "Gain Gold, a Stamp, a piece of Gear, or all of it.")
	Console.register_values(&"stamp", _stamp_words)


## Starts it for `for_player`, owning what the fox wears.
func start(for_player: Player) -> void:
	player = for_player
	_base_health = player.health.max_health
	_follow_appearance()
	player.appearance.chosen.connect(_on_chosen)
	player.hurtbox.hit_taken.connect(_on_player_hit)
	player.skill_activated.connect(_on_skill_activated)
	_update_fox()


## Empties it, back to the launch Appearance, at the start of the campaign.
func start_anew() -> void:
	stamps.clear()
	unseen.clear()
	opened.clear()
	gear.clear()
	_worn.clear()
	gold = 0
	scrap = 0
	tail_upgrade = false
	powers.clear()
	power = &""
	start_level()
	player.appearance.reset()
	_follow_appearance()
	_tell(worn_changed)


## Whether the player has a `piece`, one or several.
func owns(piece: GearPiece) -> bool:
	return first(piece) != null


## The first `piece` they got, or null.
func first(piece: GearPiece) -> Gear:
	for each in gear:
		if each.piece == piece:
			return each
	return null


## The piece of Gear worn in `area`, or null for a bare head or the fox's own paw or tail.
func worn(area: GearPiece.Area) -> Gear:
	return _worn.get(area)


func is_worn(which: Gear) -> bool:
	return which != null and worn(which.piece.area) == which


## Puts `item`, a Stamp or a piece of Gear, in the Satchel. Allowed anywhere.
func gain(item: Resource, source := Source.PICKUP) -> void:
	if item is Stamp:
		stamps.append(item as Stamp)
	else:
		gear.append(item as Gear)
	if item not in unseen:
		unseen.append(item)
	gained.emit(item, source)
	changed.emit()


func gain_gold(amount: int) -> void:
	gold += amount
	gold_gained.emit(amount)
	changed.emit()


## Puts `which` on in its area.
func wear(which: Gear) -> String:
	if which not in gear:
		return "You don't have the %s" % which.title()
	_worn[which.piece.area] = which
	if player.appearance.worn(which.piece.area) == which.piece:
		_tell(worn_changed) # another of the same: the Appearance sees no change
	else:
		player.appearance.wear(which.piece.area, which.piece.word)
	return ""


## Takes off whatever Gear is worn in `area`: the fox's own paw or tail again, or a bare head.
func take_off(area: GearPiece.Area) -> String:
	player.appearance.wear(area, &"none")
	return ""


## Puts a copy of `stamp` in `which`'s Socket `socket`, or in its first empty one with -1. What sat there goes
## back in the Satchel. Nothing is ever used up: any Stamp comes out again for free.
func stick(which: Gear, stamp: Stamp, socket := -1) -> String:
	if which not in gear:
		return "You don't have the %s" % which.title()
	var held := which.stamps
	if socket < 0:
		socket = held.find(null)
	if socket < 0 or socket >= held.size():
		return "No empty Socket on the %s" % which.title()
	if stamp not in stamps:
		return "You don't have a loose %s" % stamp.title
	stamps.erase(stamp)
	if held[socket] != null:
		stamps.append(held[socket])
	held[socket] = stamp
	stamped.emit(which, stamp)
	_update_fox()
	changed.emit()
	return ""


## Takes the Stamp out of `which`'s Socket `socket`, back into the Satchel.
func take_out(which: Gear, socket: int) -> String:
	if which not in gear:
		return "Choose Gear from the Satchel"
	if socket < 0 or socket >= which.stamps.size() or which.stamps[socket] == null:
		return "That Socket is empty"
	stamps.append(which.stamps[socket])
	which.stamps[socket] = null
	_update_fox()
	changed.emit()
	return ""


## Whether PRESSED loose copies of `stamp` can be pressed into one of the next grade.
func can_press(stamp: Stamp) -> bool:
	return stamp.next() != null and stamps.count(stamp) >= PRESSED


## Presses PRESSED loose copies of `stamp` into one of the next grade.
func press(stamp: Stamp) -> String:
	if not can_press(stamp):
		return "Pressing takes %d loose Stamps that are alike" % PRESSED
	for copy in PRESSED:
		stamps.erase(stamp)
	if stamp not in stamps:
		unseen.erase(stamp)
	stamps.append(stamp.next())
	changed.emit()
	return ""


## The player has looked at `item`: it is no longer new.
func see(item: Resource) -> void:
	if item in unseen:
		unseen.erase(item)
		changed.emit()


## How much Stat `id` is now, with what worn Gear gives.
func stat(id: Stat.Id) -> float:
	var worn_now: Array[Gear] = []
	worn_now.assign(_worn.values())
	return stat_with(id, worn_now)


## How much Stat `id` would be with `on` worn. A Cooldown's gets smaller.
func stat_with(id: Stat.Id, on: Array[Gear]) -> float:
	var start := _base_health if id == Stat.Id.HEALTH else critical_chance if id == Stat.Id.CRITICAL_CHANCE else Stat.STARTS[id]
	var given := 6 if id == Stat.Id.SPEED and tail_upgrade else 0
	for each in on:
		given += each.stat(id)
	return start - given if id == Stat.Id.COOLDOWN else start + given


## What the Gear worn adds to every activation of the fox's Skills: its Stats, each legendary piece's power,
## then the Stamps in its Sockets, the areas in order.
func modifiers() -> Array[Modifier]:
	var all: Array[Modifier] = []
	var stats := _stats_modifier()
	if not stats.number_changes.is_empty():
		all.append(stats)
	for area: GearPiece.Area in [GearPiece.Area.CASTING_PAW, GearPiece.Area.BACK]:
		var which := worn(area)
		if which and 1 in which.ranks:
			all.append(_shorter_cooldown(which))
	for piece in _powers():
		all.append_array(piece.power)
		if piece.grows_to > 0.0 and _grown > 0:
			all.append(_growth(minf(_grown, piece.grows_to)))
	for stamp in _worn_stamps():
		if stamp.modifier:
			all.append(stamp.modifier)
	return all


## Carrot Throw is the fox's non-fire projectile Spell. Burrow is its movement Spell.
static func _shorter_cooldown(which: Gear) -> Modifier:
	var shorter := Modifier.new()
	if which.piece.area == GearPiece.Area.CASTING_PAW:
		shorter.title = "Shorter Carrot Throw cooldown"
		shorter.filter = [SkillTag.SPELL, SkillTag.PROJECTILE]
		shorter.not_for = [SkillTag.FIRE]
	else:
		shorter.title = "Shorter Burrow cooldown"
		shorter.filter = [SkillTag.MOVEMENT, SkillTag.SPELL]
	shorter.number_changes = [_change(Skill.COOLDOWN, NumberChange.Kind.FLAT, -which.second_bonus())]
	return shorter


# The Stats that change what a Skill does, as one Modifier.
func _stats_modifier() -> Modifier:
	var stats := Modifier.new()
	stats.title = "Stats"
	var damage := stat(Stat.Id.DAMAGE) - 100.0
	if damage > 0.0:
		for number in DAMAGES:
			stats.number_changes.append(_change(number, NumberChange.Kind.INCREASED, damage))
	var cooldown := stat(Stat.Id.COOLDOWN) - 100.0
	if cooldown < 0.0:
		stats.number_changes.append(_change(Skill.COOLDOWN, NumberChange.Kind.MORE, cooldown))
	var chance := stat(Stat.Id.CRITICAL_CHANCE)
	if chance > 0.0:
		stats.number_changes.append(_change(Skill.CRITICAL_CHANCE, NumberChange.Kind.FLAT, chance))
		stats.number_changes.append(_change(Skill.CRITICAL_DAMAGE, NumberChange.Kind.FLAT, stat(Stat.Id.CRITICAL_DAMAGE)))
	return stats


static func _change(number: StringName, kind: NumberChange.Kind, amount: float) -> NumberChange:
	var change := NumberChange.new()
	change.number = number
	change.kind = kind
	change.amount = amount
	return change


## A campaign Level or a map starts. The Flowerpot and the Boss powers start fresh.
func start_level() -> void:
	_grown = 0
	_shell_left = 0.0
	_throws = 0


## Only an actual throw counts, once for the whole volley. The extra volley costs nothing.
func echo_throw() -> bool:
	if power != &"echo":
		return false
	_throws = (_throws + 1) % ECHO_EVERY
	return _throws == 0


## Damage previews and floating numbers can read this without spending Shell.
func blocked() -> float:
	var head := worn(GearPiece.Area.HEADWEAR)
	var amount := head.second_bonus() if head else 0.0
	if power == &"shell" and _shell_left <= 0.0:
		amount += SHELL_BLOCK
	return amount


## The fox killed `victim`: it heals by its Stat, a Stamp for it makes it faster for a moment, and a piece
## that grows with each kill does.
func on_killed(_victim: Character) -> void:
	if _powers().any(func(piece: GearPiece) -> bool: return piece.grows_to > 0.0):
		_grown += 1
	player.health.heal(stat(Stat.Id.HEALTH_PER_KILL))
	var share := 0.0
	for stamp in _worn_stamps():
		share += stamp.hastens
	if share > 0.0:
		player.hasten(share, HASTE_SECONDS)


# A Skill in `slot` was activated: with a Stamp for it, it may be ready again at once.
func _on_skill_activated(slot: int) -> void:
	var chance := 0.0
	for stamp in _worn_stamps():
		chance += stamp.ready_chance
	if chance > 0.0 and randf() < chance:
		player.skill_bar.skill_in(slot).make_ready()


## The fox picked up a carrot: with a piece for it, that one flies at the nearest Enemy, as one it throws.
func on_carrot_picked_up() -> void:
	if not _powers().any(func(piece: GearPiece) -> bool: return piece.throws_carrots):
		return
	var spots: Array[Vector3] = []
	for hurtbox in Hurtbox.in_sight(player.get_world_3d(), player.global_position, CARROT_REACH, Faction.hostile_mask(player.faction)):
		spots.append(hurtbox.global_position)
	var nearest := Hurtbox.nearest_to(player.global_position, spots, INF)
	if nearest < 0:
		return
	for skill in player.skills:
		if skill is Throw and skill.super_carrot: # Carrot Throw: Fireball is a Throw too, but uses no carrots
			# Deferred: the carrot noticed the fox in the physics step, when no new body may enter.
			(skill as Throw).throw_one.call_deferred(spots[nearest] - player.global_position, player.activation_modifiers())
			return


func _physics_process(delta: float) -> void:
	_quills_left = maxf(0.0, _quills_left - delta)
	_shell_left = maxf(0.0, _shell_left - delta)


# A Hit landed on the fox: the quills of a worn piece answer everyone around it, at the end of the step,
# as another Burst may be landing right now.
func _on_player_hit(hit: Hit, _direction: Vector3) -> void:
	# Character has already taken the Hit. A push alone leaves Shell ready.
	if power == &"shell" and _shell_left <= 0.0 and hit.snapshot.number(Skill.DAMAGE) > 0.0:
		_shell_left = SHELL_RECHARGE
	var damage := 0.0
	for piece in _powers():
		damage += piece.quills
	if damage > 0.0 and _quills_left <= 0.0:
		_quills_left = QUILLS_REST
		_answer.call_deferred(damage)


func _answer(damage: float) -> void:
	if not player.is_inside_tree() or player.is_underground:
		return
	var numbers: Dictionary[StringName, float] = {
		Skill.DAMAGE: damage, Skill.KNOCKBACK: 0.8, Skill.STAGGER: 0.2, Skill.BURST_RADIUS: QUILLS_RADIUS,
	}
	var hit := Hit.new(Snapshot.new([], numbers, [], []), player, false, Faction.hostile_mask(player.faction))
	Sounds.play(quills_sound)
	Burst.land(hit, player, player.global_position, Vector3.RIGHT)


# What `kills` add to every Hit: 1% more Damage each.
static func _growth(kills: float) -> Modifier:
	var grown := Modifier.new()
	grown.title = "%d%% more Damage from kills" % int(kills)
	grown.number_changes = [_change(Skill.DAMAGE, NumberChange.Kind.MORE, kills)]
	return grown


## Everything in it as plain values, for a save. `worn` holds places in `pieces`, or -1 for none.
func save_data() -> Dictionary:
	var on := {}
	for area_name: StringName in Appearance.AREAS:
		on[String(area_name)] = gear.find(worn(Appearance.AREAS[area_name]))
	return {
		"pieces": gear.map(func(each: Gear) -> Dictionary: return each.save_data()),
		"worn": on,
		"stamps": stamps.map(func(stamp: Stamp) -> String: return stamp.word()),
		"gold": gold,
		"scrap": scrap,
		"tail_upgrade": tail_upgrade,
		"powers": powers.duplicate(),
		"power": String(power),
		"opened": opened.keys(),
	}


## Puts back what save_data() gave. A piece or a Stamp the game no longer has is left out, and so is what
## isn't of its type. A save from before every piece found was its own has `gear` in place of `pieces`:
## the Stamps in its Sockets by a piece's word, and that word in `worn`. Those come back rare, with Stats
## rolled now for the power they had, and the special one legendary.
func load_data(data: Dictionary) -> void:
	start_anew()
	var saved: Array = SavedValue.array(data.get("pieces")).duplicate()
	var old := SavedValue.dictionary(data.get("gear"))
	for word: String in old:
		saved.append({"piece": word, "stamps": old[word]})
	var found: Array[Gear] = [] # as saved, null for one that is gone, so the places in `worn` hold
	for each: Variant in saved:
		found.append(_gear_from(SavedValue.dictionary(each)))
	if not saved.is_empty():
		_worn.clear() # what start_anew() put on isn't in the save's Gear
		gear.assign(found.filter(func(each: Gear) -> bool: return each != null))
	for word: Variant in SavedValue.array(data.get("stamps")):
		var stamp := _stamp_called(word)
		if stamp:
			stamps.append(stamp)
	gold = maxi(0, SavedValue.whole(data.get("gold")))
	scrap = maxi(0, SavedValue.whole(data.get("scrap")))
	tail_upgrade = data.get("tail_upgrade") is bool and data["tail_upgrade"]
	for entry: Variant in SavedValue.array(data.get("powers")):
		var id := StringName(str(entry))
		if id in POWERS and id not in powers:
			powers.append(id)
	var active := StringName(str(data.get("power")))
	if active in powers:
		power = active
	for place: Variant in SavedValue.array(data.get("opened")):
		opened[str(place)] = true
	var on := SavedValue.dictionary(data.get("worn"))
	# Heard piece by piece, the Appearance would add the launch cap it still wears as the first goes on.
	player.appearance.chosen.disconnect(_on_chosen)
	for area_name: String in on:
		if Appearance.AREAS.has(StringName(area_name)):
			_wear_saved(Appearance.AREAS[StringName(area_name)], on[area_name], found)
	player.appearance.chosen.connect(_on_chosen)
	_follow_appearance() # what a broken save left on: that is owned
	_tell(worn_changed)


# Wears in `area` what a save has there: a place in `found`, or in an old save a piece's word.
func _wear_saved(area: GearPiece.Area, saved: Variant, found: Array[Gear]) -> void:
	var which: Gear = null
	if saved is String:
		which = first(player.appearance.body.piece_called(StringName(saved as String)))
		if which == null and saved != "none":
			return
	elif saved is float or saved is int:
		var place := SavedValue.whole(saved)
		if place >= found.size():
			return
		which = found[place] if place >= 0 else null
	else:
		return
	if which and which.piece.area == area:
		wear(which)
	elif which == null:
		take_off(area)


# The piece of Gear a save has as `saved`, or null if the game no longer has it.
func _gear_from(saved: Dictionary) -> Gear:
	var word := StringName(str(saved.get("piece")))
	var piece := player.appearance.body.piece_called(word) if word != &"" else null
	if piece == null:
		return null
	var found := Gear.plain(piece)
	for value: Variant in SavedValue.array(saved.get("ranks")).slice(0, Gear.MAX_RANKS):
		if not (value is int or value is float) or (value != 0 and value != 1):
			break
		found.ranks.append(SavedValue.whole(value))
	if saved.has("rarity"):
		found.rarity = maxi(0, Rarity.WORDS.find(StringName(str(saved["rarity"])))) as Rarity.Tier
		for each: Variant in SavedValue.array(saved.get("stats")):
			var pair := SavedValue.array(each)
			var affix := Affix.named(StringName(str(pair[0]))) if pair.size() == 2 else null
			if affix:
				found.affixes[affix] = clampi(SavedValue.whole(pair[1]), affix.least, affix.most)
	elif not piece.is_starting:
		found = Gear.rolled(piece, Rarity.Tier.LEGENDARY if piece.is_special else Rarity.Tier.RARE, 0, player.drops.rolls)
	var held := SavedValue.array(saved.get("stamps")).slice(0, MOST_SOCKETS).map(_stamp_called)
	if not held.is_empty():
		found.stamps.assign(held)
	return found


## The Stamp a save calls `saved`, or null: a Socket saved empty, or a Stamp that is gone.
static func _stamp_called(saved: Variant) -> Stamp:
	var word := str(saved)
	var grade := word.get_slice("_", 1)
	return Stamp.named(StringName(word.get_slice("_", 0)), grade.to_int()) if grade.is_valid_int() else null


# The worn pieces whose power works.
func _powers() -> Array[GearPiece]:
	var found: Array[GearPiece] = []
	for area: GearPiece.Area in GearPiece.Area.values():
		if worn(area) and worn(area).has_power():
			found.append(worn(area).piece)
	return found


func _worn_stamps() -> Array[Stamp]:
	var found: Array[Stamp] = []
	for area: GearPiece.Area in GearPiece.Area.values():
		if worn(area):
			found.append_array(worn(area).stamps.filter(func(stamp: Stamp) -> bool: return stamp != null))
	return found


func _on_chosen() -> void:
	_follow_appearance()
	_tell(worn_changed)


# Takes over what the Appearance shows: what it starts with, and what the `gear` console command puts on,
# which wears what isn't owned. That is owned from then on.
func _follow_appearance() -> void:
	for area: GearPiece.Area in GearPiece.Area.values():
		var piece := player.appearance.worn(area)
		if piece == null or piece.is_natural():
			_worn.erase(area)
		elif worn(area) == null or worn(area).piece != piece:
			if not owns(piece):
				gear.append(Gear.plain(piece))
			_worn[area] = first(piece)


func _tell(what: Signal) -> void:
	_update_fox()
	what.emit()
	changed.emit()


## The Workbench changed what the fox wears, without replacing the piece.
func gear_improved() -> void:
	_update_fox()
	changed.emit()


# What worn Gear changes on the fox itself.
func _update_fox() -> void:
	player.health.set_most(stat(Stat.Id.HEALTH))
	player.quicken(stat(Stat.Id.SPEED) / 100.0 - 1.0)


func _stamp_words() -> PackedStringArray:
	var words := PackedStringArray()
	for kind in Stamp.KINDS:
		for grade in range(1, Stamp.HIGHEST_GRADE + 1):
			words.append("%s_%d" % [kind, grade])
	return words


func _cmd_loot(args: PackedStringArray) -> String:
	if args.size() == 1 and args[0] == "all":
		own_everything()
		return "Every piece of Gear, and three of each Stamp"
	if args.size() == 2 and args[0] == "gold" and args[1].is_valid_int() and args[1].to_int() > 0:
		gain_gold(args[1].to_int())
		return "%d Gold" % gold
	var rarity := Rarity.WORDS.find(StringName(args[2])) if args.size() == 3 else 0
	if args.size() in [2, 3] and rarity >= 0:
		var item: Resource = null
		if args[0] == "stamp":
			item = _stamp_called(args[1])
		elif args[0] == "gear" and not args[1].is_empty():
			var piece := player.appearance.body.piece_called(StringName(args[1]))
			item = Gear.rolled(piece, rarity as Rarity.Tier, 1, player.drops.rolls) if piece else null
		if item:
			gain(item)
			return "Gained %s" % ((item as Gear).title() if item is Gear else (item as Stamp).title)
	return "Usage: loot all | loot gold <amount> | loot stamp <%s> | loot gear <piece> [<%s>]" % ["|".join(_stamp_words()), "|".join(Rarity.WORDS)]


## Every piece of Gear the player lacks, legendary, all with three Sockets, and three of each Stamp of the
## first grade: for trying things out.
func own_everything() -> void:
	for piece in player.appearance.body.pieces:
		if not piece.is_natural() and not owns(piece):
			gear.append(Gear.rolled(piece, Rarity.Tier.LEGENDARY, MOST_SOCKETS, player.drops.rolls))
	for each in gear:
		each.stamps.resize(MOST_SOCKETS)
	for kind in Stamp.KINDS:
		for copy in PRESSED:
			stamps.append(Stamp.named(kind, 1))
	changed.emit()
