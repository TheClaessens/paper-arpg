@tool
class_name Teleport
extends Skill
## Teleport: puts its Character on the Landing spot (see LandingSpot) at the end of its line, its
## whole Range along where it is aimed, at once. Nothing else about the Character changes: its
## walking velocity carries through, and the camera, locked to it, snaps along.


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	var from := character.global_position
	var to := from + aim.normalized() * snapshot.number(RANGE)
	character.global_position = LandingSpot.find(from, to, get_world_3d())
