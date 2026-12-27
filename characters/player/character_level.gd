class_name CharacterLevel
extends Node
## The player's Character level (see GLOSSARY.md) and the Experience earned toward the next one.
## Each kill of the player's earns Experience (see earn_kill()). Each Character level gained gives the
## player one point (see `gained`, .scratch/shared-points/spec.md).
## The numbers are placeholders (.scratch/skill-earning/spec.md).

## The Character level or the Experience changed.
signal changed
## The Character level rose by one: sent once for each Character level gained, before `changed`.
signal gained

## Placeholder: the Experience one kill earns.
@export_range(0, 1000, 1, "or_greater") var experience_per_kill := 1
## Placeholder: Character level n needs n times this much Experience to reach n + 1.
@export_range(1, 1000, 1, "or_greater") var experience_per_level := 5
## The Sound of a Character level gained.
@export var gained_sound: AudioStream

## What a kill's Experience is multiplied by: the map's reward factor. The game scene sets it.
var kill_factor := 1

## The Character level now, from 1 up, with no highest.
var current := 1
## The Experience earned toward the next Character level.
var experience := 0


## The Experience the Character level now needs to rise by one.
func needed() -> int:
	return current * experience_per_level


## Earns one kill's Experience (see earn()).
func earn_kill() -> void:
	earn(experience_per_kill * kill_factor)


## Earns `amount` Experience, raising the Character level each time it reaches what the level
## needs; what is past it counts toward the next.
func earn(amount: int) -> void:
	experience += amount
	while experience >= needed():
		experience -= needed()
		current += 1
		gained.emit()
		Sounds.play(gained_sound)
	changed.emit()
