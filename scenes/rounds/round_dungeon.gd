class_name RoundDungeon
extends Dungeon
## One Dungeon of a Round (see GLOSSARY.md): smaller than others, its Packs drawn from several Enemy kinds
## and made as tough as its Round asks, with Registered Enemies among them. One of those stands in the Exit
## room, and a ribbon closes the Exit until it is dead. In the Round's last Dungeon that one is the
## Guardian.

## How a Registered Enemy differs from its kind, and the Guardian from a Registered one.
const REGISTERED_HEALTH := 3.0
const REGISTERED_DAMAGE := 1.5
const REGISTERED_SIZE := 1.25
const GUARDIAN_HEALTH := 2.0
const GUARDIAN_WIND_UP := 1.3
const GUARDIAN_SIZE := 1.25
## What a Registered Enemy leaves, and the Guardian: from Depth 3 on it may leave Gear found nowhere else.
const ELITE_DROPS := preload("res://loot/tables/elite.tres")
const BOSS_DROPS := preload("res://loot/tables/boss.tres")
const GUARDIAN_DROPS := preload("res://loot/tables/guardian.tres")
const GUARDIAN_DROPS_FROM := 3
const DEPTHS_PER_LOOK := 2
## The files of what it looks like (each a GardenLook), two Depths each, then from the first again. Paths, so
## that only the one it shows is in memory.
const LOOKS: Array[String] = [
	"res://scenes/rounds/looks/garden.tres",
	"res://scenes/rounds/looks/snow.tres",
	"res://scenes/rounds/looks/burrow.tres",
	"res://scenes/rounds/looks/lantern.tres",
]
## How far apart Enemies stand that stand together, in metres.
const TOGETHER := 0.45
## How much of the Guardian's Dungeon the camera shows from top to bottom, in world units.
const GUARDIAN_VIEW := 8.5
## The Exit room's sides in the Guardian's Dungeon, in cells.
const GUARDIAN_ROOM := Vector2i(9, 11)
## An Enemy this near the player is made at once, in metres: farther than the camera shows, than the maps draw
## and than any Skill reaches.
const NEAR := 16.0
## How many of the farther ones are made each frame.
const MADE_A_FRAME := 2
## The red wax at a Registered Enemy's feet.
const WAX := preload("res://scenes/rounds/wax.tscn")

## The Enemy kinds its Packs are drawn from.
@export var kinds: Array[RoundKind] = []
## The Guardians of the deeper Rounds, in place of a Registered Enemy.
@export var guardians: Array[RoundKind] = []
## The Guardian of every fifth Depth.
@export var boss_kind: PackedScene
## The ribbon's print once torn.
@export var torn_ribbon: Texture2D
## The Sound of it tearing.
@export var tear_sound: AudioStream

## The Round it is part of. Set it before the Dungeon enters the tree.
var round: Round
## Whether its far Enemies are made in the frames after it enters the tree, never near the player. Set it
## before then too. Off, all of them are there from the start.
var makes_far_later := false
## The Enemy that keeps the Exit: the Guardian in the last Dungeon.
var keeper: Enemy

var _still_to_make: Array[Waiting] = []
var _draw := RandomNumberGenerator.new() # draws the kinds, apart from what lays out the rooms

@onready var _ribbon: Sprite3D = $Ribbon


## An Enemy still to be made: what it will be is decided already, so when it is made changes nothing else.
class Waiting:
	var kind: PackedScene
	var spot: Vector2
	var registered: bool


func _enter_tree() -> void:
	if is_node_ready():
		return # the Console's `collisions` takes the scene out of the tree and puts it back
	($Garden as Garden).wear(look())


func look() -> GardenLook:
	return LoadAhead.take(look_file(round.depth)) as GardenLook


static func look_file(depth: int) -> String:
	return LOOKS[(depth - 1) / DEPTHS_PER_LOOK % LOOKS.size()]


func _ready() -> void:
	drop_level = round.depth
	_draw.seed = seed + round.depth
	tuning = tuning.duplicate()
	tuning.enemies_per_pack += Vector2i.ONE * round.more_per_pack()
	if round.is_last():
		tuning.exit_room_size = GUARDIAN_ROOM
	super()
	if not plan.is_laid_out:
		return # an empty Dungeon, which has said why
	_exit.monitoring = false
	var out_of_wall := -Vector3(layout.stairs_toward.x, 0.0, layout.stairs_toward.y)
	_ribbon.position = _exit.position + out_of_wall * 0.55 + Vector3.UP * 0.5
	_ribbon.rotation.y = 0.0 if out_of_wall.x == 0.0 else PI / 2.0
	keeper.sunk.connect(_open_exit)
	set_process(not _still_to_make.is_empty())


# Made all at once, the Enemies make the frame that changes Levels a long one.
func _process(_delta: float) -> void:
	var later: Array[Waiting] = []
	var made := 0
	for waiting in _still_to_make:
		if made < MADE_A_FRAME or _is_near_player(waiting.spot):
			_make(waiting.kind, waiting.spot, false, waiting.registered)
			made += 1
		else:
			later.append(waiting)
	_still_to_make = later
	set_process(not _still_to_make.is_empty())


# Whether the player's Character or its Ally is within NEAR of `spot`.
func _is_near_player(spot: Vector2) -> bool:
	for node in get_tree().get_nodes_in_group(Faction.group(Faction.Id.PLAYER)):
		var at := (node as Character).global_position
		if spot.distance_to(Vector2(at.x, at.z)) <= NEAR:
			return true
	return false


## The Guardian, or null in a Dungeon that isn't its Round's last.
func guardian() -> Enemy:
	return keeper if round.is_last() else null


## How much of it the camera shows from top to bottom, in world units.
func view_height() -> float:
	return GUARDIAN_VIEW if round.is_last() else Game.VIEW_HEIGHT


## Starts making the plan of its Round's next Dungeon, with Seed `next_seed`, on another thread.
func plan_next(next_seed: int) -> DungeonPlan:
	var next_tuning := tuning.duplicate() as DungeonTuning # this Round's Packs are as big in each
	if round.number + 1 >= Round.DUNGEONS:
		next_tuning.exit_room_size = GUARDIAN_ROOM
	var next := DungeonPlan.new(next_seed, next_tuning, _region.navigation_mesh.duplicate() as NavigationMesh)
	next.start()
	return next


func _open_exit() -> void:
	Sounds.play(tear_sound)
	_ribbon.texture = torn_ribbon
	_exit.monitoring = true # a player already standing in it enters it now


func _place_packs() -> void:
	var exit_room := layout.main_path_length - 1
	var registered := _registered_packs(exit_room)
	var alone := _lone_guardian()
	if alone:
		_place(alone, layout.middle_of(exit_room), true)
	var in_room: Dictionary[RoundKind, int] = {}
	var room := -1
	for pack in layout.packs:
		if alone and pack.room == exit_room:
			continue
		if pack.room != room: # a room's Packs come one after the other
			room = pack.room
			in_room.clear()
		var keeps := room == exit_room and keeper == null
		for i in pack.spots.size():
			var first := i == 0
			var is_registered := first and (keeps or pack in registered)
			var kind := _kind(is_registered, in_room)
			in_room[kind] = in_room.get(kind, 0) + 1
			_place(kind.enemy, pack.spots[i], first and keeps, is_registered)
			for other in range(1, kind.together if not is_registered else 1):
				var beside := pack.spots[i] + Vector2.from_angle(other * TAU / kind.together) * TOGETHER
				var inside := Rect2(layout.rooms[room]).grow(-tuning.pack_inset)
				_place(kind.enemy, beside.clamp(inside.position, inside.end), false)


# The Guardian that stands alone in the last Exit room: the Boss, or one of `guardians`. Null for a Depth or
# a Dungeon without one, whose keeper is a Registered Enemy with a Pack around it.
func _lone_guardian() -> PackedScene:
	if not round.is_last():
		return null
	if round.has_boss():
		return boss_kind
	var here := guardians.filter(func(kind: RoundKind) -> bool: return kind.from_depth <= round.depth)
	return _drawn(here).enemy if not here.is_empty() else null


# The Packs that hold a Registered Enemy: one in a side room first, then any but the Exit room's.
func _registered_packs(exit_room: int) -> Array[DungeonLayout.Pack]:
	var side: Array[DungeonLayout.Pack] = []
	var others: Array[DungeonLayout.Pack] = []
	for pack in layout.packs:
		if pack.room > exit_room:
			side.append(pack)
		elif pack.room < exit_room:
			others.append(pack)
	var chosen: Array[DungeonLayout.Pack] = []
	if not side.is_empty():
		chosen.append(side.pop_at(_draw.randi_range(0, side.size() - 1)))
	others.append_array(side)
	while chosen.size() < round.registered() and not others.is_empty():
		chosen.append(others.pop_at(_draw.randi_range(0, others.size() - 1)))
	return chosen


# One Enemy kind of this Depth, given how many of each are `in_room` already.
func _kind(to_register: bool, in_room: Dictionary[RoundKind, int]) -> RoundKind:
	return _drawn(kinds.filter(func(kind: RoundKind) -> bool:
		return kind.from_depth <= round.depth and (kind.can_be_registered or not to_register) \
				and (kind.most_in_room == 0 or in_room.get(kind, 0) < kind.most_in_room)))


# One of `from`, by weight.
func _drawn(from: Array[RoundKind]) -> RoundKind:
	var weights := PackedFloat32Array(from.map(func(kind: RoundKind) -> float: return kind.weight))
	return from[_draw.rand_weighted(weights)]


# Makes an Enemy now, or puts it off if it is far enough. The keeper never waits: the Exit and the Boss bar
# need it.
func _place(kind: PackedScene, spot: Vector2, keeps: bool, registered := false) -> void:
	if not makes_far_later or keeps or spot.distance_to(layout.entrance) <= NEAR:
		_make(kind, spot, keeps, registered)
		return
	var waiting := Waiting.new()
	waiting.kind = kind
	waiting.spot = spot
	waiting.registered = registered
	_still_to_make.append(waiting)


func _make(kind: PackedScene, spot: Vector2, keeps: bool, registered: bool) -> void:
	var enemy := kind.instantiate() as Enemy
	enemy.make_tougher(round.health_factor(), round.damage_factor(), round.speed_factor())
	enemy.brings_tougher = Vector3(round.health_factor(), round.damage_factor(), round.speed_factor())
	if registered:
		_register(enemy, keeps and round.is_last())
		enemy.drops = ELITE_DROPS
	if keeps:
		keeper = enemy
		if round.is_last():
			enemy.drops = GUARDIAN_DROPS if round.depth >= GUARDIAN_DROPS_FROM else BOSS_DROPS
	enemy.position = _metres(spot)
	_packs.add_child(enemy)


# Makes `enemy` a Registered one, or the Guardian. Before it enters the tree.
func _register(enemy: Enemy, as_guardian: bool) -> void:
	enemy.make_tougher(REGISTERED_HEALTH, REGISTERED_DAMAGE)
	var size := REGISTERED_SIZE
	if as_guardian:
		size *= GUARDIAN_SIZE
		enemy.title = "The Guardian"
		enemy.make_tougher(GUARDIAN_HEALTH, 1.0)
		(enemy.get_node("HealthBar") as VisualInstance3D).layers = 0 # the Boss bar shows it
		var stagger := enemy.get_node_or_null("Stagger")
		if stagger: # without one it is never staggered
			stagger.free()
		var wind_up := enemy.get_node_or_null("WindUp") as WindUp
		if wind_up:
			wind_up.seconds *= GUARDIAN_WIND_UP
		for use: SkillUse in enemy.find_children("*", "SkillUse", true, false):
			use.wind_up *= GUARDIAN_WIND_UP # below 0 it has none of its own, and stays so
	var standee := enemy.get_node("Standee") as Standee
	standee.pixel_size *= size
	standee.foot_scale *= size
	for over_head: String in ["HealthBar", "LostMark", "FloatingNumbers"]:
		(enemy.get_node(over_head) as Node3D).position.y *= size
	var wax := WAX.instantiate() as Node3D
	wax.scale = Vector3.ONE * size
	enemy.add_child(wax)
