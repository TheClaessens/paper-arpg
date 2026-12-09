class_name Enemy
extends Character
## A Character of the Enemies' Faction (see GLOSSARY.md). Stands still until its Aggro notices
## the player, then chases them for good with its Chase, which walks it along the navmesh and stops
## it within reach. While the player is dead it stands still.
## Staggered, it slides with the knockback and doesn't chase until the Stagger ends. At 0
## Health it dies: it sinks through the floor where it stood and is gone.

var _target: Node3D

@onready var _movement: Movement = $Movement
@onready var _chase: Chase = $Chase


func _ready() -> void:
	super()
	assert(hurtbox, "An Enemy needs a Hurtbox")
	sunk.connect(queue_free)
	($Aggro as Aggro).aggroed.connect(func(target: Node3D) -> void: _target = target)
	_chase.velocity_computed.connect(_on_velocity_computed)
	_chase.max_speed = _movement.speed # avoidance never speeds an Enemy past its own top speed


func _physics_process(delta: float) -> void:
	if _slide(delta):
		_chase.lose_path() # knocked off its path
		return
	# A dead player keeps the Enemy's Aggro, but it stops chasing until the Level restarts.
	var target_alive := _target != null and not (_target is Character and (_target as Character).health.is_dead())
	var direction := _chase.direction(global_position, _target.global_position if target_alive else Vector3.INF)
	var next_velocity := _movement.next_velocity(velocity, direction, delta)
	# Avoidance may bend the velocity around other Enemies and hands the result back through
	# velocity_computed later this frame. With avoidance off the agent never answers.
	if _chase.avoidance_enabled:
		_chase.velocity = next_velocity
	else:
		_on_velocity_computed(next_velocity)


## Staggered, it slides with the knockback and doesn't chase: it skips the navigation agent.
## Says whether it is staggered. A frame the world is frozen in moves nothing, and the slide
## ends at rest.
func _slide(delta: float) -> bool:
	if _stagger == null or not _stagger.is_active():
		return false
	velocity = _stagger.next_velocity(delta)
	if delta > 0.0: # not in a frozen frame, where move_and_slide() would only push it out of what presses on it
		move_and_slide()
	if not _stagger.is_active():
		velocity = Vector3.ZERO
	return true


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	velocity = safe_velocity
	# Standing still skips move_and_slide: it would push the Enemy out of every Enemy pressing
	# into it, and a pack arriving behind would shove the first ones onto the player.
	if not velocity.is_zero_approx():
		move_and_slide()
	if velocity.is_zero_approx():
		_standee.play(&"idle")
		if _target:
			_standee.face(_target.global_position - global_position)
	else:
		_standee.play(&"walk")
		_standee.face(velocity)


## At 0 Health it dies as every Character does (see Character._die()), and other Enemies no
## longer steer around it. Gone once the sink ends.
func _die() -> void:
	super()
	_chase.avoidance_enabled = false


## Restored as every Character is, and other Enemies steer around it again.
func _restore() -> void:
	super()
	_chase.avoidance_enabled = true

