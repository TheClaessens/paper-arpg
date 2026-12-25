class_name Guard
extends Node
## A Character's Guard (see GLOSSARY.md): it stops Hits that come from where it is held. Its Hurtbox
## asks it about each Hit; the Character says where it is held and when it is up. It turns only so fast,
## so the player can get round it.

## It stopped a Hit.
signal blocked

## How wide it is, centred on where it is held. 360 guards all round.
@export_range(10.0, 360.0, 5.0, "suffix:°") var arc := 150.0
## How fast it turns, in degrees per second.
@export var turn_speed := 150.0
## Whether it is up only while a Skill of its Character goes on, as for a roll, and down otherwise.
@export var only_while_running := false
## The Sound of a Hit it stops, or null for none.
@export var sound: AudioStream

## Whether it is up now.
var is_up := false
## Where it is held: a unit vector on the ground.
var held := Vector3.BACK


## Turns it toward `direction` for `delta` seconds.
func turn(direction: Vector3, delta: float) -> void:
	var wanted := Vector3(direction.x, 0.0, direction.z).normalized()
	if wanted.is_zero_approx():
		return
	var angle := held.signed_angle_to(wanted, Vector3.UP)
	var most := deg_to_rad(turn_speed) * delta
	held = held.rotated(Vector3.UP, clampf(angle, -most, most)).normalized()


## Whether it stops a Hit pushing along `direction` (a unit vector on the ground). One that comes up out of
## the ground it never does.
func stops(direction: Vector3) -> bool:
	if Vector3(direction.x, 0.0, direction.z).is_zero_approx():
		return false
	return is_up and (arc >= 360.0 or rad_to_deg(held.angle_to(-direction)) <= arc / 2.0)


## It has stopped a Hit.
func block() -> void:
	Sounds.play(sound)
	blocked.emit()
