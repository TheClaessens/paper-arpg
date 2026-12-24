class_name Rain
extends Node3D
## The carrots of one activation of Carrot Rain, falling around where this stands. Each lands on open ground
## and lands the activation's Hit on whoever is near and in sight, pushing them away from it. A giant one
## (`giant`) lands in the middle and hits everyone in the area. The first to land leave the carrots that stay.
## With Carrot Rain's Nodes for it, it follows the nearest Enemy under a storm cloud, and each carrot breaks
## the ground where it lands: a Patch of its own. It lies beside its Character and is gone once the last
## has landed; a Level change frees it sooner. With the Gear for it (Skill.COMES_BACK) it then falls once
## more.

## Turning each carrot's place by this much from the one before spreads them evenly over the area.
const GOLDEN_ANGLE := 2.39996
## How far from where a giant carrot lands the carrots it leaves lie, in world units.
const PIECES_OUT := 0.7
## How far away it still follows an Enemy, in world units.
const FOLLOWS_WITHIN := 7.0

## How long until the first carrot lands, and from the first to the last, in seconds.
@export var starts := 0.45
@export var lasts := 0.9
## Whether its carrots are giant ones, each made of as many as Carrots in one says.
@export var giant := false
## How long each carrot falls, and from how high, in seconds and world units.
@export var fall_time := 0.28
@export var height := 5.0
## A carrot as it falls: a scene whose root is a Node3D, standing on its point.
@export var carrot: PackedScene
## What shows where one lands: a scene whose root is a Node3D, which plays and frees itself. A giant one's is
## made for a reach of 1, and scaled to the real one.
@export var splash: PackedScene
## The cloud over one that follows: a scene whose root is a Node3D.
@export var cloud: PackedScene
## The broken ground a carrot leaves: a scene whose root is a Patch.
@export var crater: PackedScene
## The Sound of each landing.
@export var land_sound: AudioStream
## What a carrot that stays is: a scene whose root is a Node3D.
@export var stays: PackedScene

## The activation's Hit, and the same one for the last carrot, which freezes the world. Set before it enters
## the tree.
var hit: Hit
var last_hit: Hit

var _age := 0.0 # in seconds
var _places: Array[Vector2] = [] # where in the area each carrot lands, in the order they do: its turn, how far out
var _spots: Array[Vector3] = [] # where that is in the world: settled as it starts to fall
var _falling: Array[Node3D] = [] # the carrots that have started to fall, in that order
var _landed := 0


func _physics_process(delta: float) -> void:
	if _spots.is_empty(): # now, as it wasn't in place yet when it was ready
		_pick_spots()
		if _follows():
			add_child(cloud.instantiate())
	_age += delta
	if _follows() and _falling.size() < _spots.size():
		_follow(delta)
	while _falling.size() < _spots.size() and _age >= _lands_at(_falling.size()) - fall_time:
		_spots[_falling.size()] = _spot_of(_falling.size())
		var next: Node3D = carrot.instantiate()
		add_child(next)
		_falling.append(next)
	for i in range(_landed, _falling.size()):
		var left_to_fall := maxf(0.0, (_lands_at(i) - _age) / fall_time)
		_falling[i].global_position = _spots[i] + Vector3.UP * height * left_to_fall
	while _landed < _falling.size() and _age >= _lands_at(_landed):
		_land(_landed)
		_landed += 1
	if _landed == _spots.size():
		if hit.snapshot.comes_back():
			_fall_again()
		queue_free()


## Another Rain like it, around where it is now, for what comes back of its activation.
func _fall_again() -> void:
	var again: Rain = (load(scene_file_path) as PackedScene).instantiate()
	again.hit = hit.echo()
	again.last_hit = last_hit.echo()
	add_sibling(again)
	again.global_position = global_position


## Where each carrot lands, in the order they do. Empty until its first physics frame.
func landing_spots() -> Array[Vector3]:
	return _spots


## When carrot `i` lands, in seconds from the start.
func _lands_at(i: int) -> float:
	return starts + lasts * i / maxf(1.0, _spots.size() - 1.0)


## Spreads the carrots evenly over the area, each a little off its place, to land in a random order. One
## that would land in a wall or off the floor lands nearer the middle, on the first open ground there.
func _pick_spots() -> void:
	var count := ceili(hit.snapshot.count(CarrotRain.CARROTS, 1) / float(hit.snapshot.count(CarrotRain.CARROTS_IN_ONE, 1)))
	var radius := 0.0 if giant else hit.snapshot.number(CarrotRain.RAIN_RADIUS)
	var turn := randf() * TAU
	for i in count:
		_places.append(Vector2(turn + i * GOLDEN_ANGLE, radius * sqrt((i + randf()) / count)))
	_places.shuffle()
	for i in count:
		_spots.append(_spot_of(i))


## Where carrot `i` would land if it fell now.
func _spot_of(i: int) -> Vector3:
	var middle := LandingSpot.nearest_open_ground(get_world_3d(), global_position) # it can hang over a prop
	return _open_spot(middle, _places[i].x, _places[i].y)


func _follows() -> bool:
	return hit.snapshot.number(CarrotRain.FOLLOW_SPEED) > 0.0


## Goes toward the nearest Enemy in sight: so over low props, but never through a wall.
func _follow(delta: float) -> void:
	var positions: Array[Vector3] = []
	for hurtbox in Hurtbox.in_sight(get_world_3d(), global_position, FOLLOWS_WITHIN, hit.mask):
		positions.append(hurtbox.global_position)
	var nearest := Hurtbox.nearest_to(global_position, positions, INF)
	if nearest < 0:
		return
	var to := Vector3(positions[nearest].x, global_position.y, positions[nearest].z)
	global_position = global_position.move_toward(to, hit.snapshot.number(CarrotRain.FOLLOW_SPEED) * delta)


## The spot `out` away from `middle`, turned by `turn`, or the first open ground nearer the middle.
func _open_spot(middle: Vector3, turn: float, out: float) -> Vector3:
	var spot := middle + Vector3.RIGHT.rotated(Vector3.UP, turn) * out
	while spot != middle and not LandingSpot.on_open_ground(get_world_3d(), spot):
		spot = spot.move_toward(middle, LandingSpot.STEP)
	return spot


func _land(i: int) -> void:
	var spot := _spots[i]
	_falling[i].hide()
	Sounds.play(land_sound)
	var landing := last_hit if i == _spots.size() - 1 else hit
	var pushes: Dictionary[Hurtbox, Vector3] = {}
	var reach := hit.snapshot.number(CarrotRain.RAIN_RADIUS if giant else CarrotRain.HIT_RADIUS)
	for hurtbox in Hurtbox.in_sight(get_world_3d(), spot, reach, hit.mask):
		var away := (hurtbox.global_position - spot) * Vector3(1.0, 0.0, 1.0)
		pushes[hurtbox] = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
	landing.land(pushes)
	var shown: Node3D = splash.instantiate()
	shown.scale = Vector3.ONE * (reach if giant else 1.0)
	shown.position = spot # before it enters: it plays at once
	add_sibling(shown)
	_leave_carrots(i)
	if hit.snapshot.number(CarrotRain.CRATER_DURATION) > 0.0:
		_break_ground(spot, reach)


## Leaves a Crater at `spot` as wide as the carrot's Hit reached: a Patch that only slows.
func _break_ground(spot: Vector3, reach: float) -> void:
	var broken: Patch = crater.instantiate()
	var ground: Dictionary[StringName, float] = {
		CarrotPatch.PATCH_RADIUS: reach,
		CarrotPatch.PATCH_DURATION: hit.snapshot.number(CarrotRain.CRATER_DURATION),
		CarrotPatch.SLOW: hit.snapshot.number(CarrotRain.CRATER_SLOW),
		CarrotPatch.CARROTS_GROWN: 0.0,
		CarrotPatch.ROOT_TIME: 0.0,
	}
	broken.snapshot = Snapshot.new([], ground, [])
	broken.mask = hit.mask
	broken.position = spot
	add_sibling(broken)


## Leaves where carrot `i` landed its share of the carrots that stay: one each for the first to land, or
## around the giant ones when there are more than that.
func _leave_carrots(i: int) -> void:
	var share := maxi(0, ceili((hit.snapshot.count(CarrotRain.CARROTS_THAT_STAY, 0) - i) / float(_spots.size())))
	for piece in share:
		var left: Node3D = stays.instantiate()
		left.position = _open_spot(_spots[i], TAU * piece / share, PIECES_OUT if giant else 0.0)
		add_sibling(left)
