class_name SuperImpact
extends Node3D
## What a Super carrot shows where it hits: a golden paper burst that springs out and shrinks away, and
## golden scraps flying off. It plays as it enters the world and frees itself. It runs on game time, so
## the hitstop holds the burst at full size, and the scraps fly once the world moves on.

## How long the burst takes to shrink away, in seconds.
const BURST_TIME := 0.2

@onready var _burst: Sprite3D = $Burst
@onready var _scraps: CPUParticles3D = $Scraps


func _ready() -> void:
	_scraps.emitting = true
	var tween := create_tween()
	tween.tween_property(_burst, ^"scale", Vector3.ZERO, BURST_TIME).from(Vector3.ONE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(_burst.hide)
	tween.tween_interval(maxf(_scraps.lifetime * 2.0 - BURST_TIME, 0.0)) # scraps start over one lifetime, and last one
	tween.tween_callback(queue_free)
