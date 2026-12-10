@tool
class_name Nova
extends Skill
## Nova: bursts around its Character (see Burst), pushing every hostile Hurtbox within its Burst
## radius and in sight away and staggering it, in its Skill colour. It lands its Hit only through
## that Burst, so nothing it kills bursts.


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	Burst.land(_hit(snapshot), character, character.global_position, aim.normalized(), [], colour())
