class_name Burst
extends MeshInstance3D
## A Burst (see GLOSSARY.md): land() lands a Hit again, at once, on every hostile Hurtbox within
## its Burst radius of a point and in sight of it, and shows it as a white ring on the ground. This
## node is that ring: the Attack's swing drawn all the way round, which fades and frees itself. A ball, a
## Character killed and Teleport all burst through land(), so the rule lives here once.

const SCENE := "res://skills/burst/burst.tscn" # loaded, not preloaded: the scene names this script
## How high above its point a Burst looks for what is in sight: body height, where Hurtbox.around()
## looks, so a table (0.31 high) protects nothing and a wall does.
const SIGHT_HEIGHT := 0.5

# True only while land() lands its Hit, so a Character it kills doesn't burst (see Trigger.fire()).
# A flag, not a mark on the Hit (a Hit never changes, ADR 0004) nor an argument of take_hit() (every
# receiver would change).
# Safe because Hit.land() runs in one go, with no await: nothing else lands while it is set.
static var _landing := false


## Whether a Burst is landing its Hit right now: Trigger.fire() reads this, and doesn't burst (a
## Burst's kills don't burst).
static func is_landing() -> bool:
	return _landing


## Lands `hit` on every Hurtbox on its `mask` layers with any part within its Burst radius of
## `point` (on the ground), in sight of it (no wall or prop between, one ray each), and not in
## `skip`. Each is pushed straight away from `point`; one at the point along `along`. Its impact
## plays once, as any landing's does (see Hit.land()). A ring of the radius goes into the world
## beside `beside`, white, or `colour` for a Skill that bursts by itself (see Nova).
static func land(hit: Hit, beside: Node3D, point: Vector3, along: Vector3, skip: Array[Hurtbox] = [], colour := Color.WHITE) -> void:
	var radius := hit.snapshot.number(Skill.BURST_RADIUS)
	var ring: Burst = (load(SCENE) as PackedScene).instantiate()
	beside.add_sibling(ring)
	ring.global_position = point + Vector3.UP * 0.04 # just above the ground, as the swing is
	ring.scale = Vector3.ONE * radius # the plane is 2×2, so its rim is the radius
	var material: ShaderMaterial = ring.material_override
	material.set_shader_parameter(&"color", colour)
	var fade := ring.create_tween()
	fade.tween_method(func(alpha: float) -> void: material.set_shader_parameter("alpha", alpha), 0.55, 0.0, Attack.SWING_FADE)
	fade.tween_callback(ring.queue_free)
	var world := beside.get_world_3d()
	var eye := point + Vector3.UP * SIGHT_HEIGHT
	var pushes: Dictionary[Hurtbox, Vector3] = {}
	for hurtbox in Hurtbox.around(world, point, radius, hit.mask):
		if hurtbox in skip:
			continue
		var at := hurtbox.global_position
		var sight := PhysicsRayQueryParameters3D.create(eye, Vector3(at.x, eye.y, at.z), LandingSpot.WORLD)
		if world.direct_space_state.intersect_ray(sight):
			continue
		var offset := Vector3(at.x - point.x, 0.0, at.z - point.z)
		pushes[hurtbox] = offset.normalized() if offset.length() > 0.01 else along
	_landing = true
	hit.land(pushes)
	_landing = false
