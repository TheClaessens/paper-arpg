@tool
class_name Throw
extends Skill
## A Skill that throws balls (see Projectile), such as Fireball: each is a scene of this
## script with its own ball scene. It throws a ball straight where it is aimed, carrying the
## activation's Hit; with a Projectile count above 1, several, fanned around the Aim, all carrying
## that one Hit. A ball lands the Hit itself on each hostile Hurtbox it touches, with the same Hit
## feedback as any other Skill except the hitstop: a projectile's Hit doesn't freeze the world. It
## lives in the world beside the Character, so it flies on after the Skill and the Character are
## gone.

## Whether the throw's Hit freezes the world: a projectile's doesn't.
const FREEZES := false
## The angle between neighbouring balls of one activation, in degrees, unless that many would pass a
## full circle (see GLOSSARY.md, Projectile count). A placeholder; not a number Modifiers change.
const FAN_ANGLE := 15.0

## The ball it throws: a scene whose root is a Projectile.
@export var ball: PackedScene
## How fast the ball flies, in world units per second.
@export var projectile_speed := 12.0
## How many balls one activation throws, read as a count (see Snapshot.count()).
@export var projectile_count := 1.0
## How many times a ball flies on to another Enemy, read as a count (see Snapshot.count()).
@export var chain := 0.0


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all[Projectile.PROJECTILE_SPEED] = projectile_speed
	all[Projectile.PROJECTILE_COUNT] = projectile_count
	all[Projectile.CHAIN] = chain
	return all


## The player keeps the Snapshot until the hand opens. Activation Triggers still apply now.
func prepare_throw(aim: Vector3, modifiers: Array[Modifier]) -> Snapshot:
	var made := _begin_activation(aim, modifiers)
	if made != null:
		Trigger.give_all(made.triggers(Trigger.When.ACTIVATION), character)
	return made


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	throw_balls(snapshot, aim)


## Throws Projectile count balls, every one carrying the activation's one Hit, fanned around `aim`:
## FAN_ANGLE apart, or evenly all round once that many would pass a full circle. With an odd count
## one flies along `aim`; with an even count `aim` lies between the middle two.
func throw_balls(snapshot: Snapshot, aim: Vector3) -> void:
	var hit := _hit(snapshot, FREEZES)
	var count := snapshot.count(Projectile.PROJECTILE_COUNT, 1)
	var apart := deg_to_rad(minf(FAN_ANGLE, 360.0 / count))
	for i in count:
		var thrown: Projectile = ball.instantiate()
		_add_to_world(thrown)
		var turn := (i - (count - 1) / 2.0) * apart # from the Aim: the middle ball's is 0
		thrown.launch(hit, global_position, aim.normalized().rotated(Vector3.UP, turn))
