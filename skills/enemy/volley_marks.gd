class_name VolleyMarks
extends Node3D
## Thin guides for the next volley. Reuse one mark per ball between the Warden's rings.

const WIDTH := 0.18

var _rays: Array[GroundMark] = []


func warn(directions: Array[Vector3], reach: float, seconds: float) -> void:
	while _rays.size() < directions.size():
		var ray := GroundMark.new()
		add_child(ray)
		_rays.append(ray)
	for i in _rays.size():
		if i >= directions.size():
			_rays[i].hide()
			continue
		var length := GroundMark.free_length(get_world_3d(), global_position, directions[i], reach)
		_rays[i].show_lane(directions[i], length, WIDTH, seconds)
	show()
