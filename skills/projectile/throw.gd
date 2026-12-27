@tool
class_name Throw
extends Skill
## A Skill that throws balls (see Projectile), such as Fireball: each is a scene of this
## script with its own ball scene. It throws a ball straight where it is aimed, carrying the
## activation's Hit; with a Projectile count above 1, several, fanned around the Aim, all carrying
## that one Hit. A ball lands the Hit itself on each hostile Hurtbox it touches, with the same Hit
## feedback as any other Skill except the hitstop: a projectile's Hit doesn't freeze the world, unless
## it spent a Super carrot (see Skill.super_feedback). It
## lives in the world beside the Character, so it flies on after the Skill and the Character are
## gone.

## Whether the throw's ordinary Hit freezes the world: a projectile's doesn't.
const FREEZES := false
## The angle between neighbouring balls of one activation, in degrees, unless that many would pass a
## full circle (see GLOSSARY.md, Projectile count). A placeholder; not a number Modifiers change.
const FAN_ANGLE := 15.0

## The ball it throws: a scene whose root is a Projectile.
@export var ball: PackedScene
## The ball it throws when the activation spends a Super carrot, or null for the same one.
@export var super_ball: PackedScene
## How fast the ball flies, in world units per second.
@export var projectile_speed := 12.0
## How big the ball is, 1 as its scene draws it (see GLOSSARY.md, Projectile size).
@export var projectile_size := 1.0
## How many balls one activation throws, read as a count (see Snapshot.count()).
@export var projectile_count := 1.0
## How many Enemies a ball passes through, read as a count (see Snapshot.count()).
@export var pierce := 0.0
## How many times a ball flies on to another Enemy, read as a count (see Snapshot.count()).
@export var chain := 0.0
## Whether the player's Standee shows its gathered pose while this is aimed (see Player.show_aim());
## it turns toward the Aim either way. That pose is printed with Fireball's letter in the paw, so only
## Fireball sets it.
@export var gathers := false
## How its Hit shows, or null for the shared set.
@export var feedback: HitFeedback

@onready var _marks := get_node_or_null(^"VolleyMarks") as VolleyMarks


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all[Projectile.PROJECTILE_SPEED] = projectile_speed
	all[Projectile.PROJECTILE_SIZE] = projectile_size
	all[Projectile.PROJECTILE_COUNT] = projectile_count
	all[Projectile.PIERCE] = pierce
	all[Projectile.CHAIN] = chain
	return all


## Throws Projectile count balls, every one carrying the activation's one Hit, fanned around `aim`:
## FAN_ANGLE apart, or evenly all round once that many would pass a full circle. With an odd count
## one flies along `aim`; with an even count `aim` lies between the middle two.
func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	hide_wind_up()
	_volley(snapshot, aim)
	if character is Player and (character as Player).satchel.echo_throw():
		_volley(snapshot, aim)


func _volley(snapshot: Snapshot, aim: Vector3) -> void:
	var hit := _hit(snapshot, FREEZES, feedback)
	var scene := super_ball if super_ball and super_carrot in snapshot.applied else ball
	for direction in _directions(snapshot, aim):
		var thrown: Projectile = scene.instantiate()
		_add_to_world(thrown)
		thrown.launch(hit, global_position, direction)


func _directions(made: Snapshot, aim: Vector3) -> Array[Vector3]:
	var count := made.count(Projectile.PROJECTILE_COUNT, 1)
	var apart := deg_to_rad(minf(FAN_ANGLE, 360.0 / count))
	var directions: Array[Vector3] = []
	for i in count:
		var turn := (i - (count - 1) / 2.0) * apart # from the Aim: the middle ball's is 0
		directions.append(aim.normalized().rotated(Vector3.UP, turn))
	return directions


func show_wind_up(aim: Vector3, seconds: float, modifiers: Array[Modifier]) -> void:
	if _marks:
		var made := snapshot(modifiers)
		_marks.warn(_directions(made, aim), made.number(RANGE), seconds)


func hide_wind_up() -> void:
	if _marks:
		_marks.hide()


## Throws one ball along `aim` with `modifiers`, outside any activation: no Cooldown, no cost, no Sound.
func throw_one(aim: Vector3, modifiers: Array[Modifier]) -> void:
	var direction := Vector3(aim.x, 0.0, aim.z).normalized()
	if direction.is_zero_approx():
		return
	var thrown: Projectile = ball.instantiate()
	_add_to_world(thrown)
	thrown.launch(_hit(snapshot(modifiers), FREEZES, feedback), global_position, direction)
