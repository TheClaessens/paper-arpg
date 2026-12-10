class_name Ally
extends Character
## An Ally (see GLOSSARY.md): a Character of the player's Faction. It chases the nearest living
## Enemy within `sight_radius` of itself, in sight, and within reach lands its Hit on it once every
## `cooldown`. Once it has picked an Enemy it keeps it until that Enemy dies or gets away, even out
## of sight around a corner, so it never flicks between two. With no Enemy it walks to its Hit's dealer,
## the player's Character, and stands `follow_distance` from them.
## Its body is on no layer and bumps only into the world, so Enemies don't notice it (Aggro looks
## on the `player` layer), nothing bumps into it, and a crowd never blocks it. Its Chase avoids
## nothing. It has no Hurtbox: nothing can hit it yet.
## Raise hands it `hit` and its cooldown before it enters the tree, and tells it to go with sink().
## It rises out of the floor where it is put down.

## How far it looks for an Enemy, in world units.
@export var sight_radius := 8.0
## How close it walks to an Enemy before it strikes, centre to centre. Its Chase walks again past
## this plus RESUME_MARGIN.
@export var reach := 1.0
## How far from the player it stands when it has no Enemy.
@export var follow_distance := 2.0
## Seconds between two of its strikes: the Ally cooldown of the activation that put it down.
@export var cooldown := 1.0
## The colour of the ring on the ground under it and of its Cut edge, which tell it from an Enemy zombie.
## Raise hands it Raise's Skill colour; this default is for an Ally put down any other way (tests).
@export var ring_colour := Color(0.25, 0.95, 0.35)

## How much farther the target gets before its Chase walks again: as an Enemy's Chase.
const RESUME_MARGIN := 0.3
## The pale tint on its picture, and how strongly (alpha), so it reads apart from Enemy zombies.
const BONE := Color(0.93, 0.9, 0.8, 0.6)
## How much farther than `sight_radius` a picked Enemy may get before it lets go of it, so one at the
## edge isn't picked and let go of frame after frame: picking counts any part of its Hurtbox.
const KEEP_MARGIN := 1.0
## Below this speed while it means to walk, for STUCK_TIME, it is pushing at a prop: it searches a
## new path. The time keeps it from searching every frame, or while it speeds up.
const STUCK_SPEED := 0.5
const STUCK_TIME := 0.25
## How high it looks from, and at, for sight: body height, over props' bases.
const EYE_HEIGHT := 0.5

## The Hit it lands on each strike: the activation that made it, dealt by the player's Character,
## which it follows. Set before it enters the tree.
var hit: Hit

var _target: Hurtbox # the Enemy's Hurtbox it chases, or null
var _cooldown_left := Standee.SINK_TIME # it strikes only once it has risen
var _stuck_for := 0.0

@onready var _movement: Movement = $Movement
@onready var _chase: Chase = $Chase


func _ready() -> void:
	super()
	assert(hit != null, "An Ally is handed its Hit before it enters the tree")
	sunk.connect(queue_free)
	(($Ring as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = ring_colour
	_standee.set_cut_edge(ring_colour) # the ring alone hides behind the cards in front of it
	_standee.tint(BONE) # a zombie among zombies: its picture drained of their green
	_standee.rise()


## Sinks through the floor and is gone: it was replaced, or told to go.
func sink() -> void:
	_die()


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_target = pick_target(_target if is_instance_valid(_target) else null)
	var goal := Vector3.INF
	var stop := follow_distance
	if _target:
		goal = _target.global_position
		stop = reach
	elif hit.dealer:
		goal = hit.dealer.global_position
	_chase.reach_distance = stop
	_chase.resume_distance = stop + RESUME_MARGIN
	var direction := _chase.direction(global_position, goal)
	if _target and _chase.is_standing() and _cooldown_left == 0.0:
		_strike()
	velocity = _movement.next_velocity(velocity, direction, delta)
	if not velocity.is_zero_approx():
		move_and_slide()
		# Slid past a corner of its path onto a prop, it would push at it for good: search anew.
		var stuck := not direction.is_zero_approx() and get_real_velocity().length() < STUCK_SPEED
		_stuck_for = _stuck_for + delta if stuck else 0.0
		if _stuck_for > STUCK_TIME:
			_chase.lose_path()
			_stuck_for = 0.0
	if velocity.is_zero_approx():
		_standee.play(&"idle")
		if goal != Vector3.INF:
			_standee.face(goal - global_position)
	else:
		_standee.play(&"walk")
		_standee.face(velocity)


## The Enemy's Hurtbox to chase: `current` while it can still be hit (its Enemy is alive) and is
## within `sight_radius` and KEEP_MARGIN, even out of sight; otherwise the nearest hostile Hurtbox within
## `sight_radius`, in sight; or null.
func pick_target(current: Hurtbox) -> Hurtbox:
	var mask := Faction.hostile_mask(faction)
	if is_instance_valid(current) and current.collision_layer & mask and _flat_distance(current) <= sight_radius + KEEP_MARGIN:
		return current
	var space := get_world_3d().direct_space_state
	var eye := global_position + Vector3.UP * EYE_HEIGHT
	var seen: Array[Hurtbox] = []
	var positions: Array[Vector3] = []
	for hurtbox in Hurtbox.around(get_world_3d(), global_position, sight_radius, mask):
		var at := Vector3(hurtbox.global_position.x, eye.y, hurtbox.global_position.z)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at, LandingSpot.WORLD)):
			continue # a wall or a prop between
		seen.append(hurtbox)
		positions.append(hurtbox.global_position)
	var i := Hurtbox.nearest_to(global_position, positions, INF)
	return seen[i] if i >= 0 else null


## Lands its Hit on its target, pushing it away, and lunges at it.
func _strike() -> void:
	_cooldown_left = cooldown
	var direction := _target.global_position - global_position
	direction = Vector3(direction.x, 0.0, direction.z).normalized()
	hit.land({_target: direction})
	_standee.face(direction)
	_standee.lunge(direction)


func _flat_distance(node: Node3D) -> float:
	return Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z).length()
