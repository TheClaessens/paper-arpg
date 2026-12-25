class_name Ally
extends Character
## An Ally (see GLOSSARY.md): a Character of the player's Faction that fights along by itself, for the
## Character it is with. A Skill makes it: be_with() says whose it is and with which numbers, before it
## enters the tree. It comes up out of the ground, then goes for the nearest Enemy in sight and stays on
## that one until it is dead, or walks with its Character when there is none.
## Its attack is the first Skill under its Skills node, activated on the Enemy as soon as that is within
## Range and the Skill off Cooldown: what the attack does is that Skill's alone. With a WindUp node it
## leaps first, and the Skill activates as it lands. attack_with() gives it a throw instead.
## It loses all of its Health over `lasts` seconds, and Hits take more, so its Health is also the time it
## has left. Its leaves fall one by one as it goes. It dies as every Character does, and is then gone.
## Its kills count as its Character's.

## How far it sees an Enemy, and how far from its Character one may be, in world units.
const SIGHT := 7.0
const LEASH := 8.0
## How near its Character it walks up to, and how near its attack's Range it walks up to an Enemy.
const BESIDE := 1.2
const WITHIN_RANGE := 0.8
## How long it takes to come up out of the ground, in seconds, and how high it hops doing so.
const RISE_TIME := 0.35
const HOP := 0.35
## How many leaves it has: the wear map of its Standee says which is which.
const LEAVES := 5

## How long it lives when nothing hits it, in seconds.
@export var lasts := 10.0
## How deep in the ground it starts, in world units: as deep as it is tall.
@export var depth := 1.0
## How high it leaps in its Wind-up, in world units.
@export var leap := 0.0

## Its Draw radius (see GLOSSARY.md), in world units.
var draw_radius := 0.0

var _with: Character # whose it is
var _target: Hurtbox # the Enemy it is on, or null
var _rising := 0.0 # how long it has been coming up
var _strike: StringName = &"strike" # the print it shows as it attacks

@onready var _skill := skills[0]
@onready var _chase: Chase = $Chase
@onready var _wind_up: WindUp = get_node_or_null(^"WindUp") # null: attacks at once
@onready var _falling_leaf: CPUParticles3D = $FallingLeaf


## Makes `throw` its attack, in place of its scene's and any leap. Before be_with().
func attack_with(throw: Throw) -> void:
	skills[0].free()
	add_skill(throw)
	var leaps := get_node_or_null(^"WindUp")
	if leaps:
		leaps.free()
	_strike = &"throw"


## Makes it `character`'s, with the numbers an activation of `made` gives it. What `made`'s Triggers do where
## a projectile ends, its attack's does, if it throws one. Before it enters the tree.
func be_with(character: Character, made: Snapshot) -> void:
	_with = character
	faction = character.faction
	lasts = made.number(Sprout.LIFETIME)
	($Health as Health).max_health = made.number(Sprout.ALLY_HEALTH)
	var attack := skills[0]
	attack.damage = made.number(Skill.DAMAGE)
	attack.knockback = made.number(Skill.KNOCKBACK)
	attack.stagger = made.number(Skill.STAGGER)
	attack.burst_radius = made.number(Skill.BURST_RADIUS)
	draw_radius = made.number(Sprout.DRAW_RADIUS)
	modifiers = [_from_gear(made)]
	if attack is Throw:
		attack.range = made.number(Sprout.THROW_RANGE)
		var at_its_end := Modifier.new()
		at_its_end.triggers = made.triggers(Trigger.When.END)
		modifiers.append(at_its_end)


# What its Hits get from what its Character wears: the share of Health they take, the chance of a critical
# one, and the Burst of a kill.
static func _from_gear(made: Snapshot) -> Modifier:
	var worn := Modifier.new()
	for number: StringName in [Skill.HEALTH_SHARE, Skill.CRITICAL_CHANCE, Skill.CRITICAL_DAMAGE]:
		var change := NumberChange.new()
		change.number = number
		change.kind = NumberChange.Kind.FLAT
		change.amount = made.numbers.get(number, 0.0)
		worn.number_changes.append(change)
	worn.triggers = made.triggers(Trigger.When.KILL).filter(func(trigger: Trigger) -> bool: return trigger.burst)
	return worn


func _ready() -> void:
	super()
	sunk.connect(queue_free)
	killed.connect(func(victim: Character) -> void: _with.killed.emit(victim))
	_with.health.died.connect(wither)
	health.changed.connect(_show_leaves)
	go_underground()
	_standee.pose(-depth, 0.0)


func _physics_process(delta: float) -> void:
	if is_underground:
		_rise(delta)
		return
	health.damage(health.max_health * delta / lasts)
	if health.is_dead():
		return
	if _wind_up and _wind_up.is_active():
		_leap(delta)
		return
	if not _is_on(_target):
		_target = _nearest_enemy()
	if _target and _can_attack():
		_start_attack()
		return
	_walk(delta)


## Ends it here and now.
func wither() -> void:
	health.damage(health.current)


func _rise(delta: float) -> void:
	_rising += delta
	var risen := minf(1.0, _rising / RISE_TIME)
	var height := lerpf(-depth, HOP, sin(risen * PI)) if risen < 0.5 else HOP * (1.0 - pow(risen * 2.0 - 1.0, 2.0))
	_standee.pose(height, 0.0)
	if risen >= 1.0:
		come_up()


## Whether `enemy` is one to stay on: alive, and not too far from its Character.
## A Variant: a freed Hurtbox can't be passed as any Object, as the engine checks its class.
func _is_on(enemy: Variant) -> bool:
	if not is_instance_valid(enemy):
		return false
	var hurtbox := enemy as Hurtbox
	return hurtbox.collision_layer != 0 and _away(_with.global_position, hurtbox.global_position) <= LEASH


func _nearest_enemy() -> Hurtbox:
	var found: Array[Hurtbox] = []
	var positions: Array[Vector3] = []
	for hurtbox in Hurtbox.in_sight(get_world_3d(), global_position, SIGHT, Faction.hostile_mask(faction)):
		if _is_on(hurtbox):
			found.append(hurtbox)
			positions.append(hurtbox.global_position)
	var nearest := Hurtbox.nearest_to(global_position, positions, INF)
	return found[nearest] if nearest >= 0 else null


# Its target is within its attack's Range and not on the same spot (an Aim needs a direction), no wall
# is between them, and the Cooldown has run out.
func _can_attack() -> bool:
	var away := _away(global_position, _target.global_position)
	return _skill.is_ready() and away > 0.01 and away <= _skill.range \
			and Hurtbox.sees(get_world_3d(), global_position, _target.global_position)


func _start_attack() -> void:
	var aim := _to_target()
	velocity = Vector3.ZERO
	_standee.face(aim)
	if _wind_up:
		_wind_up.start(aim)
		_standee.play(&"leap")
	else:
		_attack(aim)


# Up and down again over the Wind-up. The attack lands as it does.
func _leap(delta: float) -> void:
	var lands := _wind_up.advance(delta)
	_standee.pose(leap * sin(PI * _wind_up.progress()), 0.0)
	if lands:
		_standee.end_pose()
		_attack(_wind_up.aim)


func _attack(aim: Vector3) -> void:
	_standee.play(&"idle")
	if _skill.try_activate(aim, activation_modifiers()):
		_standee.release(_strike)


## Walks up to its target, or to its Character. Around a corner from its target it walks on until it sees it.
func _walk(delta: float) -> void:
	if _target == null:
		_chase.reach_distance = BESIDE
		_chase.resume_distance = BESIDE * 1.4
	elif Hurtbox.sees(get_world_3d(), global_position, _target.global_position):
		_chase.reach_distance = _skill.range * WITHIN_RANGE
		_chase.resume_distance = _skill.range
	else:
		_chase.reach_distance = 0.0
		_chase.resume_distance = 0.0
	var to := _target.global_position if _target else _with.global_position
	velocity = _movement.next_velocity(velocity, _chase.direction(global_position, to), delta)
	if delta > 0.0: # not in a frozen frame
		move_and_slide()
	if velocity.is_zero_approx():
		_standee.play(&"idle")
		if _target:
			_standee.face(_to_target())
	else:
		_standee.play(&"walk")
		_standee.face(velocity)


## Shows the leaves it has left at `current` of `max_health`: one falls for each part of its Health gone.
func _show_leaves(current: float, max_health: float) -> void:
	var fallen := LEAVES - ceili(current / max_health * LEAVES)
	if fallen > _standee.wear:
		_falling_leaf.restart()
	_standee.wear = fallen


func _to_target() -> Vector3:
	var to := _target.global_position - global_position
	return Vector3(to.x, 0.0, to.z)


static func _away(from: Vector3, to: Vector3) -> float:
	return Vector2(to.x - from.x, to.z - from.z).length()


## Dies as every Character does, and stops a leap where it is.
func _die() -> void:
	super()
	if _wind_up:
		_wind_up.cancel()
	_standee.end_pose()
