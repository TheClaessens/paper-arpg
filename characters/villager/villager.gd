class_name Villager
extends Reachable
## A Villager (see GLOSSARY.md): a Standee the player can talk to, such as the bunny. It has no
## Faction, so it is not a Character: no Health, Hurtbox, Skills, Aggro or Chase, so nothing hits it
## and Auto-aim never picks it. It stands still. The main slot pressed within reach of it starts its
## Conversation (see Reachable), which pauses the game.

## Its Portrait, on the right of the ribbon during its Conversation.
@export var portrait: Portrait
## What it says. Without a Conversation, or with one of no Lines, it can't be talked to.
@export var conversation: Conversation

@onready var _standee: Standee = $Standee


## Whether it has anything to say: a Conversation with at least one Line.
func can_use() -> bool:
	return conversation != null and not conversation.lines.is_empty()


## Turns its Standee toward `spot` on the ground: at a Conversation's start, toward the player.
func face_toward(spot: Vector3) -> void:
	_standee.face(Vector3(spot.x - global_position.x, 0.0, spot.z - global_position.z))
