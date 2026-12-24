class_name Rain
extends Node3D
## The carrots of one activation of Carrot Rain, falling around where this stands. Each lands on open ground
## and lands the activation's Hit on whoever is near and in sight, pushing them away from it. It lies
## beside its Character and is gone once the last has landed; a Level change frees it sooner.

## Turning each carrot's place by this much from the one before spreads them evenly over the area.
const GOLDEN_ANGLE := 2.39996

## How long until the first carrot lands, and from the first to the last, in seconds.
@export var starts := 0.45
@export var lasts := 0.9
## How long each carrot falls, and from how high, in seconds and world units.
@export var fall_time := 0.28
@export var height := 5.0
## A carrot as it falls: a scene whose root is a Node3D, standing on its point.
@export var carrot: PackedScene
## What shows where one lands: a scene whose root is a Node3D, which plays and frees itself.
@export var splash: PackedScene
## The Sound of each landing.
@export var land_sound: AudioStream

## The activation's Hit, and the same one for the last carrot, which freezes the world. Set before it enters
## the tree.
var hit: Hit
var last_hit: Hit

var _age := 0.0 # in seconds
var _spots: Array[Vector3] = [] # where each carrot lands, in the order they do
var _falling: Array[Node3D] = [] # the carrots that have started to fall, in that order
var _landed := 0


func _physics_process(delta: float) -> void:
	if _spots.is_empty(): # now, as it wasn't in place yet when it was ready
		_pick_spots()
	_age += delta
	while _falling.size() < _spots.size() and _age >= _lands_at(_falling.size()) - fall_time:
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
		queue_free()


## Where each carrot lands, in the order they do. Empty until its first physics frame.
func landing_spots() -> Array[Vector3]:
	return _spots


## When carrot `i` lands, in seconds from the start.
func _lands_at(i: int) -> float:
	return starts + lasts * i / maxf(1.0, _spots.size() - 1.0)


## Spreads the carrots evenly over the area, each a little off its place, to land in a random order. One
## that would land in a wall or off the floor lands nearer the middle, on the first open ground there.
func _pick_spots() -> void:
	var count := hit.snapshot.count(CarrotRain.CARROTS, 1)
	var radius := hit.snapshot.number(CarrotRain.RAIN_RADIUS)
	var turn := randf() * TAU
	for i in count:
		var out := radius * sqrt((i + randf()) / count)
		var spot := global_position + Vector3.RIGHT.rotated(Vector3.UP, turn + i * GOLDEN_ANGLE) * out
		while spot != global_position and not LandingSpot.on_open_ground(get_world_3d(), spot):
			spot = spot.move_toward(global_position, LandingSpot.STEP)
		_spots.append(spot)
	_spots.shuffle()


func _land(i: int) -> void:
	var spot := _spots[i]
	_falling[i].hide()
	Sounds.play(land_sound)
	var landing := last_hit if i == _spots.size() - 1 else hit
	var pushes: Dictionary[Hurtbox, Vector3] = {}
	for hurtbox in Hurtbox.in_sight(get_world_3d(), spot, hit.snapshot.number(CarrotRain.HIT_RADIUS), hit.mask):
		var away := (hurtbox.global_position - spot) * Vector3(1.0, 0.0, 1.0)
		pushes[hurtbox] = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
	landing.land(pushes)
	var shown: Node3D = splash.instantiate()
	shown.position = spot # before it enters: it plays at once
	add_sibling(shown)
