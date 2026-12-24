@tool
class_name Sprout
extends Skill
## Sprout: its Character grows an Ally out of the ground, which fights along for a while (see Ally). One
## that spends a Super carrot grows a bigger one. A Character has one at a time: growing another ends
## the one there is. Its Damage, Knockback, Stagger and Burst radius are the Ally's attack's, fixed as it
## is activated, as its Health and Lifetime are. How fast the Ally walks and attacks is its scene's.
## Picking up a carrot gives the Ally longer to live.

## The names of the Ally's Health and Lifetime (see GLOSSARY.md) among the Skill's numbers.
const ALLY_HEALTH := &"Ally Health"
const LIFETIME := &"Lifetime"

## Placeholder: how much Health the Ally has.
@export var ally_health := 120.0
## Placeholder: how long the Ally lives when nothing hits it, in seconds.
@export var lifetime := 10.0
## Placeholder: how much longer it lives for a carrot picked up, in seconds.
@export var carrot_gives := 3.0
## Placeholder: how far from its Character it grows when nobody picked the spot, in world units.
@export var tap_distance := 1.6
## What it grows: a scene whose root is an Ally, and the one it grows for a Super carrot.
@export var ally: PackedScene
@export var super_ally: PackedScene
## The hole it comes out of.
@export var hole: PackedScene

var _grown: Ally # the last one, freed once it is dead


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all[ALLY_HEALTH] = ally_health
	all[LIFETIME] = lifetime
	return all


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	if is_instance_valid(_grown):
		_grown.wither()
	var spot := character.global_position + spot_for(aim, snapshot.number(RANGE))
	var is_super := super_carrot != null and super_carrot in snapshot.applied
	var earth: Node3D = hole.instantiate()
	_add_to_world(earth)
	earth.global_position = spot
	_grown = (super_ally if is_super else ally).instantiate()
	_grown.be_with(character, snapshot)
	_add_to_world(_grown)
	_grown.global_position = spot


## The Landing spot of `aim`, no farther than `reach`: where it grows.
func spot_for(aim: Vector3, reach: float) -> Vector3:
	var from := character.global_position
	return LandingSpot.find(from, from + super(aim, reach), character.get_world_3d()) - from


## Near its Character, on the way to what Auto-aim points at.
func auto_aimed(aim: Vector3) -> Vector3:
	return aim.normalized() * tap_distance


func carrot_picked_up() -> void:
	if is_instance_valid(_grown):
		_grown.feed(carrot_gives)
