class_name Health
extends Node
## A Character's Health (see GLOSSARY.md): how much more Damage it can take before it dies.
## It lies between 0 and its maximum. Damage or healing of 0 or less changes nothing, so only
## Damage brings it to 0: a Skill's Health cost, taken through damage(), never does (see
## Skill.try_activate()). At 0 the Character is dead, and Health ignores Damage and
## healing until it is restored, so it dies once. Restoring is the only way back from 0.

## Health went up or down: it is now `current` of `max_health`.
signal changed(current: float, max_health: float)
## Healing gave back `amount`, what it really gained. Restoring doesn't emit it.
signal healed(amount: float)
## Health reached 0. Emitted once.
signal died
## Restored from 0: the Character is no longer dead. Restoring a living Health doesn't emit it.
signal restored

## The most Health the Character can have. It starts with this much.
@export var max_health := 100.0

## How much Health the Character has now. Read only: damage(), heal() and restore() change it.
@onready var current := max_health
## While true, Damage stops at 1, so the Character never dies. The `immortal` console command.
var immortal := false

var _owed := 0.0 # what a lower maximum would have taken below 1: a higher one gives that much less


## Whether Health has reached 0.
func is_dead() -> bool:
	return current <= 0.0


## Takes `amount` of Damage, or a Health cost, no lower than 0 (1 while immortal), and dies on
## reaching 0. An amount of 0 or less does nothing: Damage never raises Health.
func damage(amount: float) -> void:
	if amount <= 0.0 or is_dead():
		return
	var lowest := minf(current, 1.0) if immortal else 0.0 # a Health already under 1 isn't raised
	_set_current(maxf(current - amount, lowest))
	if is_dead():
		died.emit()


## Heals `amount`, no higher than the maximum. An amount of 0 or less does nothing: healing
## never lowers Health, so only Damage brings it to 0.
func heal(amount: float) -> void:
	if amount <= 0.0 or is_dead():
		return
	var before := current
	_set_current(current + amount)
	if current > before:
		healed.emit(current - before)


## Makes `most` the maximum. What a higher one adds, the Character has at once, and what a lower one takes
## goes from what it has, down to 1, so going down and up again heals nothing. A dead one stays dead.
func set_most(most: float) -> void:
	if most == max_health:
		return
	var added := most - max_health
	max_health = most
	if not is_dead():
		var wanted := current + added - _owed
		current = clampf(wanted, minf(current, 1.0), max_health)
		_owed = maxf(0.0, current - wanted)
	changed.emit(current, max_health)


## Brings Health back to full, even from 0, which ends death.
func restore() -> void:
	var was_dead := is_dead()
	_owed = 0.0
	_set_current(max_health)
	if was_dead:
		restored.emit()


## Moves Health to `value` within 0 and the maximum, unless nothing would change. Its callers
## turn a dead Health away first, but restore().
func _set_current(value: float) -> void:
	value = clampf(value, 0.0, max_health)
	if value == current:
		return
	current = value
	changed.emit(current, max_health)
