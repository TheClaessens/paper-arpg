class_name AimMarker
extends Node3D
## Shows on the ground where a Skill would go while it is aimed by hand: a ring at its Range,
## then a line for a Skill that goes a direction or a ring for one that lands on a spot, where
## it really acts (Skill.spot_for()), and a golden ring on whatever it would pick out, which turns
## the spot's ring golden too. Grey while the aim is about to be cancelled.

## How wide the Range ring's line is.
const RING_WIDTH := 0.07

var _shown: Callable # show_aim() with what it was last given

@onready var _material: ShaderMaterial = ($RangeRing as MeshInstance3D).material_override
@onready var _ring: TorusMesh = ($RangeRing as MeshInstance3D).mesh
@onready var _line: Node3D = $Line
@onready var _spot: Node3D = $Spot
@onready var _target: Node3D = $Target


func _ready() -> void:
	hide()


## Shows the same aim again, if it shows one: where the Skill really acts changes as the Character walks
## and Enemies move, even while the thumb that aims holds still.
func refresh() -> void:
	if visible:
		_shown.call()


## Shows `skill` aimed at `aim`, an offset on the ground from the Character, with its Range
## ring at `reach`: its Range as it stands now.
func show_aim(skill: Skill, aim: Vector3, reach: float, cancelling: bool) -> void:
	show()
	_shown = show_aim.bind(skill, aim, reach, cancelling)
	_material.set_shader_parameter("cancelling", cancelling)
	_ring.outer_radius = reach
	_ring.inner_radius = reach - RING_WIDTH
	var flat := Vector3(aim.x, 0.0, aim.z)
	var spot := skill.aim_mode.holds == AimMode.Holds.SPOT
	_spot.visible = spot
	_line.visible = not spot and flat.length() > 0.01
	if _spot.visible:
		_spot.position = skill.spot_for(flat, reach)
	elif _line.visible:
		# Stretched along its own length (scaled() would stretch along the world's axes).
		_line.basis = Basis.looking_at(flat.normalized()) * Basis.from_scale(Vector3(1.0, 1.0, flat.length()))
	var target := null if cancelling else skill.target_for(aim)
	_target.visible = target != null
	(_spot as MeshInstance3D).set_instance_shader_parameter(&"golden", target != null)
	if target:
		_target.global_position = target.global_position + Vector3.UP * position.y
