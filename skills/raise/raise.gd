@tool
class_name Raise
extends Skill
## Raise: puts an Ally (see GLOSSARY.md) on the Landing spot (see LandingSpot) of the spot it is
## aimed at, no farther than its Range. The Ally lands the activation's Hit, dealt by this Skill's
## Character, once every Ally cooldown, so the Supports and Branches of that activation are the
## Ally's for as long as it stands. One Ally at a time: the one before sinks. Its landing
## Triggers fire where the Ally rises (see Trigger).

const AllyScene := preload("res://characters/ally/ally.tscn")
## Whether the Ally's Hit freezes the world: it doesn't, as a projectile's doesn't.
const FREEZES := false

## The name of the seconds between two of its Ally's strikes (see GLOSSARY.md, Ally cooldown).
const ALLY_COOLDOWN := &"Ally cooldown"

## Seconds between two of its Ally's strikes.
@export var ally_cooldown := 1.0

var _ally: Ally # the one it put down last, or null once that one is gone


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all[ALLY_COOLDOWN] = ally_cooldown
	return all


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	var from := character.global_position
	var flat := Vector3(aim.x, 0.0, aim.z).limit_length(snapshot.number(RANGE)) # a mouse aims past it
	var spot := LandingSpot.find(from, from + flat, get_world_3d())
	if is_instance_valid(_ally):
		_ally.sink()
	var hit := _hit(snapshot, FREEZES)
	_ally = AllyScene.instantiate()
	_ally.hit = hit
	_ally.cooldown = snapshot.number(ALLY_COOLDOWN)
	_ally.ring_colour = ThemeDB.get_project_theme().get_color(&"raise", &"SkillColour")
	_add_to_world(_ally)
	_ally.global_position = spot
	Trigger.fire(Trigger.When.LANDING, hit, character, spot, flat.normalized())
