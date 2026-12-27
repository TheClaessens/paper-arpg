class_name GroundMark
extends MeshInstance3D
## Shows on the ground what a Skill of an Enemy will reach (see GLOSSARY.md, Wind-up): a lane or a circle
## that fills up by the moment the Skill lands. Whoever shows it takes it away with hide().

const SHADER := preload("res://skills/enemy/ground_mark.gdshader")
## How high above the ground it lies.
const HEIGHT := 0.045

var _fill: Tween


func _init() -> void:
	mesh = PlaneMesh.new()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material_override = material
	hide()


## A lane from where its parent stands along `aim`, `length` long and `width` wide, full in `seconds`.
func show_lane(aim: Vector3, length: float, width: float, seconds: float) -> void:
	var way := Vector3(aim.x, 0.0, aim.z).normalized()
	_show(true, Vector2(width, length), way * length / 2.0, way, seconds)


## A circle of `radius` around `offset` from where its parent stands, full in `seconds`.
func show_circle(offset: Vector3, radius: float, seconds: float) -> void:
	_show(false, Vector2.ONE * radius * 2.0, Vector3(offset.x, 0.0, offset.z), Vector3.FORWARD, seconds)


## A Boss with a Recovery after its Skill uses the same spot for the gold ring.
func show_recovery(fraction: float) -> void:
	if fraction <= 0.0:
		hide()
		return
	if not visible:
		(mesh as PlaneMesh).size = Vector2(2.6, 2.6)
		position = Vector3.UP * HEIGHT
		basis = Basis.IDENTITY
		show()
	(material_override as ShaderMaterial).set_shader_parameter(&"recovery", fraction)


func _show(lane: bool, size: Vector2, at: Vector3, way: Vector3, seconds: float) -> void:
	(mesh as PlaneMesh).size = size
	position = at + Vector3.UP * HEIGHT
	basis = Basis.looking_at(way)
	var material: ShaderMaterial = material_override
	material.set_shader_parameter(&"recovery", 0.0)
	material.set_shader_parameter("lane", lane)
	material.set_shader_parameter("size", size)
	material.set_shader_parameter("filled", 0.0)
	if _fill:
		_fill.kill()
	_fill = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_fill.tween_property(material, ^"shader_parameter/filled", 1.0, seconds)
	show()


## How far along `aim` from `from` it is to the first wall or prop, no farther than `most`.
static func free_length(world: World3D, from: Vector3, aim: Vector3, most: float) -> float:
	var eye := from + Vector3.UP * Hurtbox.BODY_HEIGHT
	var end := eye + Vector3(aim.x, 0.0, aim.z).normalized() * most
	var met := world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, end, Hurtbox.WORLD))
	return most if met.is_empty() else eye.distance_to(met["position"] as Vector3)
