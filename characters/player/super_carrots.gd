class_name SuperCarrots
extends Node
## The Super carrots the player's Character holds (see GLOSSARY.md): how many, and nothing about what
## they do. A Node's Trigger gains them when a carrot is picked up (see Player.pick_up_carrot()), and
## a Skill that uses them spends one as it activates (see Skill.super_carrot). They stay through a
## Level change and are lost at death.

## How many it holds changed.
signal changed

## Placeholder: the most it can hold.
@export var most := 3
## The Sound of holding more than before.
@export var gain_sound: AudioStream

## How many it holds. Changed only through gain(), spend() and lose_all().
var held := 0


## Gains `count`, up to the most it can hold: any above it are lost.
func gain(count: int) -> void:
	_hold(mini(held + count, most))


## Spends one. Only while it holds one.
func spend() -> void:
	assert(held > 0, "There is no Super carrot to spend.")
	_hold(held - 1)


func lose_all() -> void:
	_hold(0)


func _hold(count: int) -> void:
	if count == held:
		return
	if count > held:
		Sounds.play(gain_sound)
	held = count
	changed.emit()
