@tool
class_name Thorns
extends Skill
## The Hedge Warden's thorns: a ring of balls with gaps between them, several times, each ring turned into
## the gaps of the one before.

## The ball it shoots: a scene whose root is a Projectile.
@export var ball: PackedScene
## How many there are in one ring, how many rings, and how long between two, in seconds.
@export var in_ring := 10
@export var rings := 3
@export var between := 0.6
## How fast a ball flies, in world units per second.
@export var projectile_speed := 4.0

var _shot: Hit
var _toward: Vector3
var _done := 0
var _wait := 0.0

@onready var _marks: VolleyMarks = $VolleyMarks


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all[Projectile.PROJECTILE_SPEED] = projectile_speed
	all[Projectile.PROJECTILE_SIZE] = 1.0
	all[Projectile.PIERCE] = 0.0
	all[Projectile.CHAIN] = 0.0
	return all


func show_wind_up(aim: Vector3, seconds: float, modifiers: Array[Modifier]) -> void:
	_marks.warn(_directions(aim, 0), snapshot(modifiers).number(RANGE), seconds)


func hide_wind_up() -> void:
	_marks.hide()


func cut_short() -> void:
	_marks.hide()


func _activate(made: Snapshot, aim: Vector3) -> void:
	_shot = _hit(made, false)
	_toward = Vector3(aim.x, 0.0, aim.z).normalized()
	_done = 0
	_shoot()


func go_on(delta: float) -> bool:
	_wait -= delta
	if (_wait <= 0.0 or is_zero_approx(_wait)) and _done < rings:
		_shoot()
	return _done < rings


func _shoot() -> void:
	if _done > 0: # the first ring has the activation's
		Sounds.play(sound)
	for direction in _directions(_toward, _done):
		var thorn: Projectile = ball.instantiate()
		_add_to_world(thorn)
		thorn.launch(_shot, character.global_position, direction)
	_done += 1
	_wait = between
	if _done < rings:
		_marks.warn(_directions(_toward, _done), _shot.snapshot.number(RANGE), between)
	else:
		_marks.hide()


func _directions(aim: Vector3, ring: int) -> Array[Vector3]:
	var way := Vector3(aim.x, 0.0, aim.z).normalized()
	var directions: Array[Vector3] = []
	for i in in_ring:
		directions.append(way.rotated(Vector3.UP, (i + ring * 0.5) * TAU / in_ring))
	return directions
