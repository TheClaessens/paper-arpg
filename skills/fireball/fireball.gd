@tool
class_name Fireball
extends Skill
## Fireball: throws a ball of fire (see Projectile) straight where it is aimed, carrying the
## activation's Hit; with a Projectile count above 1, several, fanned around the Aim, all carrying
## that one Hit. A ball lands the Hit itself on each hostile Hurtbox it touches, with the same Hit
## feedback as any other Skill except the hitstop: a projectile's Hit doesn't freeze the world. It
## lives in the world beside the Character, so it flies on after the Skill and the Character are
## gone.

const ProjectileScene := preload("res://skills/fireball/projectile.tscn")
## Whether the throw's Hit freezes the world: a projectile's doesn't.
const FREEZES := false

## The name of how fast the ball flies among the Skill's numbers (see GLOSSARY.md, Projectile speed).
const PROJECTILE_SPEED := &"Projectile speed"
## The name of how many balls one activation throws (see GLOSSARY.md, Projectile count).
const PROJECTILE_COUNT := &"Projectile count"
## The name of how many times a ball flies on to another Enemy after its Hit lands (see
## GLOSSARY.md, Chain).
const CHAIN := &"Chain"
## The angle between neighbouring balls of one activation, in degrees, unless that many would pass a
## full circle (see GLOSSARY.md, Projectile count). A placeholder; not a number Modifiers change.
const FAN_ANGLE := 15.0

## How fast the ball flies, in world units per second.
@export var projectile_speed := 12.0
## How many balls one activation throws, read as a count (see Snapshot.count()).
@export var projectile_count := 1.0
## How many times a ball flies on to another Enemy, read as a count (see Snapshot.count()).
@export var chain := 0.0


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all[PROJECTILE_SPEED] = projectile_speed
	all[PROJECTILE_COUNT] = projectile_count
	all[CHAIN] = chain
	return all


## Throws Projectile count balls, every one carrying the activation's one Hit, fanned around `aim`:
## FAN_ANGLE apart, or evenly all round once that many would pass a full circle. With an odd count
## one flies along `aim`; with an even count `aim` lies between the middle two.
func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	var hit := _hit(snapshot, FREEZES)
	var count := snapshot.count(PROJECTILE_COUNT, 1)
	var apart := deg_to_rad(minf(FAN_ANGLE, 360.0 / count))
	for i in count:
		var ball: Projectile = ProjectileScene.instantiate()
		_add_to_world(ball)
		var turn := (i - (count - 1) / 2.0) * apart # from the Aim: the middle ball's is 0
		ball.launch(hit, global_position, aim.normalized().rotated(Vector3.UP, turn), hostile_mask())
