@tool
class_name Burrow
extends Skill
## Burrow: its Character dives into the ground, tunnels to the Landing spot (see LandingSpot) and pops
## up there. It is underground (see Character.go_underground()) through all three phases, so nothing
## hits it and it does nothing else. How long it tunnels goes with how far: tunnel_time for its whole
## Range. It moves its Character and poses its Standee itself, on each physics frame, and shows the
## earth it digs: a hole at each end, a mound that goes along with it and the ridge behind that.
## With its Node for it, popping up near a left-behind carrot sets that off (see LeftBehindCarrot.go_off()),
## and an aim near one snaps to it.
## Whatever brings its Character up early, such as death or a Level change, ends it there.

## What it is doing now.
enum Phase { NONE, DIG, TUNNEL, POP }

## How high the hop before the dive goes, and how deep the dive ends, in world units.
const HOP := 0.35
const DEEP := 1.55
## How much of the dive is the hop.
const HOP_SHARE := 0.35
## How far the Standee turns over in the dive, in radians.
const DIVE_TURN := 2.5
## How high it shoots out of the ground, in world units.
const POP_HEIGHT := 0.6
## How far it rocks as it shoots out, in radians.
const POP_TURN := 0.22

## How far from the middle of a hole the ridge begins and ends, in world units: its rim.
const RIM := 0.45

## How near a left-behind carrot it must come up to set it off, and how near an aim snaps to one, in
## world units.
const NEAR_CARROT := 1.5

## How long it takes to dig in, in seconds.
@export var dig_time := 0.2
## How long it tunnels when it goes its whole Range, in seconds.
@export var tunnel_time := 0.3
## How long it takes to pop up, in seconds.
@export var pop_time := 0.3
## How far below the ground the Standee's foot is while it tunnels: its ears stay out.
@export var tunnel_depth := 0.6
## How far apart the mounds of the ridge are, in world units.
@export var ridge_step := 0.26
## The hole at each end.
@export var hole: PackedScene
## One mound of the ridge.
@export var mound: PackedScene
## How the Hit of a carrot it sets off shows.
@export var carrot_feedback: HitFeedback

var _phase := Phase.NONE
var _elapsed := 0.0 # in this phase
var _from: Vector3
var _to: Vector3
var _tunnels_for := 0.0
var _made: Snapshot # this activation's
var _ridge_end: Vector3 # where the last mound of the ridge was left

@onready var _head: Node3D = $Head # the mound that goes along with it


## Digs in here, toward the Landing spot of `aim`.
func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	_made = snapshot
	var reach := snapshot.number(RANGE)
	_from = character.global_position
	_to = _from + spot_for(aim, reach)
	_tunnels_for = tunnel_time * _from.distance_to(_to) / reach if reach > 0.0 else 0.0
	character.go_underground()
	character.came_up.connect(_stop, CONNECT_ONE_SHOT)
	_leave(hole, _from)
	_ridge_end = _from
	DugEarth.face_camera(_head)
	_start(Phase.DIG)


## The Landing spot of `aim`, no farther than `reach`: where it pops up. If it would set off a carrot
## there, the Landing spot of that carrot instead.
func spot_for(aim: Vector3, reach: float) -> Vector3:
	var from := character.global_position
	var spot := LandingSpot.find(from, from + super(aim, reach), character.get_world_3d()) - from
	var carrot := _carrot_near(from + spot) if _sets_off_carrots() else null
	if carrot == null:
		return spot
	var snapped := LandingSpot.find(from, from + super(carrot.global_position - from, reach), character.get_world_3d()) - from
	# An Enemy or a wall can hold it off the carrot: then the spot aimed at is as good.
	return snapped if _carrot_near(from + snapped) == carrot else spot


## The carrot popping up for `aim` would set off, or null.
func target_for(aim: Vector3) -> Node3D:
	if not _sets_off_carrots():
		return null
	return _carrot_near(character.global_position + spot_for(aim, number(RANGE, character.activation_modifiers())))


## Whether popping up at a carrot sets it off now: a Modifier's Trigger says so, its Node's.
func _sets_off_carrots() -> bool:
	return not snapshot(character.activation_modifiers()).triggers(Trigger.When.CARROT_SET_OFF).is_empty()


## The left-behind carrot nearest `spot` of those in sight of it and no farther than NEAR_CARROT, or null.
func _carrot_near(spot: Vector3) -> LeftBehindCarrot:
	var carrots: Array[LeftBehindCarrot] = []
	var positions: Array[Vector3] = []
	for carrot: LeftBehindCarrot in get_tree().get_nodes_in_group(LeftBehindCarrot.GROUP):
		if not carrot.used_up and Hurtbox.sees(get_world_3d(), spot, carrot.global_position):
			carrots.append(carrot)
			positions.append(carrot.global_position)
	var nearest := Hurtbox.nearest_to(spot, positions, NEAR_CARROT)
	return carrots[nearest] if nearest >= 0 else null


func _physics_process(delta: float) -> void:
	if _phase == Phase.NONE:
		return
	_elapsed += delta
	if _phase == Phase.DIG and _elapsed >= dig_time:
		_start(Phase.TUNNEL, _elapsed - dig_time)
	if _phase == Phase.TUNNEL and _elapsed >= _tunnels_for:
		_pop_up(_elapsed - _tunnels_for)
	if _phase == Phase.POP and _elapsed >= pop_time:
		character.come_up() # which stops it
		return
	_show()


func _start(phase: Phase, elapsed := 0.0) -> void:
	_phase = phase
	_elapsed = elapsed


## It has reached the Landing spot, and starts to come out there.
func _pop_up(elapsed: float) -> void:
	character.global_position = _to
	character.standee.show()
	_head.hide()
	_leave(hole, _to)
	_start(Phase.POP, elapsed)
	if not _made.triggers(Trigger.When.CARROT_SET_OFF).is_empty():
		var carrot := _carrot_near(_to)
		if carrot:
			carrot.go_off(_hit(_made, true, carrot_feedback))


## Its Character is up, however that came about.
func _stop() -> void:
	_phase = Phase.NONE
	character.standee.show()
	_head.hide()


## Puts the Character and its Standee where this phase has them by now.
func _show() -> void:
	match _phase:
		Phase.DIG:
			var dug := _elapsed / dig_time
			var height := HOP * sin(minf(dug / HOP_SHARE, 1.0) * PI / 2.0)
			if dug > HOP_SHARE:
				height -= (HOP + DEEP) * pow((dug - HOP_SHARE) / (1.0 - HOP_SHARE), 1.6)
			character.standee.pose(height, DIVE_TURN * minf(1.0, dug * 1.3))
		Phase.TUNNEL:
			character.global_position = _from.lerp(_to, _elapsed / _tunnels_for)
			_show_tunnelling()
		Phase.POP:
			var popped := _elapsed / pop_time
			var height := lerpf(-DEEP, POP_HEIGHT, sin(popped * PI)) if popped < 0.5 else POP_HEIGHT * (1.0 - pow(popped * 2.0 - 1.0, 2.0))
			character.standee.pose(height, POP_TURN * sin(popped * TAU))


## The ears and the mound under them, and the ridge behind, where there is ground to break: nothing
## shows under a wall or over the void.
func _show_tunnelling() -> void:
	var at := character.global_position
	var breaks_ground := LandingSpot.on_open_ground(character.get_world_3d(), at)
	_head.visible = breaks_ground
	character.standee.visible = breaks_ground # over the void there is no ground to hide it
	character.standee.pose(-tunnel_depth, 0.0)
	var way := (_to - _from).normalized()
	while _ridge_end.distance_to(at) >= ridge_step: # several in one frame: it is fast
		_ridge_end += way * ridge_step
		if minf(_ridge_end.distance_to(_from), _ridge_end.distance_to(_to)) >= RIM \
				and LandingSpot.on_open_ground(character.get_world_3d(), _ridge_end):
			_leave(mound, _ridge_end)


## Leaves one `earth`, a hole or a mound, in the world at `at`.
func _leave(earth: PackedScene, at: Vector3) -> void:
	var left: Node3D = earth.instantiate()
	_add_to_world(left)
	left.global_position = at
