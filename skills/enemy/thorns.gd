@tool
class_name Thorns
extends Skill
## The Hedge Warden's thorns: a ring of balls with gaps between them, several times, each ring turned into
## the gaps of the one before. As each ring flies, thorns erupt where its target stood at the warning.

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
var _spot := Vector3.INF # no circle pending

@onready var _marks: VolleyMarks = $VolleyMarks
@onready var _circle: GroundMark = $Circle


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all[Projectile.PROJECTILE_SPEED] = projectile_speed
	all[Projectile.PROJECTILE_SIZE] = 1.0
	all[Projectile.PIERCE] = 0.0
	all[Projectile.CHAIN] = 0.0
	return all


func show_wind_up(aim: Vector3, seconds: float, modifiers: Array[Modifier]) -> void:
	_warn(aim, 0, snapshot(modifiers), seconds)


func hide_wind_up() -> void:
	_marks.hide()
	_circle.hide()
	_spot = Vector3.INF


func cut_short() -> void:
	_done = rings
	hide_wind_up()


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
	if _spot != Vector3.INF:
		_erupt()
	for direction in _directions(_toward, _done):
		var thorn: Projectile = ball.instantiate()
		_add_to_world(thorn)
		thorn.launch(_shot, character.global_position, direction)
	_done += 1
	_wait = between
	if _done < rings:
		_warn(_toward, _done, _shot.snapshot, between)
	else:
		_marks.hide()


func _warn(aim: Vector3, ring: int, made: Snapshot, seconds: float) -> void:
	var reach := made.number(RANGE)
	_marks.warn(_directions(aim, ring), reach, seconds)
	var target := (character as Enemy).quarry()
	if not target or target.health.is_dead() or target.is_underground:
		return
	var spot := target.global_position
	if global_position.distance_to(spot) > reach or not Hurtbox.sees(get_world_3d(), global_position, spot):
		return
	_spot = spot
	_circle.show_circle(spot - global_position, made.number(BURST_RADIUS), seconds)


func _erupt() -> void:
	_circle.hide()
	var radius := _shot.snapshot.number(BURST_RADIUS)
	Burst.show_ring(character, _spot, radius)
	var pushes: Dictionary[Hurtbox, Vector3] = {}
	for hurtbox in Hurtbox.in_sight(get_world_3d(), _spot, radius, _shot.mask):
		var offset := hurtbox.global_position - _spot
		if Vector2(offset.x, offset.z).length() <= radius:
			pushes[hurtbox] = Vector3.ZERO # from below, with no sideways push
	_shot.land(pushes)
	_spot = Vector3.INF


func _directions(aim: Vector3, ring: int) -> Array[Vector3]:
	var way := Vector3(aim.x, 0.0, aim.z).normalized()
	var directions: Array[Vector3] = []
	for i in in_ring:
		directions.append(way.rotated(Vector3.UP, (i + ring * 0.5) * TAU / in_ring))
	return directions
