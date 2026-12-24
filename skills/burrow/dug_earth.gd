class_name DugEarth
extends Node3D
## Earth Burrow dug up, a hole or a mound of its ridge: it rises, lies a while, sinks back and is gone.
## Only a look, unless a script that extends it adds to that (see Trapdoor). It turns to the camera as a
## Standee does, and throws up its Dirt, if it has any, as it appears.

## How long it takes to rise, how long it lies there and how long it takes to sink back, in seconds. Below 0
## it lies there until sink().
@export var rises := 0.06
@export var lasts := 0.8
@export var sinks := 0.4

@onready var _look: Node3D = $Look


func _ready() -> void:
	face_camera(self)
	var full := _look.scale
	_look.scale = full * 0.2
	var life := create_tween() # stops with the game, as the node does
	life.tween_property(_look, ^"scale", full, rises)
	if lasts >= 0.0:
		life.tween_interval(lasts)
		life.tween_callback(sink)
	var dirt := get_node_or_null(^"Dirt") as CPUParticles3D
	if dirt:
		dirt.restart.call_deferred() # it throws from where it is at once: Burrow puts it in place first


## Sinks back, and is then gone.
func sink() -> void:
	var end := create_tween()
	end.tween_property(_look, ^"scale", _look.scale * 0.01, sinks)
	end.tween_callback(queue_free)


## Turns `standing`, which stands on the ground, to the camera, if there is one.
static func face_camera(standing: Node3D) -> void:
	var camera := standing.get_viewport().get_camera_3d()
	if camera:
		standing.global_rotation.y = camera.global_rotation.y
