class_name Aggro
extends Area3D
## An Enemy's Aggro (see GLOSSARY.md). Notices the player's Character, or its Ally, within
## the Aggro radius, once. The sphere masks only the `player` and `ally` physics layers, so the physics
## engine does the looking: anything it reports is one of them.

## The player's Character or its Ally came within `radius`. Aggro never ends, so this fires once.
signal aggroed(target: Node3D)

## The group every Aggro's ring is in, so the `aggro` command reaches them all at once.
const RING_GROUP := &"aggro_rings"
## Wider than the body of the player's Character or its Ally: how far the middle of one that touches the
## sphere can be outside the radius.
const BODY := 0.5

## Shows every Aggro's ring on the ground. Toggled by the `aggro` console command.
static var rings_visible := false

## The Aggro radius, in world units.
@export var radius := 6.0

@onready var _sphere: SphereShape3D = ($Sphere as CollisionShape3D).shape
@onready var _ring: MeshInstance3D = $Ring


# Every Aggro registers the same static callback: the first registers the command and the rest
# do nothing. A static callback has no node to leave with, so the command outlives every Aggro.
func _enter_tree() -> void:
	Console.register_toggle(&"aggro", Aggro._toggle_rings, &"Draw", "Draw every Enemy's Aggro radius.", Aggro._rings_shown)


func _ready() -> void:
	_sphere.radius = radius
	var ring := _ring.mesh as TorusMesh
	ring.outer_radius = radius
	ring.inner_radius = radius - 0.08
	_ring.add_to_group(RING_GROUP)
	_ring.visible = rings_visible # an Aggro placed while they show starts shown
	body_entered.connect(_on_body_entered)


# Static, so it has no node to find the tree through: the engine's main loop is the tree.
static func _toggle_rings(_args: PackedStringArray) -> String:
	rings_visible = not rings_visible
	(Engine.get_main_loop() as SceneTree).set_group(RING_GROUP, &"visible", rings_visible)
	return "aggro %s" % ("on" if rings_visible else "off")


# Whether the rings show, for the Console's pinned button.
static func _rings_shown() -> bool:
	return rings_visible


func _on_body_entered(body: Node3D) -> void:
	# A body moved this frame is still reported where it was: the player on the Entrance again, after a
	# death in here. Once that is put right it leaves the sphere, so coming near later reports it again.
	var away := body.global_position - global_position
	if Vector2(away.x, away.z).length() > radius + BODY:
		return
	# Stop looking, so the player walking out and back in doesn't fire again. Physics is
	# mid-report here and won't let monitoring change, hence deferred.
	set_deferred(&"monitoring", false)
	aggroed.emit(body)
