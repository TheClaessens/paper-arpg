class_name Patch
extends Node3D
## A Patch (see GLOSSARY.md): the bed Carrot Patch puts on the ground. Each physics frame it slows every
## hostile Character on it (see Character.slow()): all the way for the Root time after it first stepped on
## it, then by its Slow. Its carrots grow one by one, beside it, so they outlive it. It lies beside its
## Character and reads its activation's Snapshot, so it outlives both; a Level change frees it.

## How long it takes to come up and to go again, in seconds.
const RISES := 0.25
const SINKS := 0.3
## When its first carrot comes up and how long after it each next one does, in seconds.
const FIRST_CARROT := 1.0
const NEXT_CARROT := 1.5
## How far from its middle its carrots grow, as a share of its radius.
const CARROTS_OUT := 0.6

## What grows on it: a scene whose root is a Node3D.
@export var carrot: PackedScene
## What holds an Enemy: a scene whose root is a Node3D, which stands at its feet meanwhile.
@export var roots: PackedScene

## Its activation's Snapshot, and the layers of whom it slows. Set before it enters the tree.
var snapshot: Snapshot
var mask := 0

var _left := 0.0 # how long it lies there still, in seconds
var _age := 0.0 # how long it has lain there
var _grown := 0 # how many carrots have come up
var _held_for: Dictionary[int, float] = {} # how long it holds each still, by instance id; kept once it is up
var _roots: Dictionary[int, Node3D] = {} # what holds each it holds now, by instance id
var _on_it: Dictionary[int, bool] = {} # who it slows now, by instance id: an Enemy may be freed meanwhile

@onready var _look: Node3D = $Look # made for a radius of 1


func _ready() -> void:
	_left = snapshot.number(CarrotPatch.PATCH_DURATION)
	var full := Vector3.ONE * snapshot.number(CarrotPatch.PATCH_RADIUS)
	_look.scale = full * 0.2
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_look, ^"scale", full, RISES)


func _physics_process(delta: float) -> void:
	_left -= delta
	_age += delta
	if _left <= 0.0:
		end()
		return
	_slow_who_is_here(delta)
	if _grown < snapshot.count(CarrotPatch.CARROTS_GROWN, 0) and _age >= FIRST_CARROT + NEXT_CARROT * _grown:
		_grow_carrot()


func _exit_tree() -> void:
	_let_go_of_all()


## Ends it: it lets go of everyone and shrinks away.
func end() -> void:
	if not is_physics_processing(): # it has ended already
		return
	set_physics_process(false)
	_let_go_of_all()
	var sink := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	sink.tween_property(_look, ^"scale", _look.scale * 0.01, SINKS)
	sink.tween_callback(queue_free)


## Slows everyone on it, and lets go of whoever has left it.
func _slow_who_is_here(delta: float) -> void:
	var here: Dictionary[int, bool] = {}
	for hurtbox in Hurtbox.around(get_world_3d(), global_position, snapshot.number(CarrotPatch.PATCH_RADIUS), mask):
		var character: Character = hurtbox.get_parent()
		var id := character.get_instance_id()
		character.slow(self, 1.0 if _holds(character, delta) else snapshot.number(CarrotPatch.SLOW) / 100.0)
		here[id] = true
	for id in _on_it:
		if id not in here:
			_let_go(id)
	_on_it = here


## Whether it holds `character`, who is on it, in place: for the Root time from its first step on it, once.
func _holds(character: Character, delta: float) -> bool:
	var id := character.get_instance_id()
	var left: float = _held_for.get(id, snapshot.number(CarrotPatch.ROOT_TIME))
	_held_for[id] = maxf(0.0, left - delta)
	if left <= 0.0:
		_free_roots(id)
		return false
	if id not in _roots:
		_roots[id] = roots.instantiate()
		add_child(_roots[id])
	_roots[id].global_position = character.global_position
	return true


func _free_roots(id: int) -> void:
	if id in _roots:
		_roots[id].queue_free()
		_roots.erase(id)


## Brings up its next carrot: evenly around its middle, or nearer to it where there is no open ground.
func _grow_carrot() -> void:
	var turn := TAU * _grown / snapshot.count(CarrotPatch.CARROTS_GROWN, 1)
	var spot := global_position + Vector3.BACK.rotated(Vector3.UP, turn) * snapshot.number(CarrotPatch.PATCH_RADIUS) * CARROTS_OUT
	while spot != global_position and not LandingSpot.on_open_ground(get_world_3d(), spot):
		spot = spot.move_toward(global_position, LandingSpot.STEP)
	var grown: Node3D = carrot.instantiate()
	grown.position = spot
	add_sibling(grown)
	_grown += 1


func _let_go(id: int) -> void:
	_free_roots(id)
	var character := instance_from_id(id) as Character # null once it is freed
	if character:
		character.slow(self, 0.0)


func _let_go_of_all() -> void:
	for id in _on_it:
		_let_go(id)
	_on_it.clear()
