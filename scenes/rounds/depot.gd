class_name Depot
extends Node3D
## The Depot (see GLOSSARY.md): the Level the player goes out on Rounds from. No Enemies; a Postbox, the
## bunny, and stairs to the next Depth and to an easier one. The game scene says how deep the player has
## been and starts the Round (Game.change_level()).

## The player's Character walked into the stairs to `depth`.
signal round_chosen(depth: int)

## How many Depths the easier stairs lie above the others.
const EASIER := 2

## How much of it the camera shows from top to bottom, in world units: both stairs from the Entrance.
const VIEW_HEIGHT := 7.5

@onready var _next: RoundStairs = $Next
@onready var _easier: RoundStairs = $Easier


func _ready() -> void:
	for stairs: RoundStairs in [_next, _easier]:
		stairs.entered.connect(func() -> void: round_chosen.emit(stairs.depth))


## The Depths its stairs lead to, each once.
func depths() -> Array[int]:
	var both: Array[int] = [_next.depth]
	if _easier.depth > 0 and _easier.depth != _next.depth:
		both.append(_easier.depth)
	return both


## Sets the stairs' Depths for a player who finished `deepest`, 0 for none, and `rounds` Rounds. Before
## Depth 1 is finished there is nothing easier, and those stairs stay closed.
func show_depths(deepest: int, rounds: int) -> void:
	_next.show_depth(deepest + 1, Round.seal_for(deepest + 1, rounds))
	if deepest == 0:
		_easier.close()
	else:
		var depth := maxi(1, deepest + 1 - EASIER)
		_easier.show_depth(depth, Round.seal_for(depth, rounds))
