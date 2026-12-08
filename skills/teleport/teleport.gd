@tool
class_name Teleport
extends Skill
## Teleport: puts its Character on the Landing spot (see LandingSpot) at the end of its line, its
## whole Range along where it is aimed, at once. Nothing else about the Character changes: its
## walking velocity carries through, and the camera, locked to it, snaps along. Then it plays its
## animation (see TeleportAnimation), cutting off the one before. Its departure Triggers fire where
## its Character stood, then its landing Triggers where it lands (see Trigger).

const AnimationScene := preload("res://skills/teleport/teleport_animation.tscn")

var _animation: TeleportAnimation # the last one played, until it frees itself


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	var from := character.global_position
	var to := from + aim.normalized() * snapshot.number(RANGE)
	character.global_position = LandingSpot.find(from, to, get_world_3d())
	var hit := _hit(snapshot) # one activation, one Hit, landed by each of its Bursts
	Trigger.fire(Trigger.When.DEPARTURE, hit, character, from, aim.normalized())
	Trigger.fire(Trigger.When.LANDING, hit, character, character.global_position, aim.normalized())
	if is_instance_valid(_animation):
		_animation.free()
	_animation = AnimationScene.instantiate()
	_add_to_world(_animation)
	_animation.play(from, character.global_position, character.standee)
