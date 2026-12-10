@tool
class_name Leap
extends Skill
## Leap: puts its Character on the Landing spot (see LandingSpot) of the spot it is aimed at, no
## farther than its Range, at once, and bursts there (see Burst) as its Standee comes down onto it
## (see LeapAnimation). Its departure Triggers fire where its Character stood, at once; its landing
## Triggers give as its Standee comes down, but don't burst: its own Burst is the one at its
## landing, as a Skill bursts once at one place.

const AnimationScene := preload("res://skills/leap/leap_animation.tscn")

var _animation: LeapAnimation # the last one played, until it frees itself


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	if is_instance_valid(_animation):
		_animation.finish() # the leap before comes down first, on its own Landing spot
	var from := character.global_position
	var along := Vector3(aim.x, 0.0, aim.z).normalized()
	character.global_position = from + spot_for(aim, snapshot.number(RANGE))
	var hit := _hit(snapshot) # one activation, one Hit, landed by each of its Bursts
	Trigger.fire(Trigger.When.DEPARTURE, hit, character, from, along)
	_animation = AnimationScene.instantiate()
	_add_to_world(_animation)
	_animation.came_down.connect(_land.bind(hit, character.global_position, along))
	_animation.play(from, character.global_position, character.standee)


## Where a leap aimed at `aim` lands, as an offset on the ground from its Character: the Landing
## spot of the aimed spot, brought within `reach`.
func spot_for(aim: Vector3, reach: float) -> Vector3:
	var from := character.global_position
	var landing := LandingSpot.find(from, from + super.spot_for(aim, reach), get_world_3d())
	return Vector3(landing.x - from.x, 0.0, landing.z - from.z)


## How wide its landing Burst is, to show it while aiming.
func spot_radius(modifiers: Array[Modifier]) -> float:
	return number(BURST_RADIUS, modifiers)


# As its Standee comes down: its Burst, in its Skill colour, on its Landing spot `spot`, even if
# its Character has walked on since, then what its landing Triggers give.
func _land(hit: Hit, spot: Vector3, along: Vector3) -> void:
	if not is_instance_valid(character) or character.health.is_dead():
		return
	Burst.land(hit, character, spot, along, [], colour())
	Trigger.give_all(hit.snapshot.triggers(Trigger.When.LANDING), character)
