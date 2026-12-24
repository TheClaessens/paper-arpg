class_name ControllerAim
extends Node
## Aiming a Skill by holding its button on a controller (.scratch/controller-aim/spec.md): which Skill
## slot's button is held to aim, for how long, and how the sticks were pushed meanwhile. Let go of within
## `hold_time`, it was a quick press; held longer, the aim shows. The Player starts it, says when the
## button is let go of and lets time pass; it knows nothing of Skills. A pause, the app losing focus, a
## controller that disconnects and the Player's death (which disables it) end an aim with nothing
## activated.

## The button of `slot` was let go of: its Skill is to be activated where `push` aims it, or as a quick
## press does with Vector2.ZERO (it was one, or the sticks rested).
signal let_go(slot: int, push: Vector2)
## The aim that showed is gone, let go of or cancelled. Comes before `let_go`.
signal hidden

## How far back a stick's push still counts as the aim when the button is let go of. A thumb that lets go
## of the stick with the button springs it back a moment earlier, through ever shorter pushes.
const SPRING_BACK := 0.1
## A push at least this much of the longest within SPRING_BACK isn't springing back.
const STEADY := 0.9

## How long a button is held before the aim shows. Let go of sooner, it is a quick press.
@export_range(0.05, 1.0, 0.05, "suffix:s") var hold_time := 0.2

## The slot whose button is held to aim, or SkillBar.NONE.
var slot := SkillBar.NONE
## Whether its aim shows: it has been held for `hold_time`.
var showing := false

var _held_for := 0.0
var _pushes: Array[Vector2] = [] # the sticks' pushes within SPRING_BACK, the newest last
var _pushed_at: Array[float] = [] # what _held_for was at each, matching _pushes


func _ready() -> void:
	# A controller that disconnects lets go of its buttons without an event.
	Input.joy_connection_changed.connect(func(_device: int, connected: bool) -> void:
		if not connected:
			cancel())


## The button of `new_slot` went down. One aim at a time: a button already held to aim is let go of.
func start(new_slot: int) -> void:
	lift(slot)
	slot = new_slot


## `time` passes while the button is held and the sticks are pushed as `push` (see Controls.aim_push()).
func advance(time: float, push: Vector2) -> void:
	if slot == SkillBar.NONE:
		return
	_held_for += time
	showing = _held_for >= hold_time
	_pushes.append(push)
	_pushed_at.append(_held_for)
	while _held_for - _pushed_at[0] > SPRING_BACK:
		_pushes.pop_front()
		_pushed_at.pop_front()


## The button of `lifted` was let go of. Nothing unless it is the one held to aim.
func lift(lifted: int) -> void:
	if slot == SkillBar.NONE or lifted != slot:
		return
	var push := _steady_push() if showing else Vector2.ZERO
	cancel()
	let_go.emit(lifted, push)


## Ends the aim with nothing activated: the button, still down, does nothing until pressed again.
func cancel() -> void:
	var was_showing := showing
	slot = SkillBar.NONE
	showing = false
	_held_for = 0.0
	_pushes.clear()
	_pushed_at.clear()
	if was_showing:
		hidden.emit()


## The last push, or the longest within SPRING_BACK if the stick is springing back from it.
func _steady_push() -> Vector2:
	var longest := Vector2.ZERO
	for push in _pushes:
		if push.length() > longest.length():
			longest = push
	return _pushes[-1] if _pushes[-1].length() >= STEADY * longest.length() else longest


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_DISABLED]:
		cancel()
