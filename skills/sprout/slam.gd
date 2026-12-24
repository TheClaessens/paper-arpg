@tool
class_name Slam
extends Skill
## The big Sprout's attack: a Burst where it stands (see Burst).

## How its Hit shows.
@export var feedback: HitFeedback


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	Burst.land(_hit(snapshot, false, feedback), character, character.global_position, aim.normalized())
