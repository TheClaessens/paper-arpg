class_name AimMarker
extends Node3D
## Shows on the ground where a Skill would go while it is aimed by hand: a ring at its Range, then a line
## for a Skill that goes a direction or a ring for one that lands on a spot, where it really acts
## (Skill.spot_for()), and a golden ring on whatever it would pick out, which turns the spot's ring golden
## too. That ring is as big as what a Skill does there (Skill.spot_radius()). A strip along the way there
## shows how far a Skill that hits what it passes reaches (Skill.path_width()). A crossed ring beside
## the fox means lifting would cancel, even when the drag has returned exactly to where it started.

## How wide the Range ring's line is.
const RING_WIDTH := 0.035
## How big the spot's ring is for a Skill that acts on the spot alone.
const SPOT_RADIUS := 0.42

var _shown: Callable # show_aim() with what it was last given

@onready var _material: ShaderMaterial = ($RangeRing as MeshInstance3D).material_override
@onready var _ring: TorusMesh = ($RangeRing as MeshInstance3D).mesh
@onready var _line: Node3D = $Line
@onready var _spot: MeshInstance3D = $Spot
@onready var _cancel: Node3D = $Cancel
@onready var _target: Node3D = $Target
@onready var _strip: MeshInstance3D = $Strip
@onready var _strip_material: ShaderMaterial = _strip.material_override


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
	_cancel.visible = cancelling
	_spot.visible = spot and not cancelling
	_line.visible = not spot and flat.length() > 0.01
	if spot:
		_spot.position = skill.spot_for(flat, reach)
		var radius := skill.spot_radius()
		# The paper is a unit circle. Point its notch where the Skill will land, even after snapping.
		var way := Vector3(_spot.position.x, 0.0, _spot.position.z)
		_spot.basis = Basis.looking_at(way) if not way.is_zero_approx() else Basis.IDENTITY
		_spot.scale = Vector3.ONE * (radius if radius > 0.0 else SPOT_RADIUS)
		_spot.set_instance_shader_parameter(&"notch", not way.is_zero_approx())
	elif _line.visible:
		# Stretched along its own length (scaled() would stretch along the world's axes).
		_line.basis = Basis.looking_at(flat.normalized()) * Basis.from_scale(Vector3(1.0, 1.0, flat.length()))
	_show_strip(_spot.position if spot else Vector3.ZERO, skill.path_width() if spot else 0.0, cancelling)
	var target := null if cancelling else skill.target_for(aim)
	_target.visible = target != null
	_spot.set_instance_shader_parameter(&"golden", target != null)
	if target:
		_target.global_position = target.global_position + Vector3.UP * position.y


## Lays the strip from the Character to `to`, `width` to each side of that line and around both its ends.
func _show_strip(to: Vector3, width: float, cancelling: bool) -> void:
	_strip.visible = width > 0.0
	if not _strip.visible:
		return
	var way := Vector3(to.x, 0.0, to.z)
	var size := Vector2(2.0 * width, way.length() + 2.0 * width)
	var facing := Basis.looking_at(way) if way.length() > 0.001 else Basis.IDENTITY
	_strip.basis = facing * Basis.from_scale(Vector3(size.x, 1.0, size.y)) # its mesh is 1 by 1
	_strip.position = way / 2.0 + Vector3.DOWN * 0.01 # under the rings
	_strip_material.set_shader_parameter("size", size)
	_strip_material.set_shader_parameter("cancelling", cancelling)
