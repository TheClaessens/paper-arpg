extends Button
## The round target in Skills. Combat owns the matching picture, this Button
## owns menu focus and the press. No activation or aim can start here.


func _ready() -> void:
	var face := $Slot as SkillSlotButton
	face.assignment = true
	face.set_process_input(false)
	button_down.connect(face.show_held)


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= size.x * 0.5
