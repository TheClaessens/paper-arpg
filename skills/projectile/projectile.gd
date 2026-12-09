class_name Projectile
extends Area3D
## A ball a Throw Skill throws, such as Fireball's or Spark's: each Skill's ball is a scene with
## this script at its root, and only its look differs. Thrown with launch(), it flies straight at
## its Hit's Projectile speed and lands its Hit on each hostile Hurtbox it touches, until its front
## reaches its Hit's Range from the centre of the Character that threw it, or it touches a wall or a
## prop. With Pierce among its Hit's Snapshot's tags it passes through the first Hurtbox its Hit
## lands on; a Hurtbox its Hit misses doesn't count. After that, each landing spends one Chain: the
## ball turns toward the nearest hostile Hurtbox in sight to the one just hit that it hasn't hit,
## and flies straight at where that Hurtbox stood until its front is its Range from where it
## chained. With no Chain left, or no Hurtbox to chain to, it ends at that landing. Wherever it
## ends, its Hit's end Triggers fire (see Trigger): a Burst there skips the Hurtboxes its Hit landed
## on. It looks for walls and props on the `world` layer and for Hurtboxes on its Hit's hostile
## layers (Hit.mask). It lives in the world beside that Character (see Skill._add_to_world()) and
## needs neither the Skill nor the Character once thrown, so it flies on and lands its Hit after
## they are gone.

## The name of how fast the ball flies among the Skill's numbers (see GLOSSARY.md, Projectile speed).
const PROJECTILE_SPEED := &"Projectile speed"
## The name of how many balls one activation throws (see GLOSSARY.md, Projectile count).
const PROJECTILE_COUNT := &"Projectile count"
## The name of how many times a ball flies on to another Enemy after its Hit lands (see
## GLOSSARY.md, Chain).
const CHAIN := &"Chain"

## How far in front of its Character's centre it starts, and how high it flies.
const LAUNCH_OFFSET := 0.45
const FLIGHT_HEIGHT := 0.5

## The Hit it carries and lands: its throw's Snapshot and the Character that threw it. Set by
## launch(); it never changes after.
var hit: Hit:
	get:
		return _hit
	set(_value):
		assert(false, "A ball's Hit is set by launch() and never changes")

var _hit: Hit
var _direction := Vector3.FORWARD # a unit vector on the ground
var _flight := 0.0 # how far its centre flies before it ends
var _flown := 0.0
var _hurtboxes_hit: Array[Hurtbox] = [] # those its Hit landed on

@onready var _shape: SphereShape3D = ($CollisionShape3D as CollisionShape3D).shape


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


## Throws it, once it is in the world (see Skill._add_to_world(); it sets its position and reads its
## shape, which need the tree), from `centre`, the centre of the Character that throws it, along
## `direction` (a unit vector on the ground). It carries `ball_hit`, which it lands on each Hurtbox
## it touches on that Hit's hostile layers (Hit.mask). It starts LAUNCH_OFFSET along `direction`
## and FLIGHT_HEIGHT up, and flies until its front is its Hit's Range from `centre` (see
## GLOSSARY.md, Range). With a Projectile speed of 0, or a Range that ends inside it, it ends where
## it starts.
func launch(ball_hit: Hit, centre: Vector3, direction: Vector3) -> void:
	assert(is_inside_tree(), "A ball is launched once it is in the world: Skill._add_to_world() first.")
	_hit = ball_hit
	_direction = direction
	collision_mask |= hit.mask
	global_position = centre + direction * LAUNCH_OFFSET + Vector3.UP * FLIGHT_HEIGHT
	global_basis = Basis.looking_at(direction) # its look points where it flies, as Spark's bolt does
	var can_fly := hit.snapshot.number(PROJECTILE_SPEED) > 0.0
	# Its front is its radius ahead of its centre, and its centre starts LAUNCH_OFFSET out.
	_flight = hit.snapshot.number(Skill.RANGE) - LAUNCH_OFFSET - _shape.radius if can_fly else 0.0


# ponytail: moves by setting its position and trusts the physics step's overlaps, so it can skip
# whatever is thinner than one step (Projectile speed / 60). At Fireball's 12 a step is 0.2, and
# only a graze within 0.011 of a Hurtbox's edge can slip by. Above 24 a Hurtbox passed more than
# 0.40 from its centre can slip by, above 46 the thinnest prop head-on (a table), above 54 a
# Hurtbox head-on, above 84 a wall. With the first Modifier on Projectile speed, sweep it instead:
# cast_motion along each step for the wall or prop that stops it, and the Hurtboxes the swept ball
# touches before that point, taken in travel order.
func _physics_process(delta: float) -> void:
	if _flown >= _flight: # at its end, which the last physics step has looked at
		_end()
		return
	var step := minf(hit.snapshot.number(PROJECTILE_SPEED) * delta, _flight - _flown)
	global_position += _direction * step
	_flown += step


## A wall or a prop: it stops the ball.
func _on_body_entered(_body: Node3D) -> void:
	_end()


func _on_area_entered(area: Area3D) -> void:
	if is_queued_for_deletion(): # it ended earlier in this physics step: nothing else counts
		return
	var hurtbox := area as Hurtbox
	if not hurtbox or hurtbox in _hurtboxes_hit: # touching it again after knocking it ahead
		return
	# The Hit missed: the Character of the Hurtbox it touched died earlier in this physics step.
	if not hit.land({hurtbox: _direction}):
		return
	_hurtboxes_hit.append(hurtbox)
	var passes_through := 1 if SkillTag.PIERCE in hit.snapshot.tags else 0
	if _hurtboxes_hit.size() <= passes_through:
		return
	if _hurtboxes_hit.size() > passes_through + hit.snapshot.count(CHAIN, 0):
		_end()
		return
	var next := _next_after(hurtbox)
	if not next:
		_end()
		return
	# Straight at where it stands now, its Range again from here.
	_direction = Vector3(next.global_position.x - global_position.x, 0.0, next.global_position.z - global_position.z).normalized()
	if not _direction.is_zero_approx():
		global_basis = Basis.looking_at(_direction)
	_flown = 0.0
	_flight = hit.snapshot.number(Skill.RANGE) - _shape.radius


## Ends it where it is, firing its Hit's end Triggers first, on the ground under it. Once: a ball
## already ending (a second wall in the same physics step) does nothing more.
func _end() -> void:
	if is_queued_for_deletion():
		return
	Trigger.fire(Trigger.When.END, hit, self, global_position - Vector3.UP * FLIGHT_HEIGHT, _direction, _hurtboxes_hit)
	queue_free()


## The Hurtbox to chain to from `landed_on`: of those on its layers with any part within its Range
## of where it is, that its Hit hasn't landed on and that it can see (no wall or prop between, one
## ray each), the nearest `landed_on`; or null.
func _next_after(landed_on: Hurtbox) -> Hurtbox:
	var space := get_world_3d().direct_space_state
	var ground := global_position - Vector3.UP * FLIGHT_HEIGHT
	var reach := hit.snapshot.number(Skill.RANGE)
	var candidates: Array[Hurtbox] = []
	var positions: Array[Vector3] = []
	for candidate in Hurtbox.around(get_world_3d(), ground, reach, hit.mask):
		if candidate in _hurtboxes_hit:
			continue
		var at_height := Vector3(candidate.global_position.x, global_position.y, candidate.global_position.z)
		var sight := PhysicsRayQueryParameters3D.create(global_position, at_height, LandingSpot.WORLD)
		if space.intersect_ray(sight):
			continue
		candidates.append(candidate)
		positions.append(candidate.global_position)
	var i := Hurtbox.nearest_to(landed_on.global_position, positions, INF)
	return candidates[i] if i >= 0 else null
