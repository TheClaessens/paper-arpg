@tool
class_name CarrotRain
extends Skill
## Carrot Rain: carrots fall out of the sky on a spot, each a Hit of its own on whoever is near where it
## lands. With a Super carrot, once a Node lets it use them, more of them fall over a wider area. The Rain
## falls on by itself, reading this activation's Snapshot.

## The names of its own numbers, as Modifiers and Snapshots know them.
const RAIN_RADIUS := &"Rain radius"
const CARROTS := &"Carrots"
const HIT_RADIUS := &"Hit radius"

## How far from the spot carrots land, in world units.
@export var rain_radius := 1.5
## How many carrots fall.
@export var carrots := 6.0
## How far from where it lands each carrot hits, in world units.
@export var hit_radius := 0.9
## The Rain it lets fall.
@export var rain: PackedScene
## The one of an activation that spent a Super carrot.
@export var super_rain: PackedScene
## How each carrot's Hit shows.
@export var carrot_feedback: HitFeedback


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all.merge({RAIN_RADIUS: rain_radius, CARROTS: carrots, HIT_RADIUS: hit_radius})
	return all


func spot_radius() -> float:
	return activation_snapshot(character.activation_modifiers()).number(RAIN_RADIUS)


## The aim, no farther than `reach`, or the floor nearest to it when that is in a wall or off the floor.
func spot_for(aim: Vector3, reach: float) -> Vector3:
	var from := character.global_position
	return LandingSpot.nearest_open_ground(character.get_world_3d(), from + super(aim, reach)) - from


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	var spot := character.global_position + spot_for(aim, snapshot.number(RANGE))
	var falling: Rain = (super_rain if super_carrot in snapshot.applied else rain).instantiate()
	falling.hit = _hit(snapshot, false, carrot_feedback)
	falling.last_hit = _hit(snapshot, true, carrot_feedback)
	_add_to_world(falling)
	falling.global_position = spot
