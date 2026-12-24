class_name Movement
extends Node
## Turns where a Character wants to go into how fast it moves (see GLOSSARY.md).
## The Character asks for its next velocity each physics frame and moves itself with it.
## The player feeds it input; an Enemy feeds it its Chase's direction.
## Whatever slows the Character takes a share of the speed away (see slow()).

## Top speed while nothing slows it, in world units per second.
@export var speed := 4.0
## How fast speed builds up, in units per second². 60 reaches 4.0 in about 0.07 s.
@export var acceleration := 60.0
## How fast speed drops when the Character stops, in units per second².
@export var deceleration := 80.0

# The share of the speed each source takes away, by the source's instance id.
var _slows: Dictionary[int, float] = {}


## Steps `velocity` toward `direction * top_speed()`. A zero direction brings the Character to rest.
## Takes the current velocity rather than remembering its own, so speed lost against
## a wall (after move_and_slide) stays lost.
func next_velocity(velocity: Vector3, direction: Vector3, delta: float) -> Vector3:
	var target := direction * top_speed()
	var rate := deceleration if target.is_zero_approx() else acceleration
	return velocity.move_toward(target, rate * delta)


## Takes `share` of the speed away, from 0 to 1, until `source` says another or lets go with 0. Of several
## sources only the largest share counts.
func slow(source: Object, share: float) -> void:
	if share > 0.0:
		_slows[source.get_instance_id()] = minf(share, 1.0)
	else:
		_slows.erase(source.get_instance_id())


## Its speed as it is slowed now: all of `speed` when nothing slows it.
func top_speed() -> float:
	var most := 0.0
	for source in _slows:
		most = maxf(most, _slows[source])
	return speed * (1.0 - most)
