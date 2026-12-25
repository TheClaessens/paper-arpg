@tool
class_name Roll
extends Skill
## The Roll of a roller, the Hedge Warden and the Undelivered, folded or crumpled: its Enemy goes straight
## along the Aim until a wall or a prop stops it, or its Range is up. Whoever is within its width is hit once.
## Other Enemies in the way are hit too (see Crossfire). It can bounce off walls first.

## What an Enemy it shakes loose leaves.
const NO_DROPS := preload("res://loot/tables/none.tres")

## How fast it goes, in world units per second.
@export var speed := 7.0
## How far to each side of its middle it hits.
@export var half_width := 0.5
## How many walls it bounces off before one stops it. Whoever it hit it can hit again after a bounce.
@export var bounces := 0
## How much more Damage it does to other Enemies; 0 leaves them alone.
@export var damage_to_others := 3.0
## Whether the print turns over and over as it goes, and how far below its drawn place its middle then is.
@export var spins := true
@export var drop := 0.0
## An Enemy it shakes loose at every wall, or null.
@export var shakes_loose: PackedScene
## The Sound of it meeting a wall, or null for none.
@export var bump_sound: AudioStream

var _way: Vector3
var _left := 0.0
var _bounces_left := 0
var _turned := 0.0
var _on_hostile: Hit
var _on_others: Hit
var _passed: Array[Hurtbox] = []
var _layer := 0 # its body's layer and mask before
var _mask := 0


func _activate(made: Snapshot, aim: Vector3) -> void:
	_way = Vector3(aim.x, 0.0, aim.z).normalized()
	_left = made.number(RANGE)
	_bounces_left = bounces
	_turned = 0.0
	_on_hostile = _hit(made, false)
	_on_others = Crossfire.hit(character, made, damage_to_others)
	_passed = [character.hurtbox]
	_layer = character.collision_layer
	_mask = character.collision_mask
	character.collision_layer = 0 # bodies don't stop it, it goes over them
	character.collision_mask = Hurtbox.WORLD


func go_on(delta: float) -> bool:
	var from := character.global_position
	var step := minf(speed * delta, _left)
	var met := character.move_and_collide(_way * step)
	character.global_position.y = from.y
	_left -= step
	_hit_past(from)
	character.standee.face(_way)
	if spins:
		_turned += step / maxf(half_width, 0.1)
	character.standee.pose(-drop, _turned, true)
	if met:
		var wall := Vector3(met.get_normal().x, 0.0, met.get_normal().z).normalized()
		if wall.dot(_way) >= -0.2: # it only brushes along it, and goes on along it
			_way = _way.slide(wall).normalized()
		else:
			Sounds.play(bump_sound)
			_shake_loose(wall)
			if _bounces_left == 0:
				_left = 0.0
			else:
				_bounces_left -= 1
				_way = _way.bounce(wall)
				_passed = [character.hurtbox]
	if _left > 0.0:
		return true
	cut_short()
	return false


func cut_short() -> void:
	if _on_hostile == null:
		return
	_on_hostile = null
	if not character.health.is_dead():
		character.collision_layer = _layer
	character.collision_mask = _mask
	character.standee.end_pose()


func _hit_past(from: Vector3) -> void:
	for hit: Hit in [_on_hostile, _on_others] if damage_to_others > 0.0 else [_on_hostile]:
		var pushes: Dictionary[Hurtbox, Vector3] = {}
		for hurtbox in Hurtbox.along(get_world_3d(), from, character.global_position, half_width, hit.mask):
			if hurtbox not in _passed:
				_passed.append(hurtbox)
				pushes[hurtbox] = _way
		hit.land(pushes)


func _shake_loose(wall: Vector3) -> void:
	if shakes_loose == null:
		return
	var loose := shakes_loose.instantiate() as Enemy
	loose.position = character.position + wall * 0.8
	loose.drops = NO_DROPS # else keeping the roller alive would be the way to get rich
	var tougher := (character as Enemy).brings_tougher if character is Enemy else Vector3.ONE
	loose.make_tougher(tougher.x, tougher.y, tougher.z)
	_add_to_world(loose)
