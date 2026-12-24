class_name CarrotSmash
extends Node3D
## A carrot breaking: the Super carrot's where it hits (super_hit.tscn), and a left-behind one's that
## Burrow sets off (carrot_burst.tscn). It plays as it enters the world and frees itself. The Print child
## shows its frames one after the other, a Ground child, if it has one, spreads out over the ground and
## fades, and the Bits fly off. The frames and the Ground run through the hitstop, so the biggest frame is
## up while the world stands still. The Bits wait for it.

## How long each frame of the Print shows, in seconds.
@export var frame_times: PackedFloat32Array = [0.035, 0.11, 0.07, 0.08]
## Whether the Print, drawn going right, is turned to go this node's way, -Z, on the screen.
@export var turns := false

## How far each frame grows while it shows, from and to, so it moves between frames too.
const GROWS := Vector2(0.96, 1.04)
## How long the Ground takes to spread, stays, and takes to fade, in seconds.
const GROUND_SPREAD := 0.05
const GROUND_STAY := 0.15
const GROUND_FADE := 0.25

@onready var _print: Sprite3D = $Print
@onready var _bits: CPUParticles3D = $Bits


func _ready() -> void:
	_bits.emitting = true
	_face_camera()
	var stands := _print.basis
	var frames := create_tween().set_ignore_time_scale() # through the hitstop
	for frame in frame_times.size():
		frames.tween_callback(_print.set_frame.bind(frame))
		frames.tween_method(func(grown: float) -> void: _print.basis = stands.scaled_local(Vector3.ONE * grown), \
				GROWS.x, GROWS.y, frame_times[frame])
	frames.tween_callback(_print.hide)
	_bits.finished.connect(queue_free) # they outlast the rest
	var ground: Sprite3D = get_node_or_null(^"Ground")
	if ground:
		var spread := create_tween().set_ignore_time_scale()
		spread.tween_property(ground, ^"scale", Vector3.ONE, GROUND_SPREAD).from(Vector3.ONE * 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		spread.tween_interval(GROUND_STAY)
		spread.tween_property(ground, ^"modulate:a", 0.0, GROUND_FADE)


## Stands the Print flat to the camera, which never turns, and turned on the screen if it `turns`. One
## going left is mirrored too, so it is never upside down.
func _face_camera() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var flat := camera.global_basis
	if turns:
		var way := flat.inverse() * -global_basis.z
		var angle := atan2(way.y, way.x)
		_print.flip_v = absf(angle) > PI / 2.0
		flat *= Basis(Vector3.BACK, angle)
	_print.global_basis = flat.scaled_local(global_basis.get_scale())
