@tool
class_name Stab
extends Skill
## The Heron's stab: at once on everyone hostile in a lane along the Aim, as far as its Range or the first
## wall or prop.

## How wide the lane is.
@export var width := 0.8


func _activate(made: Snapshot, aim: Vector3) -> void:
	var way := Vector3(aim.x, 0.0, aim.z).normalized()
	var from := character.global_position
	var to := from + way * GroundMark.free_length(get_world_3d(), from, way, made.number(RANGE))
	var pushes: Dictionary[Hurtbox, Vector3] = {}
	for hurtbox in Hurtbox.along(get_world_3d(), from, to, width / 2.0, hostile_mask()):
		pushes[hurtbox] = way
	_hit(made, false).land(pushes)
