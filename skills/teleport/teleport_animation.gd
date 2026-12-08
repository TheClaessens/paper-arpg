class_name TeleportAnimation
extends Node3D
## Teleport's animation (.scratch/teleport/spec.md, "The animation"), decoration only: it starts once
## the player is already on the Landing spot, nothing waits for it, and it changes nothing about
## play. On the Landing spot the Standee pops up, a ring grows and fades and three scraps kick out;
## on the start spot an empty cut-out, a greyed copy of the player's, tips over flat. It frees
## itself when every part is done. Teleport frees the one before when it plays a new one.

## How long the Standee takes to flip up on the Landing spot, in seconds.
@export var pop_up_time := 0.12
## How long the ring grows and fades, in seconds.
@export var ring_time := 0.2
## How wide the ring is at the start and at the end, in world units.
@export var ring_start_size := 0.4
@export var ring_end_size := 1.4
## How long the scraps fly, in seconds.
@export var scraps_time := 0.2
## How far out from the feet the scraps land, and how high they kick, in world units.
@export var scraps_reach := 0.6
@export var scraps_height := 0.35
## How long the empty cut-out takes to tip over flat, in seconds; then it is gone.
@export var empty_cut_out_time := 0.3
## The empty cut-out's colour: greyed, quieter than the landing.
@export var empty_cut_out_colour := Color(0.8, 0.8, 0.82)

var _elapsed := 0.0
var _empty_cut_out: MeshInstance3D

@onready var _ring: MeshInstance3D = $Ring
@onready var _scraps: Array[Node] = $Scraps.get_children()


## Plays the animation for a teleport from `from` to `to`, the Landing spot, of the Character
## whose Standee is `standee`.
func play(from: Vector3, to: Vector3, standee: Standee) -> void:
	global_position = to
	standee.pop_up(pop_up_time)
	_empty_cut_out = standee.cut_out(empty_cut_out_colour)
	_empty_cut_out.top_level = true # it stays on the start spot
	add_child(_empty_cut_out)
	_empty_cut_out.global_position = from
	_show()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= maxf(maxf(ring_time, scraps_time), empty_cut_out_time):
		queue_free()
		return
	_show()


## Shows every part as it is `_elapsed` seconds in. Upright parts turn square to the screen, as a
## Standee does.
func _show() -> void:
	var camera := get_viewport().get_camera_3d()
	var yaw := camera.global_rotation.y if camera else 0.0
	var ring_progress := minf(_elapsed / ring_time, 1.0)
	_ring.visible = ring_progress < 1.0
	_ring.scale = Vector3.ONE * lerpf(ring_start_size, ring_end_size, ease(ring_progress, 0.5)) # fast, then slow
	_ring.set_instance_shader_parameter(&"opacity", 1.0 - ring_progress)
	var scraps_progress := minf(_elapsed / scraps_time, 1.0)
	for i in _scraps.size():
		var piece := _scraps[i] as Node3D
		var out := Vector3.RIGHT.rotated(Vector3.UP, yaw + PI / 6.0 + TAU * i / _scraps.size())
		piece.visible = scraps_progress < 1.0
		var kick := scraps_height * 4.0 * scraps_progress * (1.0 - scraps_progress) # up, then down
		piece.position = out * scraps_reach * scraps_progress + Vector3.UP * kick
		piece.global_rotation = Vector3(0.0, yaw, 0.0)
	if _empty_cut_out:
		var tip_progress := minf(_elapsed / empty_cut_out_time, 1.0)
		_empty_cut_out.visible = tip_progress < 1.0
		# Tips back away from the camera about its feet, falling faster as it goes.
		_empty_cut_out.global_rotation = Vector3(-PI / 2.0 * ease(tip_progress, 2.0), yaw, 0.0)
