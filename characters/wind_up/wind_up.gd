class_name WindUp
extends Node
## An Enemy's Wind-up (see GLOSSARY.md): the time between starting its Skill and activating it,
## with the Aim fixed at the start. It only counts down: the Enemy starts it, runs it on each
## physics frame and activates the Skill when it runs out, as it asks Stagger whether it is
## staggered. It has no process of its own, so it stops when its Enemy stops. An Enemy without one
## activates its Skill at once.

## How long this Enemy's Wind-up lasts, in seconds.
@export var seconds := 0.5

## The Aim, fixed when the Wind-up starts.
var aim: Vector3

var _left := 0.0 # seconds still to go


## Starts a Wind-up `seconds` long along `aim`.
func start(new_aim: Vector3) -> void:
	aim = new_aim
	_left = seconds


## Ends it with nothing activated: advance() won't answer true for it.
func cancel() -> void:
	_left = 0.0


## Whether it is winding up now.
func is_active() -> bool:
	return _left > 0.0


## Runs it on by `delta` seconds. True exactly once: on the call it runs out. A frame the world is
## frozen in (delta 0) changes nothing.
func advance(delta: float) -> bool:
	if delta == 0.0 or not is_active():
		return false
	_left -= delta
	return not is_active()
