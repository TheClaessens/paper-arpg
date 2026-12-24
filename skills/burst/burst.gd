class_name Burst
extends MeshInstance3D
## A Burst (see GLOSSARY.md): land() lands a Hit again, at once, on every hostile Hurtbox within
## its Burst radius of a point and in sight of it, and shows it as a paper ring on the ground. This
## node is that ring: the Attack's swing drawn all the way round, which fades and frees itself. A ball
## and a Character killed both burst through land(), so the rule lives here once.

const SCENE := "res://skills/burst/burst.tscn" # loaded, not preloaded: the scene names this script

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
## beside `beside`.
static func land(hit: Hit, beside: Node3D, point: Vector3, along: Vector3, skip: Array[Hurtbox] = []) -> void:
	var radius := hit.snapshot.number(Skill.BURST_RADIUS)
	show_ring(beside, point, radius)
	var pushes: Dictionary[Hurtbox, Vector3] = {}
	for hurtbox in Hurtbox.in_sight(beside.get_world_3d(), point, radius, hit.mask):
		if hurtbox in skip:
			continue
		var at := hurtbox.global_position
		var offset := Vector3(at.x - point.x, 0.0, at.z - point.z)
		pushes[hurtbox] = offset.normalized() if offset.length() > 0.01 else along
	_landing = true
	hit.land(pushes)
	_landing = false


## Shows only the ring, `radius` wide around `point`, in the world beside `beside`.
static func show_ring(beside: Node3D, point: Vector3, radius: float) -> void:
	var ring: Burst = (load(SCENE) as PackedScene).instantiate()
	beside.add_sibling(ring)
	ring.global_position = point + Vector3.UP * 0.04 # just above the ground, as the swing is
	ring.scale = Vector3.ONE * radius # the plane is 2×2, so its rim is the radius
	var material: ShaderMaterial = ring.material_override
	var fade := ring.create_tween()
	fade.tween_method(func(alpha: float) -> void: material.set_shader_parameter("alpha", alpha), Attack.SWING_ALPHA, 0.0, Attack.SWING_FADE)
	fade.tween_callback(ring.queue_free)
