class_name LeapAnimation
extends Node3D
## Leap's animation: the Character is already on its Landing spot (it lands at once), and its
## Standee's card arcs there from where it left, high over the ground with its Blob shadow
## underneath, and comes down onto the spot. At coming down the card squashes and came_down is
## emitted, and Leap lands its Burst there. Then it frees itself. Leap finishes the one before when
## it plays a new one, so no coming down is lost. Taken out of the tree mid-fall, it puts the card
## down.

## The card is down: Leap bursts now.
signal came_down

## How long the card takes to come down, in seconds.
@export var fall_time := 0.2
## How high the card goes at the top of its arc, in world units.
@export var height := 1.3
## How much the card squashes as it comes down (0.3 is 30%).
@export var land_squash := 0.35

var _elapsed := 0.0
var _from := Vector3.ZERO # where the card left, as an offset from the Landing spot
var _standee: Standee


## Plays the leap of the Character whose Standee is `standee` from `from` to `to`, its Landing spot.
func play(from: Vector3, to: Vector3, standee: Standee) -> void:
	global_position = to
	_standee = standee
	_from = Vector3(from.x - to.x, 0.0, from.z - to.z)
	_show()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= fall_time:
		finish()
		return
	_show()


## Puts the card down at once and emits came_down, then frees itself.
func finish() -> void:
	if is_instance_valid(_standee):
		_standee.card_offset = Vector3.ZERO
		_standee.squash(land_squash)
	_standee = null # done with it: a leap played after this one sets the card by the time this one leaves
	came_down.emit()
	queue_free()


# Taken out of the tree mid-fall, as a Level change does (see Game.change_level()), it never
# finishes: the card would stay where the arc had it. Once finished, it has no Standee.
func _exit_tree() -> void:
	if is_instance_valid(_standee):
		_standee.card_offset = Vector3.ZERO


# The card along its arc `_elapsed` in: across to the spot, up and down a parabola that is past its
# top at the start, so it falls fastest as it lands.
func _show() -> void:
	if not is_instance_valid(_standee):
		return
	var t := minf(_elapsed / fall_time, 1.0)
	var across := _from * (1.0 - t)
	var up := height * (1.0 - t * t) # from the top, falling faster and faster
	_standee.card_offset = across + Vector3.UP * up * minf(1.0, 4.0 * t + 0.5) # leaves the ground in the first frames
