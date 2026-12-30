class_name SkillUse
extends Node
## How an Enemy uses the Skill this node is a child of: when it may start it, how long the Wind-up is and
## what the ground shows meanwhile, and how long its Recovery is after (see GLOSSARY.md). A Skill without
## one is used whenever it is ready and in Range, with the Enemy's own Wind-up and no Recovery.
## It only answers: the Enemy asks it, and runs the clocks.

## What the ground shows through the Wind-up: nothing (the Skill shows its own, or nothing), the lane
## ahead, or a circle, at the spot aimed at or around the Enemy itself.
enum Shows { NOTHING, LANE, SPOT, AROUND }

## The Enemy winding up a Skill that takes turns is in this group: one at a time.
const TURN := &"takes_turns"

## The Wind-up of this Skill in seconds, or below 0 for the one of the Enemy's WindUp node.
@export var wind_up := -1.0
## The Recovery after it, in seconds.
@export var recovery := 0.0
## It doesn't start it on a target nearer than this, in world units.
@export var least_range := 0.0
## Nor on one farther than this; 0 leaves it at the Skill's Range, which then may reach past its target.
@export var most_range := 0.0
## Only once its Health is at or below this share of its maximum.
@export_range(0.0, 1.0, 0.05) var below_health := 1.0
## Only with the target in sight (see GLOSSARY.md).
@export var needs_sight := false
## Only with another living Enemy this near, in world units; 0 asks for none.
@export var needs_company := 0.0
## Only while no other Enemy winds up a Skill that takes turns.
@export var takes_turns := false
## What the ground shows, and how wide the lane or the radius of the circle is, in world units.
@export var shows := Shows.NOTHING
@export var width := 1.0
## The prints of the Enemy's Standee in the Wind-up, while the Skill goes on and in the Recovery. One the
## Standee doesn't have shows `idle`.
@export var wind_up_pose := &"wind_up"
@export var running_pose := &"strike"
@export var recovery_pose := &"tired"
## The Sound of its Wind-up starting, or null for the one of the Enemy's WindUp node.
@export var wind_up_sound: AudioStream

## A Skill with several strikes of its own uses the speed factor of make_tougher() for their timing.
var speed_factor := 1.0
## Share of Recovery left between strikes of a Skill that is still going on.
var recovery_fraction := 0.0


## The one of `skill`, or null.
static func of(skill: Skill) -> SkillUse:
	for child in skill.get_children():
		if child is SkillUse:
			return child as SkillUse
	return null


## Whether `enemy` may start the Skill on a target `to_target` away on the ground.
func allows(enemy: Enemy, to_target: Vector3) -> bool:
	var away := to_target.length()
	if away < least_range or (most_range > 0.0 and away > most_range):
		return false
	if enemy.health.current > enemy.health.max_health * below_health:
		return false
	if takes_turns and not enemy.get_tree().get_nodes_in_group(TURN).is_empty():
		return false
	if needs_company > 0.0 and not _has_company(enemy):
		return false
	return not needs_sight or Hurtbox.sees(enemy.get_world_3d(), enemy.global_position, enemy.global_position + to_target)


func _has_company(enemy: Enemy) -> bool:
	for node in enemy.get_tree().get_nodes_in_group(Faction.group(enemy.faction)):
		var other := node as Character
		if other != enemy and not other.health.is_dead() \
				and other.global_position.distance_to(enemy.global_position) <= needs_company:
			return true
	return false
