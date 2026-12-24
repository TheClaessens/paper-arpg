class_name Chase
extends NavigationAgent3D
## Walks a Character along the navmesh to a target its Character names each physics frame, stopping
## within `reach_distance` of it and walking again once it is past `resume_distance`. Its Character
## picks the target (an Enemy, through its Aggro), walks with the direction it answers and handles
## avoidance's answer, `velocity_computed`, itself, since that moves the body.

## How far the target moves before it asks the navmesh for a new path, in world units.
## Each new target position costs a whole path search, so not every physics frame.
const REPATH_DISTANCE := 0.25
## How far off the spot is that it backs away to, from a target nearer than `least_distance`.
const BACK_AWAY := 2.0

## Stops this close to the target, in world units.
@export var reach_distance := 1.0
## Walks again once the target is this far away. Larger than `reach_distance`, so a small
## step by the target doesn't flick the Character between walking and standing.
@export var resume_distance := 1.3
## Backs away from a target nearer than this, in world units; 0 never does.
@export var least_distance := 0.0
## Whether it keeps walking, however near it is, until the target is in sight (see GLOSSARY.md).
@export var needs_sight := false

var _chasing := false
var _path_target := Vector3.INF # where the current path leads: nowhere yet


## Whether to chase a target `distance` away, given whether it is chasing now.
func should_chase(chasing: bool, distance: float) -> bool:
	return distance > (reach_distance if chasing else resume_distance)


## Whether a target now at `target` is far enough from where the path leads, `path_target`, to
## search for a new path. With no path yet (Vector3.INF) it is.
static func should_repath(path_target: Vector3, target: Vector3) -> bool:
	return path_target.distance_to(target) > REPATH_DISTANCE


## The direction on the ground to walk from `from` toward `target` along the navmesh, or zero to
## stand: within reach, or with no target (Vector3.INF). Called once per physics frame.
func direction(from: Vector3, target: Vector3) -> Vector3:
	var to_walk := Vector3.ZERO
	var away := _flat(from - target) if target != Vector3.INF else Vector3.ZERO
	if away.length() < least_distance and not away.is_zero_approx():
		_chasing = true
		target = from + away.normalized() * BACK_AWAY
	else:
		_chasing = target != Vector3.INF and (should_chase(_chasing, away.length()) or _is_hidden(from, target))
	if _chasing:
		if should_repath(_path_target, target):
			_path_target = target
			target_position = _path_target
		to_walk = _flat(get_next_path_position() - from).normalized()
	else:
		_path_target = Vector3.INF # a path it stopped on may be finished: search anew on resuming
	# An agent ignores agents of lower priority. Within reach a Character holds its ground, and
	# the ones still chasing walk around it instead of shoving it onto the target.
	avoidance_priority = 0.5 if _chasing else 1.0
	return to_walk


## Whether it needs to see `target` and doesn't.
func _is_hidden(from: Vector3, target: Vector3) -> bool:
	return needs_sight and not Hurtbox.sees((get_parent() as Node3D).get_world_3d(), from, target)


## Forgets its path, for a Character pushed off it: it searches a new one once it chases again.
func lose_path() -> void:
	_path_target = Vector3.INF


## The part of `vector` along the ground. Path points sit a little above the floor.
func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
