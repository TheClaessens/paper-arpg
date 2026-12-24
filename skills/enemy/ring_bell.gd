@tool
class_name RingBell
extends Skill
## The bell hare's bell: every other Enemy within its Range walks faster for a while.

## The share of their speed it adds, and for how long, in seconds.
@export var haste := 0.6
@export var lasts := 5.0


func _activate(made: Snapshot, _aim: Vector3) -> void:
	var reach := made.number(RANGE)
	Burst.show_ring(character, character.global_position, reach)
	for node in get_tree().get_nodes_in_group(Faction.group(character.faction)):
		var other := node as Character
		if other != character and other.global_position.distance_to(character.global_position) <= reach:
			other.hasten(haste, lasts)
