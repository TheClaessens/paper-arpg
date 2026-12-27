@tool
class_name Leap
extends Skill
## The Heron's leap away: up, over everything, and down on the floor farthest from whom it leaps from. Nothing
## can hit it in the air.

## How far it leaps, how long that takes, in seconds, and how high it goes.
@export var distance := 5.0
@export var lasts := 0.7
@export var height := 1.6
## Played only when it lands, never when the leap is cut short.
@export var landing_sound: AudioStream

var _from: Vector3
var _to: Vector3
var _elapsed := 0.0


func _activate(_made: Snapshot, aim: Vector3) -> void:
	_from = character.global_position
	_to = _farthest_from(_from + Vector3(aim.x, 0.0, aim.z))
	_elapsed = 0.0
	character.go_underground() # to every rule it is as good as underground: off all layers


func go_on(delta: float) -> bool:
	_elapsed += delta
	var gone := minf(1.0, _elapsed / lasts)
	character.global_position = _from.lerp(_to, gone)
	character.standee.face(_to - _from)
	character.standee.pose(height * 4.0 * gone * (1.0 - gone), 0.0)
	if gone < 1.0:
		return true
	character.come_up()
	Sounds.play(landing_sound)
	return false


func _farthest_from(whom: Vector3) -> Vector3:
	var best := _from
	for i in 16:
		var spot := _from + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0) * distance
		if LandingSpot.on_floor(get_world_3d(), spot) and spot.distance_to(whom) > best.distance_to(whom):
			best = spot
	return best
