class_name Game
extends Node
## The game scene: the pixelated view with World and the player's Character in it, and the HUD.
## It changes Levels (see GLOSSARY.md), starting in the sandbox: see change_level().

## The Level the game starts in.
const FIRST_LEVEL := "res://scenes/sandbox.tscn"

## Holds the player's Character, then the Level and anything a Skill leaves in the world.
@export var world: Node3D
@export var player: Player
@export var pause_menu: PauseMenu

var _level: Node3D # the Level the game is in


# Registered while in the tree, as the Player's commands are.
func _enter_tree() -> void:
	Console.register(&"level", _cmd_level, "level <res:// path>: change to the Level at that path.")


func _ready() -> void:
	change_level((load(FIRST_LEVEL) as PackedScene).instantiate() as Node3D)


## Changes to `level`, a Level's scene instanced and not yet in the tree. The player's Skills,
## Skill bar and Cooldowns carry over unchanged.
func change_level(level: Node3D) -> void:
	if _level:
		world.remove_child(_level) # now, so two Levels' navmeshes and colliders never overlap for a frame
		_level.queue_free()
	for child in world.get_children():
		if child != player: # anything of the player's still in flight
			world.remove_child(child)
			child.queue_free()
	world.add_child(level) # last, after the player's Character, so the player takes their physics step first
	_level = level
	player.global_position = (level.get_node("Entrance") as Node3D).global_position
	player.velocity = Vector3.ZERO
	player.health.heal(player.health.max_health)
	pause_menu.hide_seed() # no Level has a Seed yet


func _cmd_level(args: PackedStringArray) -> String:
	if args.size() != 1:
		return "Usage: level <res:// path>"
	var path := args[0]
	if not ResourceLoader.exists(path, "PackedScene"):
		return "No Level at %s" % path
	var level := (load(path) as PackedScene).instantiate()
	if not (level is Node3D and level.has_node("Entrance")):
		level.free()
		return "No Level at %s" % path
	change_level(level as Node3D)
	return "Level %s" % path
