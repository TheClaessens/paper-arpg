@tool
class_name Burrow
extends Skill
## Burrow: its Character dives into the ground, tunnels to the Landing spot (see LandingSpot) and pops
## up there. It is underground (see Character.go_underground()) through all three phases, so nothing
## hits it and it does nothing else. How long it tunnels goes with how far: tunnel_time for its whole
## Range. It moves its Character and poses its Standee itself, on each physics frame, and shows the
## earth it digs: a hole at each end, a mound that goes along with it and the ridge behind that.
## With its Node for it, it bursts where it pops up, which sets off the left-behind carrots there (see
## LeftBehindCarrot.burst_at()), and an aim near one snaps to it. With its other Node, it hits every
## Hurtbox within its Path width as it tunnels past, and pushes each to its own side of the path. Whatever
## brings its Character up early, such as death or a Level change, ends it there.
## Deeper in its tree, a Node lets it harvest the left-behind carrots it tunnels under, one leaves the first
## hole open for an Enemy to fall in (see Trapdoor), and one lets it burrow once more before its Cooldown.
## The Gear for it (Skill.COMES_BACK) lets it do that once more too, on top of the Node's.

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

## How near a left-behind carrot an aim must end to snap to it, in world units.
const NEAR_CARROT := 1.5

## The name of the Path width (see GLOSSARY.md) among the Skill's numbers.
const PATH_WIDTH := &"Path width"
## The names of its Nodes' other numbers, each 0 without its Node: how far from its path it harvests
## carrots, how long the first hole stays open and holds an Enemy, and how long it can burrow once more.
const HARVEST_WIDTH := &"Harvest width"
const TRAPDOOR_DURATION := &"Trapdoor duration"
const TRAPDOOR_HOLD := &"Trapdoor hold"
const SECOND_TUNNEL := &"Second tunnel"
## How long it can burrow once more with the Gear for it, in seconds.
const COMES_BACK_WITHIN := 2.5

## Its Path width, in world units: 0, as nobody is hit without the Node for it.
@export var path_width_number := 0.0
## Its Harvest width, in world units, and its three times, in seconds: 0 without the Nodes for them.
@export var harvest_width := 0.0
@export var trapdoor_duration := 0.0
@export var trapdoor_hold := 0.0
@export var second_tunnel := 0.0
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
## The first hole when it stays open: a scene whose root is a Trapdoor.
@export var trapdoor: PackedScene
## One mound of the ridge.
@export var mound: PackedScene
## The Sound of popping up. Its activation's (Skill.sound) is the dive.
@export var pop_sound: AudioStream
## How the Hit of popping up, and of each carrot that sets off, shows.
@export var carrot_feedback: HitFeedback
## What popping up shows as it bursts, as a carrot's (see LeftBehindCarrot.burst_look).
@export var burst_look: PackedScene
## The Sound of that burst.
@export var burst_sound: AudioStream
## How the Hit on whoever it tunnels past shows.
@export var path_feedback: HitFeedback

var _phase := Phase.NONE
var _elapsed := 0.0 # in this phase
var _from: Vector3
var _to: Vector3
var _tunnels_for := 0.0
var _made: Snapshot # this activation's
var _path_hit: Hit # on whoever it tunnels past, or null when nobody is hit
var _passed: Array[Hurtbox] = [] # that Hit has landed on these
var _passed_to: Vector3 # it has looked for Hurtboxes this far along its path
var _ridge_end: Vector3 # where the last mound of the ridge was left
var _harvest_hit: Hit # what the carrots it tunnels under burst with, or null when it collects them
var _more := 0 # how many times it can still burrow before its Cooldown
var _once_more_left := 0.0 # how long it can still burrow once more, in seconds
var _put_off := 0.0 # the Cooldown that starts once it did or can no more, in seconds; 0 when it has started

@onready var _head: Node3D = $Head # the mound that goes along with it


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all.merge({PATH_WIDTH: path_width_number, HARVEST_WIDTH: harvest_width, TRAPDOOR_DURATION: trapdoor_duration,
			TRAPDOOR_HOLD: trapdoor_hold, SECOND_TUNNEL: second_tunnel})
	return all


func path_width() -> float:
	return number(PATH_WIDTH, character.activation_modifiers())


## Digs in here, toward the Landing spot of `aim`.
func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	_made = snapshot
	var reach := snapshot.number(RANGE)
	_from = character.global_position
	_to = _from + spot_for(aim, reach)
	_tunnels_for = tunnel_time * _from.distance_to(_to) / reach if reach > 0.0 else 0.0
	character.go_underground()
	character.came_up.connect(_stop, CONNECT_ONE_SHOT)
	_leave_first_hole()
	_ridge_end = _from
	if _once_more_left > 0.0:
		_more -= 1
	else:
		_more = int(snapshot.number(SECOND_TUNNEL) > 0.0) + int(snapshot.comes_back())
	_put_off = snapshot.number(COOLDOWN) if _more > 0 else 0.0
	_once_more_left = 0.0
	_harvest_hit = _hit(_part_of(_made, false), false, carrot_feedback) if _made.triggers(Trigger.When.POP_UP) else null
	_path_hit = _hit(_part_of(_made, true), false, path_feedback) if snapshot.number(PATH_WIDTH) > 0.0 else null
	_passed.clear()
	_passed_to = _from
	DugEarth.face_camera(_head)
	_start(Phase.DIG)


## `made` as one of its two Hits reads it: the one on whoever it tunnels past if `on_path`, else the
## Burst's. Each leaves out the Modifiers of its Nodes that are only for the other, or with both Nodes
## each Hit would deal the Damage of both. Any other Modifier is for both.
func _part_of(made: Snapshot, on_path: bool) -> Snapshot:
	var entries: Array[Modifier] = made.applied.filter(func(modifier: Modifier) -> bool:
		var for_the_other := _is_for_burst(modifier) if on_path else _is_for_path(modifier)
		return not (for_the_other and tree_nodes().any(func(node: TreeNode) -> bool: return modifier in node.modifiers)))
	return Snapshot.of(tags, numbers(), entries)


## The numbers of each of its Hits that its Nodes give it, named "Path Damage" and "Burst Damage", in place
## of the plain ones.
func shown_numbers(more: Array[Modifier] = []) -> Dictionary[StringName, float]:
	var made := snapshot(more)
	var shown := made.numbers.duplicate()
	for number_name: StringName in [DAMAGE, KNOCKBACK, STAGGER]:
		shown.erase(number_name)
		if made.number(PATH_WIDTH) > 0.0:
			shown[StringName("Path %s" % number_name)] = _part_of(made, true).number(number_name)
		if made.triggers(Trigger.When.POP_UP):
			shown[StringName("Burst %s" % number_name)] = _part_of(made, false).number(number_name)
	return shown


static func _is_for_burst(modifier: Modifier) -> bool:
	return modifier.triggers.any(func(trigger: Trigger) -> bool: return trigger.when == Trigger.When.POP_UP)


static func _is_for_path(modifier: Modifier) -> bool:
	return modifier.number_changes.any(func(change: NumberChange) -> bool: return change.number == PATH_WIDTH)


## The Landing spot of `aim`, no farther than `reach`: where it pops up. If it would burst
## near a carrot there, the Landing spot of that carrot instead.
func spot_for(aim: Vector3, reach: float) -> Vector3:
	var from := character.global_position
	var spot := LandingSpot.find(from, from + super(aim, reach), character.get_world_3d()) - from
	var carrot := _carrot_near(from + spot) if _bursts() else null
	if carrot == null:
		return spot
	var snapped := LandingSpot.find(from, from + super(carrot.global_position - from, reach), character.get_world_3d()) - from
	# An Enemy or a wall can hold it off the carrot: then the spot aimed at is as good.
	return snapped if _carrot_near(from + snapped) == carrot else spot


## The carrot popping up for `aim` would come up at, or null.
func target_for(aim: Vector3) -> Node3D:
	if not _bursts():
		return null
	return _carrot_near(character.global_position + spot_for(aim, number(RANGE, character.activation_modifiers())))


## Whether popping up bursts now: a Modifier's Trigger says so, its Node's.
func _bursts() -> bool:
	return not snapshot(character.activation_modifiers()).triggers(Trigger.When.POP_UP).is_empty()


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
		_wait_for_once_more(delta)
		return
	_elapsed += delta
	if _phase == Phase.DIG and _elapsed >= dig_time:
		_start(Phase.TUNNEL, _elapsed - dig_time)
	if _phase == Phase.TUNNEL:
		var at := _from.lerp(_to, minf(1.0, _elapsed / _tunnels_for)) if _tunnels_for > 0.0 else _to
		_harvest(at)
		if _path_hit:
			_hit_past(at)
		_passed_to = at
	if _phase == Phase.TUNNEL and _elapsed >= _tunnels_for:
		_pop_up(_elapsed - _tunnels_for)
	if _phase == Phase.POP and _elapsed >= pop_time:
		character.come_up() # which stops it
		return
	_show()


func _start(phase: Phase, elapsed := 0.0) -> void:
	_phase = phase
	_elapsed = elapsed


## Hits whoever is within its Path width of the stretch from where it last looked to `at`, and in sight of
## it, each once in all, and pushes them straight to their side of the path.
func _hit_past(at: Vector3) -> void:
	var way := (_to - _from).normalized() if _to != _from else Vector3.RIGHT
	var right := way.cross(Vector3.UP)
	var pushes: Dictionary[Hurtbox, Vector3] = {}
	for hurtbox in Hurtbox.along(get_world_3d(), _passed_to, at, _path_hit.snapshot.number(PATH_WIDTH), _path_hit.mask):
		var body := hurtbox.global_position
		var nearest := Geometry3D.get_closest_point_to_segment(Vector3(body.x, _from.y, body.z), _passed_to, at)
		# A ray from inside a wall doesn't meet that wall, so there it sees nobody.
		var in_a_wall := LandingSpot.in_obstacle(get_world_3d().direct_space_state, nearest)
		if hurtbox in _passed or in_a_wall or not Hurtbox.sees(get_world_3d(), nearest, body):
			continue
		_passed.append(hurtbox)
		pushes[hurtbox] = right if (body - _from).dot(right) >= 0.0 else -right
	_path_hit.land(pushes)


## Takes every left-behind carrot within its Harvest width of the stretch from where it last looked to `at`:
## it picks them up, or sets them off when popping up bursts.
func _harvest(at: Vector3) -> void:
	var width := _made.number(HARVEST_WIDTH)
	if width <= 0.0:
		return
	for carrot: LeftBehindCarrot in get_tree().get_nodes_in_group(LeftBehindCarrot.GROUP):
		var nearest := Geometry3D.get_closest_point_to_segment(carrot.global_position, _passed_to, at)
		if carrot.used_up or carrot.global_position.distance_to(nearest) > width:
			continue
		if _harvest_hit:
			carrot.go_off(_harvest_hit, 0.0)
		elif character is Player:
			carrot.collect(character as Player)


## It has reached the Landing spot, and starts to come out there.
func _pop_up(elapsed: float) -> void:
	character.global_position = _to
	character.standee.show()
	_head.hide()
	_leave(hole, _to)
	Sounds.play(pop_sound)
	_start(Phase.POP, elapsed)
	if not _made.triggers(Trigger.When.POP_UP).is_empty():
		Sounds.play(burst_sound)
		LeftBehindCarrot.burst_at(_hit(_part_of(_made, false), true, carrot_feedback), character, _to, burst_look)


## Its Character is up, however that came about.
func _stop() -> void:
	_phase = Phase.NONE
	character.standee.show()
	_head.hide()
	if _put_off > 0.0 and not character.health.is_dead():
		_once_more_left = maxf(_made.number(SECOND_TUNNEL), COMES_BACK_WITHIN if _made.comes_back() else 0.0)
		cool_down(cooldown_left)


func make_ready() -> void:
	super()
	_put_off = 0.0
	_once_more_left = 0.0


## Counts down how long it can still burrow once more. When it no longer can, the Cooldown starts after all.
func _wait_for_once_more(delta: float) -> void:
	if _once_more_left <= 0.0:
		return
	_once_more_left -= delta
	if _once_more_left <= 0.0:
		start_cooldown(_put_off)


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


## Leaves the hole it digs in at, open as a Trapdoor with the Node for it.
func _leave_first_hole() -> void:
	if _made.number(TRAPDOOR_DURATION) <= 0.0:
		_leave(hole, _from)
		return
	var trap: Trapdoor = trapdoor.instantiate()
	trap.open_for = _made.number(TRAPDOOR_DURATION)
	trap.holds_for = _made.number(TRAPDOOR_HOLD)
	trap.mask = hostile_mask()
	trap.position = _from # before it enters the tree: it looks for an Enemy where it is
	_add_to_world(trap)


## Leaves one `earth`, a hole or a mound, in the world at `at`.
func _leave(earth: PackedScene, at: Vector3) -> void:
	var left: Node3D = earth.instantiate()
	_add_to_world(left)
	left.global_position = at
