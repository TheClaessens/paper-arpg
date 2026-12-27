class_name WallPieces
extends Node3D
## The two sizes of folded card on the Garden walls. Each size draws in one batch.

## Leave a window between neighbouring towers. A sorting room has only cabinets.
@export var alternate_windows := false

@onready var _tall := ($Tall as MultiMeshInstance3D).multimesh
@onready var _low := ($Low as MultiMeshInstance3D).multimesh


func reserve(count: int) -> void:
	for batch: MultiMesh in [_tall, _low]:
		batch.instance_count = count
		batch.visible_instance_count = 0


## Tall pieces face the path on a straight back wall. Short ones sit on the cap.
## Return false to keep the usual window or plants.
func place(cell: Vector3i, centre: Vector3, front: Vector3, full: bool) -> bool:
	var tall := front != Vector3.ZERO
	var batch := _tall if tall else _low
	var toward := front if tall else SceneryPrints.VIEW
	var foot := centre + Vector3.UP * (0.66 if full else 0.33)
	var axes := Basis.looking_at(-toward)
	if tall:
		var along := cell.x if front == Vector3.BACK else cell.z
		if alternate_windows and posmod(along, 10) == 7:
			return false
		foot += toward * 0.39
	else:
		if posmod(cell.x + cell.z, 6) != 0:
			return false
		if not full:
			axes = axes.scaled(Vector3(0.74, 0.64, 0.74))
		foot += toward * (0.17 if full else -0.07)
	var index := batch.visible_instance_count
	batch.set_instance_transform(index, Transform3D(axes, foot))
	batch.visible_instance_count = index + 1
	return true
