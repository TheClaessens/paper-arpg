@tool
class_name Smash
extends Skill
## The big hare's blow: a Burst at the spot aimed at, no farther than its Range.


func _activate(made: Snapshot, aim: Vector3) -> void:
	var spot := character.global_position + spot_for(aim, made.number(RANGE))
	Burst.land(_hit(made, false), character, spot, aim.normalized())
