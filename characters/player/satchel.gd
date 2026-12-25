class_name Satchel
extends Node
## The player's Satchel (see GLOSSARY.md): the Gear and the Stamps they have found, which Stamp sits in
## which Socket of which piece, and what all that changes. The Appearance knows what is worn and draws it;
## the Satchel is the one thing that changes it for the player, by the same rule as the Build: only where
## the Build may change (Build.can_customise). Each change says why it was refused, or nothing when it is
## done. Worn Gear's own power and the Stamps on it join every activation (see modifiers()).
## The Player hands itself over when ready (see player).

## The player gained `item`: a Stamp, or a piece of Gear (GearPiece). Not `is_new`: they already had the
## piece, and this copy opened a Socket on it.
signal gained(item: Resource, is_new: bool)
## The fox wears something else.
signal worn_changed
## `stamp` was put in a Socket of `piece`.
signal stamped(piece: GearPiece, stamp: Stamp)
## Anything in it changed, those three included.
signal changed

## The most Sockets one piece can have.
const MOST_SOCKETS := 3
## How many Stamps of one kind and grade are pressed into one of the next grade.
const PRESSED := 3
## The least time between two answers of a worn piece's quills, in seconds, and how far they reach.
const QUILLS_REST := 1.0
const QUILLS_RADIUS := 2.2
## How far a picked-up carrot finds an Enemy to fly at, with a piece that throws it.
const CARROT_REACH := 9.0

## The Sound of a worn piece's quills answering a Hit, or null.
@export var quills_sound: AudioStream

## The Player it belongs to, which hands itself over in its _ready().
var player: Player

## The Stamps in no Socket, one entry per copy.
var stamps: Array[Stamp] = []
## What the player gained and hasn't looked at on the Gear screen yet.
var unseen: Array[Resource] = []
## The chests opened, by Level and place: they stay open when their Level restarts.
var opened: Dictionary[String, bool] = {}

# Each piece the player owns, with its Sockets: the Stamp in each, or null for an empty one.
var _sockets: Dictionary[GearPiece, Array] = {}
var _grown := 0 # kills since the Round started, for a piece that grows with them
var _quills_left := 0.0 # until quills can answer again
var _base_health := 0.0 # the fox's highest Health without any Gear


func _enter_tree() -> void:
	Console.register(&"loot", _cmd_loot, &"Player", "all|stamp|gear [<stamp|piece>]", "Gain a Stamp, a piece of Gear, or all of it.")
	Console.register_values(&"stamp", _stamp_words)


## Starts it for `for_player`, owning what the fox wears.
func start(for_player: Player) -> void:
	player = for_player
	_base_health = player.health.max_health
	for area: GearPiece.Area in GearPiece.Area.values():
		_own(player.appearance.worn(area))
	player.appearance.chosen.connect(_on_chosen)
	player.hurtbox.hit_taken.connect(_on_player_hit)
	_update_health()


## Empties it, back to the launch Appearance: how an Act starts.
func start_anew() -> void:
	stamps.clear()
	unseen.clear()
	opened.clear()
	_sockets.clear()
	_grown = 0
	player.appearance.reset()
	for area: GearPiece.Area in GearPiece.Area.values():
		_own(player.appearance.worn(area))
	_tell(worn_changed)


## Whether the player has `piece`. The fox's own paw and tail are always there.
func owns(piece: GearPiece) -> bool:
	return piece.is_natural() or piece in _sockets


## Every piece of Gear the player owns, in the order they got them.
func pieces() -> Array[GearPiece]:
	return _sockets.keys()


## What sits in each Socket of `piece`, null for an empty one. Empty for a piece the player doesn't own.
func sockets(piece: GearPiece) -> Array[Stamp]:
	var found: Array[Stamp] = []
	if piece in _sockets:
		found.assign(_sockets[piece])
	return found


func is_worn(piece: GearPiece) -> bool:
	return player.appearance.worn(piece.area) == piece


## Whether any piece the player owns has a Socket.
func has_sockets() -> bool:
	return _sockets.values().any(func(held: Array) -> bool: return not held.is_empty())


## Whether another copy of `piece` would open a Socket on it: they own it, and it can have more.
func can_open_socket(piece: GearPiece) -> bool:
	return piece in _sockets and _sockets[piece].size() < MOST_SOCKETS


## Puts `item`, a Stamp or a piece of Gear, in the Satchel. Allowed anywhere. A new piece comes `with_socket`
## or without (see Drops.has_socket()). Another copy of a piece opens a Socket on the one they have, and one
## with every Socket open brings a Stamp of the second grade.
func gain(item: Resource, with_socket := false) -> void:
	var piece := item as GearPiece
	var is_new := piece == null or piece not in _sockets
	if piece:
		if piece not in _sockets:
			_own(piece)
			if with_socket and _sockets[piece].is_empty():
				_sockets[piece].append(null)
		elif can_open_socket(piece):
			_sockets[piece].append(null)
		else:
			item = Stamp.named(Stamp.KINDS.pick_random() as StringName, 2)
			is_new = true
	if item is Stamp:
		stamps.append(item as Stamp)
	if item not in unseen:
		unseen.append(item)
	gained.emit(item, is_new)
	changed.emit()


## Puts `piece` on in its area. `anywhere` leaves the Postbox rule aside: the one piece the end of an Act
## gives goes on where it was found.
func wear(piece: GearPiece, anywhere := false) -> String:
	if not (anywhere or player.build.can_customise):
		return player.build.why_locked
	if not owns(piece):
		return "You don't have the %s" % piece.title
	player.appearance.wear(piece.area, &"none" if piece.is_natural() else piece.word)
	return ""


## Takes off whatever Gear is worn in `area`: the fox's own paw or tail again, or a bare head.
func take_off(area: GearPiece.Area) -> String:
	if not player.build.can_customise:
		return player.build.why_locked
	player.appearance.wear(area, &"none")
	return ""


## Puts a copy of `stamp` in `piece`'s Socket `socket`, or in its first empty one with -1. What sat there goes
## back in the Satchel. Nothing is ever used up: any Stamp comes out again for free.
func stick(piece: GearPiece, stamp: Stamp, socket := -1) -> String:
	if not player.build.can_customise:
		return player.build.why_locked
	if piece not in _sockets:
		return "You don't have the %s" % piece.title
	var held := _sockets[piece]
	if socket < 0:
		socket = held.find(null)
	if socket < 0 or socket >= held.size():
		return "No empty Socket on the %s" % piece.title
	if stamp not in stamps:
		return "You don't have a loose %s" % stamp.title
	stamps.erase(stamp)
	if held[socket] != null:
		stamps.append(held[socket] as Stamp)
	held[socket] = stamp
	stamped.emit(piece, stamp)
	_update_health()
	changed.emit()
	return ""


## Takes the Stamp out of `piece`'s Socket `socket`, back into the Satchel.
func take_out(piece: GearPiece, socket: int) -> String:
	if not player.build.can_customise:
		return player.build.why_locked
	var held: Array = _sockets.get(piece, [])
	if socket < 0 or socket >= held.size() or held[socket] == null:
		return "That Socket is empty"
	stamps.append(held[socket] as Stamp)
	held[socket] = null
	_update_health()
	changed.emit()
	return ""


## Whether PRESSED loose copies of `stamp` can be pressed into one of the next grade.
func can_press(stamp: Stamp) -> bool:
	return stamp.next() != null and stamps.count(stamp) >= PRESSED


## Presses PRESSED loose copies of `stamp` into one of the next grade.
func press(stamp: Stamp) -> String:
	if not player.build.can_customise:
		return player.build.why_locked
	if not can_press(stamp):
		return "Pressing takes %d loose Stamps that are alike" % PRESSED
	for copy in PRESSED:
		stamps.erase(stamp)
	stamps.append(stamp.next())
	changed.emit()
	return ""


## The player has looked at `item`: it is no longer new.
func see(item: Resource) -> void:
	if item in unseen:
		unseen.erase(item)
		changed.emit()


## What the Gear worn adds to every activation of the fox's Skills: each piece's power, then the Stamps
## in its Sockets, the areas in order.
func modifiers() -> Array[Modifier]:
	var all: Array[Modifier] = []
	for piece in _worn_gear():
		all.append_array(piece.power)
		if piece.grows_to > 0.0 and _grown > 0:
			all.append(_growth(minf(_grown, piece.grows_to)))
	for stamp in _worn_stamps():
		if stamp.modifier:
			all.append(stamp.modifier)
	return all


## A new Round starts (see GLOSSARY.md), or any Level outside one: a piece that grows with each kill starts
## again.
func start_round() -> void:
	_grown = 0


## The fox killed `victim`: its Clover stamps heal it, and a piece that grows with each kill does.
func on_killed(_victim: Character) -> void:
	if _worn_gear().any(func(piece: GearPiece) -> bool: return piece.grows_to > 0.0):
		_grown += 1
	var heals := 0.0
	for stamp in _worn_stamps():
		heals += stamp.heals_on_kill
	player.health.heal(heals)


## The fox picked up a carrot: with a piece for it, that one flies at the nearest Enemy, as one it throws.
func on_carrot_picked_up() -> void:
	if not _worn_gear().any(func(piece: GearPiece) -> bool: return piece.throws_carrots):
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


# A Hit landed on the fox: the quills of a worn piece answer everyone around it, at the end of the step,
# as another Burst may be landing right now.
func _on_player_hit(_hit: Hit, _direction: Vector3) -> void:
	var damage := 0.0
	for piece in _worn_gear():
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
	var change := NumberChange.new()
	change.number = Skill.DAMAGE
	change.kind = NumberChange.Kind.MORE
	change.amount = kills
	var grown := Modifier.new()
	grown.title = "%d%% more Damage from kills" % int(kills)
	grown.number_changes = [change]
	return grown


## Everything in it as plain values, for a save.
func save_data() -> Dictionary:
	var gear := {}
	for piece in _sockets:
		gear[String(piece.word)] = _sockets[piece].map(func(stamp: Stamp) -> String: return stamp.word() if stamp else "")
	var worn := {}
	for area_name: StringName in Appearance.AREAS:
		var piece := player.appearance.worn(Appearance.AREAS[area_name])
		worn[String(area_name)] = String(piece.word) if piece and not piece.is_natural() else "none"
	return {
		"gear": gear,
		"worn": worn,
		"stamps": stamps.map(func(stamp: Stamp) -> String: return stamp.word()),
		"opened": opened.keys(),
	}


## Puts back what save_data() gave. A piece or a Stamp the game no longer has is left out, and so is what
## isn't of its type.
func load_data(data: Dictionary) -> void:
	start_anew()
	var gear := _dictionary(data.get("gear"))
	if not gear.is_empty():
		_sockets.clear()
	for word: String in gear:
		var piece := player.appearance.body.piece_called(StringName(word))
		if piece == null:
			continue
		var held: Array = _array(gear[word]).slice(0, MOST_SOCKETS).map(_stamp_called)
		_sockets[piece] = held
	for word: Variant in _array(data.get("stamps")):
		var stamp := _stamp_called(word)
		if stamp:
			stamps.append(stamp)
	for place: Variant in _array(data.get("opened")):
		opened[str(place)] = true
	var worn := _dictionary(data.get("worn"))
	for area_name: String in worn:
		if not Appearance.AREAS.has(StringName(area_name)):
			continue
		var word := StringName(str(worn[area_name]))
		var piece := player.appearance.body.piece_called(word)
		if word == &"none" or (piece and piece in _sockets):
			player.appearance.wear(Appearance.AREAS[StringName(area_name)], word)
	_tell(worn_changed)


static func _dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _array(value: Variant) -> Array:
	return value if value is Array else []


## The Stamp a save calls `saved`, or null: a Socket saved empty, or a Stamp that is gone.
static func _stamp_called(saved: Variant) -> Stamp:
	var word := str(saved)
	var grade := word.get_slice("_", 1)
	return Stamp.named(StringName(word.get_slice("_", 0)), grade.to_int()) if grade.is_valid_int() else null


# Owns `piece`, with the Sockets every copy has. Nothing for a bare head or a natural part.
func _own(piece: GearPiece) -> void:
	if piece == null or piece.is_natural() or piece in _sockets:
		return
	var empty: Array = []
	empty.resize(piece.sockets)
	_sockets[piece] = empty


func _worn_gear() -> Array[GearPiece]:
	var found: Array[GearPiece] = []
	for area: GearPiece.Area in GearPiece.Area.values():
		var piece := player.appearance.worn(area)
		if piece and not piece.is_natural():
			found.append(piece)
	return found


func _worn_stamps() -> Array[Stamp]:
	var found: Array[Stamp] = []
	for piece in _worn_gear():
		for stamp in sockets(piece):
			if stamp:
				found.append(stamp)
	return found


# The Appearance changed, by the player or by the `gear` console command, which wears what isn't owned:
# that is owned from then on.
func _on_chosen() -> void:
	for piece in _worn_gear():
		_own(piece)
	_tell(worn_changed)


func _tell(what: Signal) -> void:
	_update_health()
	what.emit()
	changed.emit()


func _update_health() -> void:
	var most := _base_health
	for stamp in _worn_stamps():
		most += stamp.health
	player.health.set_most(most)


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
	if args.size() == 2:
		var item: Resource = null
		if args[0] == "stamp":
			item = _stamp_called(args[1])
		elif args[0] == "gear":
			item = player.appearance.body.piece_called(StringName(args[1]))
		if item:
			gain(item)
			return "Gained %s" % item.get(&"title")
	return "Usage: loot all | loot stamp <%s> | loot gear <piece>" % "|".join(_stamp_words())


## Every piece of Gear with every Socket open, and three of each Stamp of the first grade: for trying things
## out.
func own_everything() -> void:
	for piece in player.appearance.body.pieces:
		_own(piece)
	for piece in _sockets:
		_sockets[piece].resize(MOST_SOCKETS)
	for kind in Stamp.KINDS:
		for copy in PRESSED:
			stamps.append(Stamp.named(kind, 1))
	changed.emit()
