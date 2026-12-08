@tool
class_name Teleport
extends Skill
## Teleport: puts its Character on the Landing spot (see LandingSpot) at the end of its line, its
## whole Range along where it is aimed, at once. Nothing else about the Character changes: its
## walking velocity carries through, and the camera, locked to it, snaps along. Then it plays its
## animation (see TeleportAnimation), cutting off the one before. With Burst on departure or Burst
## on landing among its tags, it bursts (see Burst) where its Character stood, or where it lands.

const AnimationScene := preload("res://skills/teleport/teleport_animation.tscn")

var _animation: TeleportAnimation # the last one played, until it frees itself


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	var from := character.global_position
	var to := from + aim.normalized() * snapshot.number(RANGE)
	character.global_position = LandingSpot.find(from, to, get_world_3d())
	var hit := _hit(snapshot) # one activation, one Hit, landed by each of its Bursts
	if SkillTag.BURST_ON_DEPARTURE in snapshot.tags:
		Burst.land(hit, character, from, aim.normalized())
	if SkillTag.BURST_ON_LANDING in snapshot.tags:
		Burst.land(hit, character, character.global_position, aim.normalized())
	if is_instance_valid(_animation):
		_animation.free()
	_animation = AnimationScene.instantiate()
	_add_to_world(_animation)
	_animation.play(from, character.global_position, character.standee)
