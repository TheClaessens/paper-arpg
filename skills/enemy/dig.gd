@tool
class_name Dig
extends Skill
## The digger's way: it goes under, follows whom it is after below everything in the way, lies still, and
## comes up there in a Burst. The ridge it leaves shows where it is, and a circle where it comes up.

enum Phase { NONE, DOWN, FOLLOW, STILL, UP }

## How far under it goes, in world units, and how far apart it leaves its mounds.
const DEEP := 1.4
const APART := 0.4

## How long going under takes, how long it follows at most, how long it lies still and how long coming up
## takes, in seconds.
@export var down_time := 0.35
@export var follow_time := 1.6
@export var still_time := 0.6
@export var up_time := 0.25
## How fast it follows, in world units per second.
@export var speed := 4.6
## What it leaves in the world: see DugEarth.
@export var hole: PackedScene
@export var mound: PackedScene
## The Sound of it coming up, or null for none.
@export var up_sound: AudioStream

var _phase := Phase.NONE
var _elapsed := 0.0
var _burst: Hit
var _last_mound: Vector3
var _bar_shown := false
var _mark: GroundMark # null in the editor


func _ready() -> void:
	if not Engine.is_editor_hint():
		_mark = GroundMark.new()
		add_child(_mark)


func _activate(made: Snapshot, _aim: Vector3) -> void:
	_burst = _hit(made, false)
	character.go_underground()
	_bar_shown = character.health_bar != null and character.health_bar.visible
	if _bar_shown:
		character.health_bar.hide()
	_leave(hole)
	_last_mound = character.global_position
	_start(Phase.DOWN)


func go_on(delta: float) -> bool:
	_elapsed += delta
	match _phase:
		Phase.DOWN:
			character.standee.pose(-DEEP * minf(1.0, _elapsed / down_time), 0.0)
			if _elapsed >= down_time:
				character.standee.hide()
				_start(Phase.FOLLOW)
		Phase.FOLLOW:
			if _follow(delta) or _elapsed >= follow_time:
				character.global_position = LandingSpot.nearest_open_ground(get_world_3d(), character.global_position)
				_mark.show_circle(Vector3.ZERO, _burst.snapshot.number(BURST_RADIUS), still_time)
				_start(Phase.STILL)
		Phase.STILL:
			if _elapsed >= still_time:
				_come_up()
		Phase.UP:
			character.standee.pose(-DEEP * (1.0 - minf(1.0, _elapsed / up_time)), 0.0)
			if _elapsed >= up_time:
				character.standee.end_pose()
				_phase = Phase.NONE
				return false
	return true


func cut_short() -> void:
	_mark.hide()
	character.standee.show()
	character.standee.end_pose()
	_phase = Phase.NONE


# Goes toward whom it is after for `delta` seconds, and says whether it is there. One underground too it
# has lost: it stops where it is.
func _follow(delta: float) -> bool:
	var quarry := (character as Enemy).quarry()
	if quarry == null or quarry.is_underground:
		return true
	var here := character.global_position
	var there := Vector3(quarry.global_position.x, here.y, quarry.global_position.z)
	character.global_position = here.move_toward(there, speed * delta)
	if _last_mound.distance_to(character.global_position) >= APART:
		_last_mound = character.global_position
		if LandingSpot.on_open_ground(get_world_3d(), _last_mound):
			_leave(mound)
	return character.global_position.distance_to(there) < 0.1


func _come_up() -> void:
	_mark.hide()
	character.come_up()
	character.standee.show()
	if _bar_shown:
		character.health_bar.show()
	_leave(hole)
	Sounds.play(up_sound)
	Burst.land(_burst, character, character.global_position, Vector3.BACK)
	_start(Phase.UP)


func _start(phase: Phase) -> void:
	_phase = phase
	_elapsed = 0.0


func _leave(earth: PackedScene) -> void:
	var left: Node3D = earth.instantiate()
	_add_to_world(left)
	left.global_position = character.global_position
