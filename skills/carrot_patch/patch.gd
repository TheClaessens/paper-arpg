class_name Patch
extends Node3D
## A Patch (see GLOSSARY.md): the bed Carrot Patch puts on the ground. Each physics frame it slows every
## hostile Character on it (see Character.slow()): all the way for the Root time after it first stepped on
## it, then by its Slow. Its nettles sting each of them every second. Its carrots grow one by one, beside
## it, so they outlive it, unless it sets off those still on it as it ends. It lies beside its
## Character and reads its activation's Snapshot, so it outlives both; a Level change frees it.

## Its time ran out and `again` grew in its place: with the Gear for it (Skill.COMES_BACK), once, for half
## as long.
signal grew_back(again: Patch)

## How long it takes to come up and to go again, in seconds.
const RISES := 0.25
const SINKS := 0.3
## When its first carrot comes up and how long after it each next one does, in seconds.
const FIRST_CARROT := 1.0
const NEXT_CARROT := 1.5
## How long after it is put down its nettles sting first, and how long after that each next time, in seconds.
const FIRST_STING := 0.5
const NEXT_STING := 1.0
## How long after each other its carrots burst as it ends, in seconds.
const RIPE_AFTER := 0.12
## How far from its middle its carrots grow, as a share of its radius.
const CARROTS_OUT := 0.6

## What grows on it: a scene whose root is a Node3D.
@export var carrot: PackedScene
## What holds an Enemy: a scene whose root is a Node3D, which stands at its feet meanwhile.
@export var roots: PackedScene
## The nettles on it, made for a radius of 1: a scene whose root is a Node3D.
@export var nettles: PackedScene
## The Sounds of its roots taking hold of an Enemy, and of a carrot coming up.
@export var root_sound: AudioStream
@export var grow_sound: AudioStream

## Its activation's Snapshot, and the layers of whom it slows. Set before it enters the tree.
var snapshot: Snapshot
var mask := 0
## The Hit its carrots burst with as it ends, and the one its nettles sting with; each null without its Node.
var ripe_hit: Hit
var nettle_hit: Hit

var _left := 0.0 # how long it lies there still, in seconds
var _age := 0.0 # how long it has lain there
var _grown: Array[Node3D] = [] # the carrots that have come up, some freed since
var _stung := 0 # how many times its nettles have stung
var _held_until: Dictionary[int, float] = {} # the age until which it holds each, by instance id; kept once it is up
var _roots: Dictionary[int, Node3D] = {} # what holds each it holds now, by instance id
var _on_it: Dictionary[int, bool] = {} # who it slows now, by instance id: an Enemy may be freed meanwhile

@onready var _look: Node3D = $Look # made for a radius of 1


func _ready() -> void:
	_left = snapshot.number(CarrotPatch.PATCH_DURATION)
	var full := Vector3.ONE * snapshot.number(CarrotPatch.PATCH_RADIUS)
	_look.scale = full * 0.2
	if nettle_hit:
		_look.add_child(nettles.instantiate())
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_look, ^"scale", full, RISES)


func _physics_process(delta: float) -> void:
	_left -= delta
	_age += delta
	if _left <= 0.0:
		end()
		if snapshot.comes_back():
			_grow_back()
		return
	_slow_who_is_here()
	if _grown.size() < snapshot.count(CarrotPatch.CARROTS_GROWN, 0) and _age >= FIRST_CARROT + NEXT_CARROT * _grown.size():
		_grow_carrot()
	if nettle_hit and _age >= FIRST_STING + NEXT_STING * _stung:
		_sting()


func _exit_tree() -> void:
	_let_go_of_all()


## Ends it: it lets go of everyone, sets off its carrots if they are ripe, and shrinks away.
func end() -> void:
	if not is_physics_processing(): # it has ended already
		return
	set_physics_process(false)
	_let_go_of_all()
	if ripe_hit:
		_set_off_carrots()
	var sink := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	sink.tween_property(_look, ^"scale", _look.scale * 0.01, SINKS)
	sink.tween_callback(queue_free)


func _grow_back() -> void:
	var again: Patch = (load(scene_file_path) as PackedScene).instantiate()
	again.snapshot = snapshot.echo([CarrotPatch.PATCH_DURATION])
	again.mask = mask
	again.ripe_hit = ripe_hit.echo() if ripe_hit else null
	again.nettle_hit = nettle_hit.echo() if nettle_hit else null
	add_sibling(again)
	again.global_position = global_position
	grew_back.emit(again)


## Its nettles sting everyone on it once, but nobody behind a wall.
func _sting() -> void:
	_stung += 1
	var pushes: Dictionary[Hurtbox, Vector3] = {}
	for hurtbox in Hurtbox.in_sight(get_world_3d(), global_position, snapshot.number(CarrotPatch.PATCH_RADIUS), mask):
		pushes[hurtbox] = Vector3.UP # out of the ground, under a Guard, and it pushes nobody
	nettle_hit.land(pushes)


## Sets off each carrot still on it, one after the other.
func _set_off_carrots() -> void:
	var after := 0.0
	for grown: Variant in _grown: # a freed one can't be read as a carrot
		var ripe := grown as LeftBehindCarrot if is_instance_valid(grown) else null
		if ripe and not ripe.used_up:
			ripe.go_off(ripe_hit, after)
			after += RIPE_AFTER


## Slows everyone on it, and lets go of whoever has left it.
func _slow_who_is_here() -> void:
	var here: Dictionary[int, bool] = {}
	for hurtbox in Hurtbox.around(get_world_3d(), global_position, snapshot.number(CarrotPatch.PATCH_RADIUS), mask):
		var character: Character = hurtbox.get_parent()
		var id := character.get_instance_id()
		character.slow(self, 1.0 if _holds(character) else snapshot.number(CarrotPatch.SLOW) / 100.0)
		here[id] = true
	for id in _on_it:
		if id not in here:
			_let_go(id)
	_on_it = here


## Whether it holds `character`, who is on it, in place: for the Root time from its first step on it,
## once, even if it is pushed off meanwhile.
func _holds(character: Character) -> bool:
	var id := character.get_instance_id()
	if id not in _held_until:
		_held_until[id] = _age + snapshot.number(CarrotPatch.ROOT_TIME)
	if _age >= _held_until[id]:
		_free_roots(id)
		return false
	if id not in _roots:
		_roots[id] = roots.instantiate()
		add_child(_roots[id])
		Sounds.play(root_sound)
	_roots[id].global_position = character.global_position
	return true


func _free_roots(id: int) -> void:
	if id in _roots:
		_roots[id].queue_free()
		_roots.erase(id)


## Brings up its next carrot: evenly around its middle, or nearer to it where there is no open ground.
func _grow_carrot() -> void:
	var turn := TAU * _grown.size() / snapshot.count(CarrotPatch.CARROTS_GROWN, 1)
	var spot := global_position + Vector3.BACK.rotated(Vector3.UP, turn) * snapshot.number(CarrotPatch.PATCH_RADIUS) * CARROTS_OUT
	while spot != global_position and not LandingSpot.on_open_ground(get_world_3d(), spot):
		spot = spot.move_toward(global_position, LandingSpot.STEP)
	var grown: Node3D = carrot.instantiate()
	grown.position = spot
	add_sibling(grown)
	Sounds.play(grow_sound)
	_grown.append(grown)


func _let_go(id: int) -> void:
	_free_roots(id)
	var character := instance_from_id(id) as Character # null once it is freed
	if character:
		character.slow(self, 0.0)


func _let_go_of_all() -> void:
	for id in _on_it:
		_let_go(id)
	_on_it.clear()
