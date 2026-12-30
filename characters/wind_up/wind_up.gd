class_name WindUp
extends Node
## A Wind-up (see GLOSSARY.md), an Enemy's or an Ally's: the time between starting its Skill and
## activating it, with the Aim fixed at the start. It only counts down: the Character starts it, runs it
## on each physics frame and activates the Skill when it runs out, as an Enemy asks Stagger whether it is
## staggered. It has no process of its own, so it stops when its Character stops. A Character without one
## activates its Skill at once.

## How long this Character's Wind-up lasts, in seconds.
@export var seconds := 0.5
## Its Sound, which an Enemy plays as it starts, or null. A SkillUse with one of its own has that instead.
@export var sound: AudioStream

## The Aim, fixed when the Wind-up starts.
var aim: Vector3

var _left := 0.0 # seconds still to go
var _length := 0.0 # the whole of the one running


## Starts a Wind-up along `new_aim`: `lasts` seconds long, or `seconds` for less than 0.
func start(new_aim: Vector3, lasts := -1.0) -> void:
	aim = new_aim
	_length = lasts if lasts >= 0.0 else seconds
	_left = _length


## Ends it with nothing activated: advance() won't answer true for it.
func cancel() -> void:
	_left = 0.0


## Whether it is winding up now.
func is_active() -> bool:
	return _left > 0.0


## How far through it is: 0 just started, 1 run out.
func progress() -> float:
	return 1.0 - maxf(0.0, _left) / _length if _length > 0.0 else 1.0


## Runs it on by `delta` seconds. True exactly once: on the call it runs out. A frame the world is
## frozen in (delta 0) changes nothing.
func advance(delta: float) -> bool:
	if delta == 0.0 or not is_active():
		return false
	_left -= delta
	if is_zero_approx(_left): # e.g. 48 physics steps of a 0.8 s Wind-up
		_left = 0.0
	return not is_active()
