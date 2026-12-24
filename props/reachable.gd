class_name Reachable
extends StaticBody3D
## Something in a Level the player uses by pressing the main slot within reach of it: a Villager, which
## talks, or a Postbox. Its body stands on the `world` layer, as a pot's does: Characters walk around it,
## and a ball stops on it with no Hit.
## The player's Character finds them all by their group, asks which one it can use (nearest()) and shows
## that one's hint (see ReachHint), hiding it again when it leaves reach (show_hint()).

## Every Reachable in the tree is in this group, so the player's Character can find them.
const GROUP := &"reachables"

## How near the player's centre must come to its centre, on the ground, to use it, in metres.
@export var reach := 1.6
## The Sound of using it, which the game scene plays, or null.
@export var use_sound: AudioStream

@onready var _hint: ReachHint = $Hint


func _init() -> void:
	add_to_group(GROUP)


func _enter_tree() -> void:
	# Before `Hint` enters the tree, as a Drop's look does: set later, Godot 4.7 detaches it from the
	# wrong viewport.
	($Hint as ReachHint).custom_viewport = get_tree().root


## The nearest of `things` that can be used (see can_use()) whose centre lies within its own reach of
## `spot` on the ground, or null. Height doesn't count.
static func nearest(things: Array[Reachable], spot: Vector3) -> Reachable:
	var found: Reachable = null
	var found_distance := INF
	for thing in things:
		var offset := thing.global_position - spot
		var distance := Vector2(offset.x, offset.z).length()
		if thing.can_use() and distance <= thing.reach and distance < found_distance:
			found = thing
			found_distance = distance
	return found


## Whether it can be used now. A kind of Reachable that sometimes can't says so.
func can_use() -> bool:
	return true


## Shows its hint while the player's Character is within reach (`reached`), or hides it. The
## player's Character calls it as it comes within reach and as it leaves.
func show_hint(reached: bool) -> void:
	_hint.show_reached(reached)


## Hands its hint the device in use. Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_hint.show_device(device)
