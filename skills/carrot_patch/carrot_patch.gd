@tool
class_name CarrotPatch
extends Skill
## Carrot Patch: puts a Patch on the ground (see GLOSSARY.md), which slows the Enemies on it, more with a
## Super carrot. With its Nodes for it, carrots grow on it, and it holds each Enemy in place for a moment.
## One at a time: a new one ends the one before. The Patch lives on by itself, reading this
## activation's Snapshot.

## The names of its own numbers, as Modifiers and Snapshots know them.
const PATCH_RADIUS := &"Patch radius"
const PATCH_DURATION := &"Patch duration"
const SLOW := &"Slow"
const CARROTS_GROWN := &"Carrots grown"
const ROOT_TIME := &"Root time"

## How far the Patch reaches from its middle, in world units.
@export var patch_radius := 1.8
## How long the Patch lies there, in seconds.
@export var patch_duration := 8.0
## How much of their walking speed the Patch takes from the Enemies on it, in percent.
@export var slow := 50.0
## How many left-behind carrots grow on the Patch: 0, as none do without the Node for it.
@export var carrots_grown := 0.0
## How long the Patch holds each Enemy in place, in seconds: 0, as it holds none without the Node for it.
@export var root_time := 0.0
## The Patch it puts on the ground.
@export var patch: PackedScene
## The one an activation that spent a Super carrot puts there.
@export var super_patch: PackedScene

var _planted: Patch # the last one it put down, or freed since


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all.merge({PATCH_RADIUS: patch_radius, PATCH_DURATION: patch_duration, SLOW: slow, CARROTS_GROWN: carrots_grown, ROOT_TIME: root_time})
	return all


func spot_radius() -> float:
	return activation_snapshot(character.activation_modifiers()).number(PATCH_RADIUS)


## The aim, no farther than `reach`, or the floor nearest to it when that is in a wall or off the floor.
func spot_for(aim: Vector3, reach: float) -> Vector3:
	var from := character.global_position
	return LandingSpot.nearest_open_ground(character.get_world_3d(), from + super(aim, reach)) - from


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	if is_instance_valid(_planted):
		_planted.end()
	var spot := spot_for(aim, snapshot.number(RANGE))
	_planted = (super_patch if super_carrot in snapshot.applied else patch).instantiate()
	_planted.snapshot = snapshot
	_planted.mask = hostile_mask()
	_add_to_world(_planted)
	_planted.global_position = character.global_position + spot
