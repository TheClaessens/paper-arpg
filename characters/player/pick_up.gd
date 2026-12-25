class_name PickUp
extends Node
## What the player's Character can pick up from where it stands: the nearest Drop within reach, which then
## shows its title. The player takes it with the Pick-up button (see GLOSSARY.md), or its key or trigger,
## which the Player passes on. The Player hands itself over when ready.

## The player picked up a Drop.
signal took

## How far from its feet the Character reaches, in world units.
@export var reach := 1.7

var player: Player

var _nearest: Drop # ask nearest(), as it may be gone since


func _physics_process(_delta: float) -> void:
	look()


## Finds the nearest Drop within reach. A player dead or underground reaches none.
func look() -> void:
	var found: Drop = null
	if not player.health.is_dead() and not player.is_underground:
		var best := reach
		for drop: Drop in get_tree().get_nodes_in_group(Drop.GROUP):
			var away := drop.global_position.distance_to(player.global_position)
			if away <= best and not drop.is_queued_for_deletion():
				best = away
				found = drop
	var was := nearest()
	if found == was:
		return
	if was:
		was.is_near = false
	if found:
		found.is_near = true
	_nearest = found


## The Drop it would take now, or null.
func nearest() -> Drop:
	return _nearest if is_instance_valid(_nearest) and _nearest.is_inside_tree() and not _nearest.is_queued_for_deletion() else null


## Takes it. Nothing with none near.
func take() -> void:
	var drop := nearest()
	if drop == null:
		return
	drop.take(player)
	look() # the next one at once, so quick presses clear a heap
	took.emit()
