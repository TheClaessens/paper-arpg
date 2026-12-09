class_name CharacterLevel
extends Node
## The player's Character level (see GLOSSARY.md) and the Experience earned toward the next one.
## Each kill of the player's earns Experience (see earn_kill()); the Player turns each Character
## level gained into a point. The numbers are placeholders (.scratch/skill-earning/spec.md).

## The Character level or the Experience changed.
signal changed

## Placeholder: the Experience one kill earns.
@export_range(0, 1000, 1, "or_greater") var experience_per_kill := 1
## Placeholder: Character level n needs n times this much Experience to reach n + 1.
@export_range(1, 1000, 1, "or_greater") var experience_per_level := 5

## The Character level now, from 1 up, with no highest.
var current := 1
## The Experience earned toward the next Character level.
var experience := 0


## The Experience the Character level now needs to rise by one.
func needed() -> int:
	return current * experience_per_level


## Earns one kill's Experience (see earn()). How many Character levels it raised.
func earn_kill() -> int:
	return earn(experience_per_kill)


## Earns `amount` Experience, raising the Character level each time it reaches what the level
## needs; what is past it counts toward the next. How many Character levels it raised.
func earn(amount: int) -> int:
	experience += amount
	var raised := 0
	while experience >= needed():
		experience -= needed()
		current += 1
		raised += 1
	changed.emit()
	return raised
