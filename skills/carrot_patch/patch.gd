class_name Patch
extends Node3D
## A Patch (see GLOSSARY.md): the bed Carrot Patch puts on the ground. Each physics frame it slows every
## hostile Character on it (see Character.slow()). It lies beside its Character and reads its activation's
## Snapshot, so it outlives both; a Level change frees it.

## How long it takes to come up and to go again, in seconds.
const RISES := 0.25
const SINKS := 0.3

## Its activation's Snapshot, and the layers of whom it slows. Set before it enters the tree.
var snapshot: Snapshot
var mask := 0

var _left := 0.0 # how long it lies there still, in seconds
var _on_it: Dictionary[int, bool] = {} # who it slows now, by instance id: an Enemy may be freed meanwhile

@onready var _look: Node3D = $Look # made for a radius of 1


func _ready() -> void:
	_left = snapshot.number(CarrotPatch.PATCH_DURATION)
	var full := Vector3.ONE * snapshot.number(CarrotPatch.PATCH_RADIUS)
	_look.scale = full * 0.2
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_look, ^"scale", full, RISES)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		end()
	else:
		_slow_who_is_here()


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
func _slow_who_is_here() -> void:
	var here: Dictionary[int, bool] = {}
	for hurtbox in Hurtbox.around(get_world_3d(), global_position, snapshot.number(CarrotPatch.PATCH_RADIUS), mask):
		var character: Character = hurtbox.get_parent()
		character.slow(self, snapshot.number(CarrotPatch.SLOW) / 100.0)
		here[character.get_instance_id()] = true
	for id in _on_it:
		if id not in here:
			_let_go(id)
	_on_it = here


func _let_go(id: int) -> void:
	var character := instance_from_id(id) as Character # null once it is freed
	if character:
		character.slow(self, 0.0)


func _let_go_of_all() -> void:
	for id in _on_it:
		_let_go(id)
	_on_it.clear()
