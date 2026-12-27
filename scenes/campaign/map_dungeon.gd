class_name MapDungeon
extends Dungeon
## A map's seeded approach. One Registered Enemy keeps the Exit closed.
## The Boss waits in its own arena beyond the stairs.

const REGISTERED_HEALTH := 3.0
const REGISTERED_DAMAGE := 1.5
const REGISTERED_SIZE := 1.25
const ELITE_DROPS := preload("res://loot/tables/elite.tres")
## How far apart Enemies stand that stand together, in metres.
const TOGETHER := 0.45
## An Enemy this near the player is made at once, in metres: farther than the camera shows, than the maps draw
## and than any Skill reaches.
const NEAR := 16.0
## How many of the farther ones are made each frame.
const MADE_A_FRAME := 2
## The red wax at a Registered Enemy's feet.
const WAX := preload("res://scenes/campaign/wax.tscn")

## The Enemy kinds its Packs are drawn from.
@export var kinds: Array[MapKind] = []
## The ribbon's print once torn.
@export var torn_ribbon: Texture2D
## The Sound of it tearing.
@export var tear_sound: AudioStream

var run: MapRun
## Whether its far Enemies are made in the frames after it enters the tree, never near the player. Set it
## before then too. Off, all of them are there from the start.
var makes_far_later := false
## The Registered Enemy that keeps the Exit.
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
	return LoadAhead.take(run.look_file()) as GardenLook


## Check the layout before charging for the map.
func prepare(for_run: MapRun, for_seed: int) -> bool:
	run = for_run
	seed = for_seed
	var region := $NavigationRegion3D as NavigationRegion3D
	plan = DungeonPlan.new(seed, tuning, region.navigation_mesh.duplicate() as NavigationMesh)
	plan.make()
	return plan.is_laid_out


func _ready() -> void:
	drop_level = 18 if run.is_floodgate() else 16
	_draw.seed = seed + run.destination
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


func _open_exit() -> void:
	Sounds.play(tear_sound)
	_ribbon.texture = torn_ribbon
	_exit.monitoring = true # a player already standing in it enters it now


func _place_packs() -> void:
	var exit_room := layout.main_path_length - 1
	var registered := _registered_packs(exit_room)
	var in_room: Dictionary[MapKind, int] = {}
	var room := -1
	for pack in layout.packs:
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
	while chosen.size() < (3 if run.is_floodgate() else 2) and not others.is_empty():
		chosen.append(others.pop_at(_draw.randi_range(0, others.size() - 1)))
	return chosen


# One Enemy kind of this tier, given how many of each are `in_room` already.
func _kind(to_register: bool, in_room: Dictionary[MapKind, int]) -> MapKind:
	return _drawn(kinds.filter(func(kind: MapKind) -> bool:
		return kind.tier <= run.tier() and (kind.can_be_registered or not to_register) \
				and (kind.most_in_room == 0 or in_room.get(kind, 0) < kind.most_in_room)))


# One of `from`, by weight.
func _drawn(from: Array[MapKind]) -> MapKind:
	var weights := PackedFloat32Array(from.map(func(kind: MapKind) -> float: return kind.weight))
	return from[_draw.rand_weighted(weights)]


# Makes an Enemy now, or puts it off if it is far enough. The keeper never waits: the Exit needs it.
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
	var factors := Vector3(3.6, 1.85, 1.1) if run.is_floodgate() else Vector3(3.0, 1.65, 1.0)
	enemy.make_tougher(factors.x, factors.y, factors.z)
	enemy.brings_tougher = factors
	if registered:
		_register(enemy)
		enemy.drops = ELITE_DROPS
	if keeps:
		keeper = enemy
	enemy.position = _metres(spot)
	_packs.add_child(enemy)


func _register(enemy: Enemy) -> void:
	enemy.make_tougher(REGISTERED_HEALTH, REGISTERED_DAMAGE)
	var size := REGISTERED_SIZE
	var standee := enemy.get_node("Standee") as Standee
	standee.pixel_size *= size
	standee.foot_scale *= size
	for over_head: String in ["HealthBar", "LostMark", "FloatingNumbers"]:
		(enemy.get_node(over_head) as Node3D).position.y *= size
	var wax := WAX.instantiate() as Node3D
	wax.scale = Vector3.ONE * size
	enemy.add_child(wax)
