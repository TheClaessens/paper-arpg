class_name Enemy
extends Character
## A Character of the Enemies' Faction (see GLOSSARY.md). Stands still until its Aggro notices
## the player's Character or its Ally, then chases for good with its Chase, which walks it along the
## navmesh and stops it within reach: whichever of the two is nearer, or the Ally while it is within that
## Ally's Draw radius. While the player is dead it
## stands still.
## With the player within a Skill's Range and the Skill off Cooldown, it starts a Wind-up (its
## WindUp node): it stands still facing the Aim, the ground shows what the Skill will reach,
## and the Skill activates along that Aim when the Wind-up runs out. Without a WindUp it activates
## the Skill at once, as it does with a Wind-up of no length. Of several Skills it uses the first under
## its Skills node that it can use now. A SkillUse under a Skill says more: when, how long the Wind-up is,
## what the ground shows, and the Recovery after it, in which it stands helpless.
## A Skill can go on after its activation, moving the Enemy (see Skill.go_on()): it does nothing else then.
## It holds its Guard, if it has one, toward the player, except in a Wind-up, a Recovery or a Stagger.
## With the player underground and no Ally to go for, it has lost them: it stands and looks around with a
## "?" over its head (its LostMark), until shortly after they are up.
## Staggered, it slides with the knockback and doesn't chase until the Stagger ends; a Stagger ends
## a Wind-up with nothing activated. At 0 Health it dies: any Wind-up ends the same way, and it
## sinks through the floor where it stood and is gone.

## It noticed the player's Character or its Ally, by proximity or a damaging Hit on a Boss.
signal noticed

## Extra Damage in percent while a Boss is in Recovery.
const RECOVERY_BONUS := 70
## How long after the player is up again it finds them, in seconds.
const FIND_TIME := 0.35
## How much nearer another target must be before it leaves the one it chases, in world units: two at
## much the same distance don't turn it back and forth.
const SWITCH_DISTANCE := 0.5
## How long it looks one way before it turns to look the other, in seconds.
const LOOK_TIME := 0.22
## How far its Standee rocks when its Guard stops a Hit, in radians.
const BLOCK_RECOIL := 0.12

## Its name, for a Boss: what its Boss bar says. Empty for any other Enemy.
@export var title := ""
## What it leaves when the player kills it. Null: what every ordinary Enemy does (Drops.ORDINARY).
@export var drops: DropTable
## The Sound of it noticing the player, or null.
@export var notice_sound: AudioStream

## Whether it has left its Drops, which it does once.
var has_dropped := false
## How much tougher than their kind the Enemies are that it brings into the Level, as make_tougher() takes it:
## the factors of their Health, their Damage and their speed.
var brings_tougher := Vector3.ONE

var _target: Node3D
var _aggroed := false
var _own: Array[Skill] = [] # its Skills, in the order it prefers them
var _uses: Dictionary[Skill, SkillUse] = {} # of those that have one
var _skill: Skill # the one it winds up or used last, or null
var _going_on := false # _skill is still moving it
var _recovery_left := 0.0
var _warning: AudioStream # a Boss has its own Wind-up sounds, safe to stop on cancellation
var _slid := false # the knockback moved it this physics frame, its Stagger's last one too
var _mark: GroundMark # what the ground shows in a Wind-up, or null without a SkillUse

var _hidden: Character # who went underground while it chased them, and
var _hidden_left := 0.0 # how long until it can find them again, which runs once they are up
var _lost_left := 0.0 # above 0 while it has lost its target; it runs once the target is up
var _look := Vector3.ZERO # the way it looks around: toward where it lost its target, then the other way
var _look_left := 0.0 # time left before it turns

@onready var _chase: Chase = $Chase
@onready var _wind_up: WindUp = get_node_or_null(^"WindUp") # null: activates its Skill at once
@onready var _lost_mark: Node3D = $LostMark
@onready var _haste_mark: Node3D = $HasteMark
@onready var _guard: Guard = get_node_or_null(^"Guard") # null: every Hit lands


func _ready() -> void:
	super()
	assert(hurtbox, "An Enemy needs a Hurtbox")
	_own = skills
	for skill in _own:
		var use := SkillUse.of(skill)
		if use:
			_uses[skill] = use
	if not _uses.is_empty():
		_mark = GroundMark.new()
		add_child(_mark)
	if _guard:
		hurtbox.guard = _guard
		_guard.blocked.connect(_standee.recoil.bind(BLOCK_RECOIL))
	_haste_mark.position = _lost_mark.position # each kind sets that one over its head; they never show together
	sunk.connect(queue_free)
	($Aggro as Aggro).aggroed.connect(_on_aggroed)
	_chase.velocity_computed.connect(_on_velocity_computed)


## Makes it tougher than its kind: `health_factor` times the Health, `damage_factor` times the Damage of its
## Skills and `speed_factor` times the walking speed. Before it enters the tree. Called again, the factors
## multiply.
func make_tougher(health_factor: float, damage_factor: float, speed_factor := 1.0) -> void:
	assert(not is_inside_tree(), "make_tougher() comes before the Enemy enters the tree")
	($Health as Health).max_health *= health_factor
	($Movement as Movement).speed *= speed_factor
	for skill in skills:
		var use := SkillUse.of(skill)
		if use:
			use.speed_factor *= speed_factor
	var stronger := NumberChange.new()
	stronger.number = Skill.DAMAGE
	stronger.kind = NumberChange.Kind.MORE
	stronger.amount = (damage_factor - 1.0) * 100.0
	var modifier := Modifier.new()
	modifier.title = "Tougher"
	modifier.number_changes = [stronger]
	modifiers = modifiers + ([modifier] as Array[Modifier]) # a new list: the scene's may be shared


## A Boss can recover between strikes of one Skill, or after the whole Skill ends.
func recovery_fraction() -> float:
	if title.is_empty():
		return 0.0
	if _going_on:
		return _uses[_skill].recovery_fraction
	return _recovery_left / _uses[_skill].recovery if _recovery_left > 0.0 else 0.0


## The Boss bar and the Hit use the same clock.
func damage_of(snapshot: Snapshot) -> float:
	var amount := super(snapshot)
	return amount * (1.0 + RECOVERY_BONUS / 100.0) if recovery_fraction() > 0.0 else amount


## Whom it is after now, or null.
func quarry() -> Character:
	return _target as Character if is_instance_valid(_target) else null


func _on_aggroed(target: Node3D) -> void:
	if _aggroed or health.is_dead():
		return
	_target = target
	_aggroed = true
	Sounds.play(notice_sound)
	noticed.emit()


## A Boss can be hit from outside its Aggro radius. Let the Hit land before it notices:
## a lethal opener must never bring up its Boss bar or start its Music.
func _on_hit_taken(hit: Hit, direction: Vector3) -> void:
	var before := health.current
	super(hit, direction)
	if not title.is_empty() and not _aggroed and health.current < before and not health.is_dead():
		($Aggro as Aggro).set_deferred(&"monitoring", false)
		_on_aggroed(hit.dealer)


func _physics_process(delta: float) -> void:
	_haste_mark.visible = _movement != null and _movement.is_hastened() and not _lost_mark.visible
	if _aggroed:
		_choose_target(delta)
	_hold_guard(delta)
	if _going_on:
		_go_on(delta)
		return
	_lose_or_find_target(delta)
	if _recovery_left > 0.0:
		_recover(maxf(0.0, _recovery_left - delta))
	_slid = _slide(delta)
	if _slid:
		_end_wind_up()
		_chase.lose_path() # knocked off its path
		return
	if _wind_up and _wind_up.is_active():
		_stand(_wind_up.aim, _wind_up_pose())
		if _wind_up.advance(delta):
			_activate(_wind_up.aim)
		return
	if _recovery_left > 0.0:
		_stand(_guard.held if _guard else Vector3.ZERO, _pose_or_idle(_uses[_skill].recovery_pose))
		return
	if _lost_left > 0.0:
		_look_around(delta)
		return
	# A dead player keeps the Enemy's Aggro, but it stops chasing until the Level restarts.
	var target_alive := _target != null and not (_target is Character and (_target as Character).health.is_dead())
	var next := _skill_to_start() if target_alive else null
	if next:
		_start(next, _flat(_target.global_position - global_position))
		return
	_chase.max_speed = _movement.top_speed() # avoidance never speeds an Enemy past its own top speed
	var direction := _chase.direction(global_position, _target.global_position if target_alive else Vector3.INF)
	var next_velocity := _movement.next_velocity(velocity, direction, delta)
	# Avoidance may bend the velocity around other Enemies and hands the result back through
	# velocity_computed later this frame. With avoidance off the agent never answers.
	if _chase.avoidance_enabled:
		_chase.velocity = next_velocity
	else:
		_on_velocity_computed(next_velocity)


# Goes for the nearest living Character of the player's Faction above the ground: the player's, or its
# Ally, which counts as nearest to one within its Draw radius. With none there, it keeps the target it
# has, or loses one that is underground. One it chased that is up again it leaves alone for FIND_TIME,
# whomever it went for meanwhile.
func _choose_target(delta: float) -> void:
	if _target_is_underground():
		_hidden = _target
	if is_instance_valid(_hidden) and _hidden.is_underground:
		_hidden_left = FIND_TIME
	else:
		_hidden_left = maxf(0.0, _hidden_left - delta)
	var best := INF
	var nearest: Character = null
	var hidden: Character = null
	for node in get_tree().get_nodes_in_group(Faction.group(Faction.Id.PLAYER)):
		var other := node as Character
		if other.health.is_dead():
			continue
		if other.is_underground or (other == _hidden and other != _target and _hidden_left > 0.0):
			hidden = other
			continue
		var away := _flat(other.global_position - global_position).length()
		if other is Ally and away <= (other as Ally).draw_radius:
			away = -SWITCH_DISTANCE # nearer than any other, even the one it chases
		elif other == _target:
			away -= SWITCH_DISTANCE
		if away < best:
			best = away
			nearest = other
	if nearest:
		_target = nearest
	elif _target == null: # its Ally is gone, and the player is underground
		_target = hidden


# Loses its target while that is underground, and finds it again FIND_TIME after it is up.
func _lose_or_find_target(delta: float) -> void:
	if _target_is_underground():
		if _lost_left <= 0.0:
			_look = _flat(_target.global_position - global_position)
			_look_left = LOOK_TIME
			_chase.lose_path()
		_lost_left = FIND_TIME
	else:
		_lost_left = maxf(0.0, _lost_left - delta)
	_lost_mark.visible = _lost_left > 0.0


# A target freed since reads as null, but `is` on it is an error.
func _target_is_underground() -> bool:
	return _target != null and _target is Character and (_target as Character).is_underground


# Stands and looks one way, then the other.
func _look_around(delta: float) -> void:
	_look_left -= delta
	if _look_left <= 0.0:
		_look = -_look
		_look_left = LOOK_TIME
	_stand(_look)


# The first of its Skills it can start on its target, or null: its Cooldown has run out, the target's
# centre is within its Range of the Enemy's own on the ground, but not on it (an Aim needs a direction),
# and its SkillUse, if it has one, allows it.
func _skill_to_start() -> Skill:
	var to_target := _flat(_target.global_position - global_position)
	if to_target.is_zero_approx():
		return null
	for skill in _own:
		# shortcut: the Range as written, not the Snapshot's; change when an Enemy's Modifiers can change Range
		if not skill.is_ready() or to_target.length() > skill.range:
			continue
		if skill not in _uses or _uses[skill].allows(self, to_target):
			return skill
	return null


# Starts the Wind-up of `skill` along `aim`, or activates it at once with one of no length.
func _start(skill: Skill, aim: Vector3) -> void:
	_skill = skill
	var use: SkillUse = _uses.get(skill)
	var seconds := _wind_up.seconds if _wind_up else 0.0
	if use and use.wind_up >= 0.0:
		seconds = use.wind_up
	if _wind_up == null or seconds <= 0.0:
		_stand(aim)
		_activate(aim)
		return
	_wind_up.start(aim, seconds)
	_stand(aim, _wind_up_pose())
	skill.show_wind_up(aim, seconds, activation_modifiers())
	var sound := use.wind_up_sound if use and use.wind_up_sound else _wind_up.sound
	if not title.is_empty():
		_warning = sound
	Sounds.play(sound)
	if use == null:
		return
	if use.takes_turns:
		add_to_group(SkillUse.TURN)
	match use.shows:
		SkillUse.Shows.LANE:
			_mark.show_lane(aim, GroundMark.free_length(get_world_3d(), global_position, aim, skill.range), use.width, seconds)
		SkillUse.Shows.SPOT:
			_mark.show_circle(aim.limit_length(skill.range), use.width, seconds)
		SkillUse.Shows.AROUND:
			_mark.show_circle(Vector3.ZERO, use.width, seconds)


# Activates its Skill along `aim`. One that goes on moves it from the next physics frame.
func _activate(aim: Vector3) -> void:
	_clear_mark()
	if not _skill.try_activate(aim, activation_modifiers()):
		_skill.hide_wind_up() # refused: nothing swings, so nothing stays on the ground
		return
	if health.is_dead(): # the Skill was its end
		return
	_going_on = _skill in _uses
	if _guard and not title.is_empty():
		_guard.is_up = _going_on and _skill in _guard.during
	if not _going_on or _uses[_skill].running_pose == &"strike": # else it shows that one at once
		_strike()


# Lets its Skill go on for `delta` seconds. Once that is done, its Recovery starts.
func _go_on(delta: float) -> void:
	_chase.velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	if _skill.go_on(delta):
		_standee.play(_pose_or_idle(_uses[_skill].running_pose))
		return
	_going_on = false
	_recover(_uses[_skill].recovery)
	_chase.lose_path()
	if _recovery_left <= 0.0:
		_standee.play(&"idle")


func _recover(seconds: float) -> void:
	_recovery_left = seconds
	if not title.is_empty():
		if _guard:
			_guard.is_up = false
		_mark.show_recovery(recovery_fraction())


func _exit_tree() -> void:
	_stop_warning()


func _stop_warning() -> void:
	if _warning:
		Sounds.stop(_warning)
		_warning = null


func _clear_mark() -> void:
	_stop_warning()
	if is_in_group(SkillUse.TURN):
		remove_from_group(SkillUse.TURN)
	if _mark:
		_mark.hide()


# Holds its Guard toward its target, and lets it drop while it winds up, recovers or slides.
func _hold_guard(delta: float) -> void:
	if _guard == null:
		return
	if _target:
		_guard.turn(_target.global_position - global_position, delta)
	if not _guard.during.is_empty():
		_guard.is_up = _going_on and _skill in _guard.during
		return
	var busy := _recovery_left > 0.0 or (_wind_up and _wind_up.is_active()) or (_stagger and _stagger.is_active())
	_guard.is_up = not (_going_on or busy)


func _pose_or_idle(pose: StringName) -> StringName:
	return pose if _standee.frames.has_animation(pose) else &"idle"


func _wind_up_pose() -> StringName:
	return _pose_or_idle(_uses[_skill].wind_up_pose if _skill in _uses else &"wind_up")


# The part of `vector` along the ground.
static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


# Shows the print of its Skill landing, for an Enemy kind whose Standee has a `strike`.
func _strike() -> void:
	if _standee.frames.has_animation(&"strike"):
		_standee.play(&"idle")
		_standee.release(&"strike")


# Stands still in `pose`, facing `aim`, as it does through a Wind-up and on the frame it starts its Skill.
func _stand(aim: Vector3, pose := &"idle") -> void:
	velocity = Vector3.ZERO
	# Avoidance answers every frame with the last velocity it was given: give it this one, so the
	# other Enemies steer around one standing, and _on_velocity_computed() leaves the answer be.
	_chase.velocity = Vector3.ZERO
	_standee.play(pose)
	if not aim.is_zero_approx():
		_standee.face(aim)


# Ends a Wind-up, if one is running, with nothing activated and nothing left on the ground.
func _end_wind_up() -> void:
	if _wind_up and _wind_up.is_active():
		_wind_up.cancel()
		_skill.hide_wind_up()
		_clear_mark()


## Staggered, it slides with the knockback and doesn't chase: it skips the navigation agent.
## Says whether it is staggered. A frame the world is frozen in moves nothing, and the slide
## ends at rest.
func _slide(delta: float) -> bool:
	if _stagger == null or not _stagger.is_active():
		return false
	# Standing, as avoidance sees it (see _stand()), so its answer doesn't walk the Enemy on.
	_chase.velocity = Vector3.ZERO
	if _recovery_left <= 0.0:
		_standee.play(&"idle") # not the Wind-up or the walk it was knocked out of
	velocity = _stagger.next_velocity(delta)
	if delta > 0.0: # not in a frozen frame, where move_and_slide() would only push it out of what presses on it
		move_and_slide()
	if not _stagger.is_active():
		velocity = Vector3.ZERO
	return true


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	if _lost_left > 0.0 or _going_on or _recovery_left > 0.0 or (_wind_up and _wind_up.is_active()):
		return # it stands through a Wind-up, and while it looks around, however avoidance would push it
	if _slid:
		return # only the knockback moves it, also with a pack pressing in from behind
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


## At 0 Health it dies as every Character does (see Character._die()), any Wind-up ends with nothing
## activated, and other Enemies no longer steer around it. Gone once the sink ends.
func _die() -> void:
	super()
	_lost_left = 0.0
	_lost_mark.hide()
	_haste_mark.hide()
	_end_wind_up()
	if _recovery_left > 0.0:
		_recover(0.0)
	if _going_on:
		_going_on = false
		_skill.cut_short()
	if _guard:
		_guard.is_up = false
	_chase.avoidance_enabled = false
	if drops and drops.is_sure():
		_drop_anyway.call_deferred()


# What it surely leaves, it leaves even if no Hit of the player's killed it, as when another Enemy's did.
func _drop_anyway() -> void:
	if not is_inside_tree(): # its Level went in the same step
		return
	for other in get_tree().get_nodes_in_group(Faction.group(Faction.Id.PLAYER)):
		if other is Player:
			(other as Player).drops.leave(self)


## Restored as every Character is, and other Enemies steer around it again.
func _restore() -> void:
	super()
	_chase.avoidance_enabled = true
