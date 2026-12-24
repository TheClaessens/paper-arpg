@tool
class_name Headbutt
extends Skill
## The small Sprout's attack: its Hit lands on the one hostile Hurtbox it is aimed at, and no other.

## How far from where it is aimed a Hurtbox may be, in world units.
const MISS := 0.5

## How its Hit shows.
@export var feedback: HitFeedback


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	var at := character.global_position + Vector3(aim.x, 0.0, aim.z)
	var hurtbox := Hurtbox.nearest(character.get_world_3d(), at, MISS, hostile_mask())
	if hurtbox:
		var pushes: Dictionary[Hurtbox, Vector3] = {hurtbox: aim.normalized()}
		_hit(snapshot, false, feedback).land(pushes)
