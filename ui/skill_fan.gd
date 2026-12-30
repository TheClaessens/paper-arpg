class_name SkillFan
extends RefCounted
## The shared hand positions in Combat and Skills. Offsets are measured from the bottom
## right of the safe rectangle and leave a permanent row under the fan for Undo.

const PICK_UP_DIAMETER := 72.0
const UNDO_SIZE := Vector2(178.0, 72.0)
const _OFFSETS: Array[Vector2] = [
	Vector2(-139.0, -140.0),
	Vector2(-301.0, -122.0),
	Vector2(-276.0, -226.0),
	Vector2(-194.0, -291.0),
	Vector2(-92.0, -293.0),
]


static func centers(inside: Rect2) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for offset in _OFFSETS:
		result.append(inside.end + offset)
	return result


static func diameter(slot: int) -> float:
	return 120.0 if slot == 0 else 92.0


static func pick_up_center(inside: Rect2) -> Vector2:
	return inside.end + Vector2(-52.0, -207.0)


static func undo_center(inside: Rect2) -> Vector2:
	return inside.end + Vector2(-167.0, -UNDO_SIZE.y / 2.0)
