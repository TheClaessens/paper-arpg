@tool
class_name WarCry
extends Skill
## War cry: gives its Character `gives` as a Timed Modifier (see Character.give()) and lands no
## Hit. Its CryRing shows the cry going off and stays under the Character while `gives` lasts;
## crying again starts the time over and plays the ring anew.

const RingScene := preload("res://skills/war_cry/cry_ring.tscn")

## The Timed Modifier the cry gives its Character.
@export var gives: Modifier

var _ring: CryRing # the last one played, until it frees itself


func _activate(_snapshot: Snapshot, _aim: Vector3) -> void:
	character.give(gives)
	if is_instance_valid(_ring):
		_ring.free()
	_ring = RingScene.instantiate()
	add_child(_ring) # its own child, not in the world: see CryRing
	_ring.play(character, gives, colour())
