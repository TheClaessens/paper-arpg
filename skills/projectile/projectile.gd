class_name Projectile
extends Area3D
## A ball a Throw Skill throws, such as Fireball's: each Skill's ball is a scene with this script at
## its root, and only its look differs. Thrown with launch(), it flies straight at its Hit's
## Projectile speed and lands its Hit on each hostile Hurtbox it touches, until its front reaches
## its Hit's Range from the centre of the Character that threw it, or it touches a wall or a prop.
## It passes through as many Hurtboxes its Hit lands on as its Hit's Pierce says; a Hurtbox its Hit
## misses doesn't count. After that, each landing spends one Chain: the ball turns
## toward the nearest hostile Hurtbox in sight to the one just hit that it hasn't hit, and flies
## straight at where that Hurtbox stood until its front is its Range from where it chained. With no
## Chain left, or no Hurtbox to chain to, it ends at that landing. Wherever it ends, its Hit's end
## Triggers fire (see Trigger): a Burst there skips the Hurtboxes its Hit landed on, and what they
## leave lies LEFT_BEHIND the first one, on along the flight. It looks for walls and props on the
## `world` layer and for Hurtboxes on its Hit's hostile layers (Hit.mask). It lives in the world
## beside that Character (see Skill._add_to_world()) and needs neither the Skill nor the Character
## once thrown, so it flies on and lands its Hit after they are gone.
## With the Gear for it (Skill.COMES_BACK) it doesn't end there: it turns and flies back to that Character,
## over walls and through every Hurtbox on the way, for half the Damage, and is gone once it is home.

## The name of how fast the ball flies among the Skill's numbers (see GLOSSARY.md, Projectile speed).
const PROJECTILE_SPEED := &"Projectile speed"
## The name of how big the ball is among the Skill's numbers (see GLOSSARY.md, Projectile size).
const PROJECTILE_SIZE := &"Projectile size"
## The smallest it gets, however small Modifiers make it.
const SMALLEST_SIZE := 0.1
## The name of how many balls one activation throws (see GLOSSARY.md, Projectile count).
const PROJECTILE_COUNT := &"Projectile count"
## The name of how many Enemies a ball passes through (see GLOSSARY.md, Pierce).
const PIERCE := &"Pierce"
## The name of how many times a ball flies on to another Enemy after its Hit lands (see
## GLOSSARY.md, Chain).
const CHAIN := &"Chain"

## How far in front of its Character's centre it starts, and how high it flies.
const LAUNCH_OFFSET := 0.45
const FLIGHT_HEIGHT := 0.5
## How far behind the first Hurtbox its Hit landed on it leaves what its end Triggers leave, unless a
## wall or a prop is nearer. A placeholder.
const LEFT_BEHIND := 1.0
## How long it hangs still before it flies back, how near its Character it is home, and how long it looks
## for one that runs away, in seconds and world units.
const TURNS_FOR := 0.12
const HOME := 0.5
const GIVES_UP_AFTER := 4.0

## The Sound of it ending, on whom it hit or on a wall, or null: a Hit has its own on an Enemy.
@export var end_sound: AudioStream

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
var _reach := 0.0 # its radius for Hurtboxes: its scene's times its Projectile size
var _leaves_at := Vector3.ZERO # on the ground, behind the first Hurtbox its Hit landed on
var _coming_back := 0.0 # above 0: it is on its way back, for this long
var _hurtboxes_hit: Array[Hurtbox] = [] # those its Hit landed on, even once freed

@onready var _shape: SphereShape3D = ($CollisionShape3D as CollisionShape3D).shape


func _ready() -> void:
	monitoring = false # it finds what it touches itself, along each step (see _physics_process())


## Throws it, once it is in the world (see Skill._add_to_world(); it sets its position and reads its
## shape, which need the tree), from `centre`, the centre of the Character that throws it, along
## `direction` (a unit vector on the ground). It carries `ball_hit`, which it lands on each Hurtbox
## it touches on that Hit's hostile layers (Hit.mask). It starts LAUNCH_OFFSET along `direction`
## and FLIGHT_HEIGHT up, and flies until its front is its Hit's Range from `centre` (see
## GLOSSARY.md, Range). With a Projectile speed of 0, or a Range that ends inside it, it ends where
## it starts. Its look and its reach for Hurtboxes grow with its Projectile size. For walls and props
## it stays as big as its scene makes it, or a big one thrown along a wall would end on it at once.
func launch(ball_hit: Hit, centre: Vector3, direction: Vector3) -> void:
	assert(is_inside_tree(), "A ball is launched once it is in the world: Skill._add_to_world() first.")
	_hit = ball_hit
	_direction = direction
	global_position = centre + direction * LAUNCH_OFFSET + Vector3.UP * FLIGHT_HEIGHT
	global_basis = Basis.looking_at(direction) # its look points where it flies
	var can_fly := hit.snapshot.number(PROJECTILE_SPEED) > 0.0
	var size := maxf(hit.snapshot.number(PROJECTILE_SIZE), SMALLEST_SIZE)
	_reach = _shape.radius * size
	for part: Node3D in get_children(): # each about its own middle, so the shadow stays on the ground
		part.scale *= size
	# Its front is its reach ahead of its centre, and its centre starts LAUNCH_OFFSET out.
	_flight = hit.snapshot.number(Skill.RANGE) - LAUNCH_OFFSET - _reach if can_fly else 0.0


## Each physics step it looks along the whole step, so it touches all it passes however fast it
## flies: a wall or a prop stops it where it first touches one, and it lands on the Hurtboxes it
## touches before that point, nearest first. It ends at the wall after those landings.
func _physics_process(delta: float) -> void:
	if _coming_back > 0.0:
		_fly_back(delta)
		return
	if _flown >= _flight: # at its end, which the last physics step has looked at
		_end()
		return
	var step := minf(hit.snapshot.number(PROJECTILE_SPEED) * delta, _flight - _flown)
	var motion := _direction * step
	var wall_at := _first_touch(motion, Hurtbox.WORLD, false, [])
	if wall_at >= 0.0:
		motion *= wall_at
	var exclude := _rids_hit() # it may touch one again after knocking it ahead
	var touched: Array[Hurtbox] = []
	var hurtbox_at := _first_touch(motion, hit.mask, true, exclude)
	while hurtbox_at >= 0.0:
		for found in _touched_along(motion * hurtbox_at, hit.mask, true, exclude): # the first, or several at once
			exclude.append(found.rid)
			var hurtbox := found.collider as Hurtbox
			if hurtbox:
				touched.append(hurtbox)
		hurtbox_at = _first_touch(motion, hit.mask, true, exclude)
	global_position += motion
	_flown += step
	for hurtbox in touched:
		if is_queued_for_deletion() or _coming_back > 0.0: # it ended at an earlier one: nothing else counts
			return
		_land_on(hurtbox)
	if wall_at >= 0.0 and _coming_back == 0.0:
		_end()


## How far along `motion` (a fraction from 0 to 1) the ball moves from where it is when it first
## touches something on `mask` that isn't in `exclude` (areas if `areas`, else bodies), or -1.0 if
## it touches nothing all the way. Looking farther only ever touches more, so it halves the gap 10
## times: the fraction it gives touches, and is within a thousandth of the motion of the first touch.
func _first_touch(motion: Vector3, mask: int, areas: bool, exclude: Array[RID]) -> float:
	if _touched_along(motion, mask, areas, exclude).is_empty():
		return -1.0
	var clear := 0.0 # it moves this far touching nothing
	var touching := 1.0 # and touches something by here
	for i in 10:
		var half := (clear + touching) / 2.0
		if _touched_along(motion * half, mask, areas, exclude).is_empty():
			clear = half
		else:
			touching = half
	return touching


## What the ball touches on `mask` (areas if `areas`, else bodies), leaving out `exclude`, as it
## moves from where it is along `motion`: all it covers on the way is a capsule of its radius (its
## scene's for bodies, its reach for areas),
## lying along `motion` (intersect_shape's results, see PhysicsDirectSpaceState3D). Jolt's
## cast_motion would be the engine's way, but it looks only at where the motion ends.
func _touched_along(motion: Vector3, mask: int, areas: bool, exclude: Array[RID]) -> Array[Dictionary]:
	var capsule := CapsuleShape3D.new()
	capsule.radius = _reach if areas else _shape.radius
	capsule.height = motion.length() + 2.0 * capsule.radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	# A capsule stands along its Y; its look's Z lies along `motion`, so turn it a quarter about X.
	query.transform = Transform3D(global_basis * Basis(Vector3.RIGHT, PI / 2.0), global_position + motion / 2.0)
	query.collision_mask = mask
	query.collide_with_areas = areas
	query.collide_with_bodies = not areas
	query.exclude = exclude
	return get_world_3d().direct_space_state.intersect_shape(query)


## Lands its Hit on `hurtbox`, which it touched: through it with Pierce, then on with a
## Chain, else it ends here.
func _land_on(hurtbox: Hurtbox) -> void:
	var guarded := hurtbox.is_of_any(hit.mask) and hurtbox.guards(_direction)
	if not hit.land({hurtbox: _direction}):
		if guarded: # a Guard stopped it: it ends there, and doesn't get behind it on the way back
			_end()
			_hurtboxes_hit.append(hurtbox)
		return # else its Character died earlier in this physics step
	_hurtboxes_hit.append(hurtbox)
	if _hurtboxes_hit.size() == 1:
		_leaves_at = _behind(hurtbox)
	var passes_through := hit.snapshot.count(PIERCE, 0)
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
	_flight = hit.snapshot.number(Skill.RANGE) - _reach


## The spot on the ground LEFT_BEHIND `hurtbox`, on along the ball's own path, but only as far as the
## ball itself could fly on: never in a wall or past one.
func _behind(hurtbox: Hurtbox) -> Vector3:
	var on := _direction * ((hurtbox.global_position - global_position).dot(_direction) + LEFT_BEHIND)
	var wall_at := _first_touch(on, Hurtbox.WORLD, false, [])
	return global_position - Vector3.UP * FLIGHT_HEIGHT + (on * wall_at if wall_at >= 0.0 else on)


## Ends it where it is, firing its Hit's end Triggers first, on the ground under it. Once: a ball
## already ending (at a Hurtbox, then at the wall behind it in the same step) does nothing more.
func _end() -> void:
	if is_queued_for_deletion() or _coming_back > 0.0:
		return
	Sounds.play(end_sound)
	Trigger.fire(Trigger.When.END, hit, self, global_position - Vector3.UP * FLIGHT_HEIGHT, _direction, _hurtboxes_hit)
	if not _hurtboxes_hit.is_empty(): # a miss leaves nothing
		Trigger.leave_all(hit.snapshot.triggers(Trigger.When.END), self, _leaves_at)
	if hit.snapshot.comes_back() and hit.dealer and hit.snapshot.number(PROJECTILE_SPEED) > 0.0:
		_hit = hit.echo()
		_hurtboxes_hit.clear()
		_coming_back = 0.0001
	else:
		queue_free()


## One physics step of its way back: toward its Character, landing on every Hurtbox it passes, once each.
func _fly_back(delta: float) -> void:
	_coming_back += delta
	var home := hit.dealer
	if home == null or home.health.is_dead() or _coming_back > GIVES_UP_AFTER:
		queue_free()
		return
	if _coming_back < TURNS_FOR:
		return
	var way := (home.global_position - global_position) * Vector3(1.0, 0.0, 1.0)
	if way.length() <= HOME:
		queue_free()
		return
	_direction = way.normalized()
	global_basis = Basis.looking_at(_direction)
	var motion := way.limit_length(hit.snapshot.number(PROJECTILE_SPEED) * delta)
	for found in _touched_along(motion, hit.mask, true, _rids_hit()):
		var hurtbox := found.collider as Hurtbox
		if hurtbox:
			_hurtboxes_hit.append(hurtbox) # once, also when a Guard stops it
			hit.land({hurtbox: _direction})
	global_position += motion


## The Hurtboxes its Hit landed on, for a search to leave out. One freed with its Character is not among
## them, though `_hurtboxes_hit` keeps it, as that counts landings.
func _rids_hit() -> Array[RID]:
	var rids: Array[RID] = []
	for hurtbox in _hurtboxes_hit:
		if is_instance_valid(hurtbox):
			rids.append(hurtbox.get_rid())
	return rids


## The Hurtbox to chain to from `landed_on`: of those on its layers with any part within its Range
## of the ground under it, in sight of there (see Hurtbox.in_sight()), that its Hit hasn't landed
## on, the nearest `landed_on`; or null.
func _next_after(landed_on: Hurtbox) -> Hurtbox:
	var ground := global_position - Vector3.UP * FLIGHT_HEIGHT
	var reach := hit.snapshot.number(Skill.RANGE)
	var candidates: Array[Hurtbox] = []
	var positions: Array[Vector3] = []
	for candidate in Hurtbox.in_sight(get_world_3d(), ground, reach, hit.mask):
		if candidate in _hurtboxes_hit:
			continue
		candidates.append(candidate)
		positions.append(candidate.global_position)
	var i := Hurtbox.nearest_to(landed_on.global_position, positions, INF)
	return candidates[i] if i >= 0 else null
