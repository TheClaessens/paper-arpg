@tool
class_name CarrotRain
extends Skill
## Carrot Rain: carrots fall out of the sky on a spot, each a Hit of its own on whoever is near where it
## lands. With a Super carrot, once a Node lets it use them, more of them fall over a wider area. With its
## other Nodes some of them stay to be picked up, or they fall as giant ones that each hit the whole area.
## Deeper in its tree, the Rain follows the nearest Enemy, and each carrot leaves a Crater that slows.
## The Rain falls on by itself, reading this activation's Snapshot.

## The names of its own numbers, as Modifiers and Snapshots know them.
const RAIN_RADIUS := &"Rain radius"
const CARROTS := &"Carrots"
const HIT_RADIUS := &"Hit radius"
const CARROTS_IN_ONE := &"Carrots in one"
const CARROTS_THAT_STAY := &"Carrots that stay"
const FOLLOW_SPEED := &"Follow speed"
const CRATER_DURATION := &"Crater duration"
const CRATER_SLOW := &"Crater Slow"

## How far from the spot carrots land, in world units.
@export var rain_radius := 1.5
## How many carrots fall.
@export var carrots := 6.0
## How far from where it lands each carrot hits, in world units.
@export var hit_radius := 0.9
## How many carrots fall as one: 1, or a giant one for each so many with the Node for it.
@export var carrots_in_one := 1.0
## How many left-behind carrots it leaves: 0, as none stay without the Node for it.
@export var carrots_that_stay := 0.0
## How fast the Rain follows the nearest Enemy, in world units a second: 0, as it stays without the Node
## for it.
@export var follow_speed := 0.0
## How long the ground stays broken where a carrot lands, in seconds, and how much of their walking speed it
## takes from the Enemies on it, in percent: 0, as it leaves no Crater without the Node for it.
@export var crater_duration := 0.0
@export var crater_slow := 0.0
## The Rain it lets fall.
@export var rain: PackedScene
## The one of an activation that spent a Super carrot.
@export var super_rain: PackedScene
## The one of giant carrots.
@export var giant_rain: PackedScene
## How each carrot's Hit shows.
@export var carrot_feedback: HitFeedback


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all.merge({RAIN_RADIUS: rain_radius, CARROTS: carrots, HIT_RADIUS: hit_radius,
			CARROTS_IN_ONE: carrots_in_one, CARROTS_THAT_STAY: carrots_that_stay,
			FOLLOW_SPEED: follow_speed, CRATER_DURATION: crater_duration, CRATER_SLOW: crater_slow})
	return all


func spot_radius() -> float:
	return activation_snapshot(character.activation_modifiers()).number(RAIN_RADIUS)


## The aim, no farther than `reach`, or the floor nearest to it when that is in a wall or off the floor.
func spot_for(aim: Vector3, reach: float) -> Vector3:
	var from := character.global_position
	return LandingSpot.nearest_open_ground(character.get_world_3d(), from + super(aim, reach)) - from


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	var spot := character.global_position + spot_for(aim, snapshot.number(RANGE))
	var scene := super_rain if super_carrot in snapshot.applied else rain
	if snapshot.count(CARROTS_IN_ONE, 1) > 1:
		scene = giant_rain
	var falling: Rain = scene.instantiate()
	falling.hit = _hit(snapshot, false, carrot_feedback)
	falling.last_hit = _hit(snapshot, true, carrot_feedback)
	_add_to_world(falling)
	falling.global_position = spot
