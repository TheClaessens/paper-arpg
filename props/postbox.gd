class_name Postbox
extends Reachable
## A Postbox (see GLOSSARY.md): the red one near the Entrance of a Level of an Act. The main slot pressed
## within reach of it opens the pause menu, and only within its reach can points be spent and
## Gear changed there. The game scene does both (Game); this is only the place.

## How near an Enemy that is after somebody closes it, in metres: then the main slot is for fighting.
const TROUBLE := 6.0


func can_use() -> bool:
	return not get_tree().get_nodes_in_group(Faction.group(Faction.Id.ENEMIES)).any(_is_trouble)


func _is_trouble(node: Node) -> bool:
	var enemy := node as Enemy
	return enemy != null and enemy.quarry() != null and not enemy.health.is_dead() \
			and enemy.global_position.distance_to(global_position) < TROUBLE
