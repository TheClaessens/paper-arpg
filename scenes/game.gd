class_name Game
extends Node
## The game scene: the pixelated view with World and the player's Character in it, and the HUD.
## It changes Levels (see GLOSSARY.md), starting in a Dungeon: see change_level().

const DUNGEON := preload("res://scenes/dungeon.tscn")

## Holds the player's Character, then the Level and anything a Skill leaves in the world.
@export var world: Node3D
@export var player: Player
@export var pause_menu: PauseMenu

var _level: Node3D # the Level the game is in


# Registered while in the tree, as the Player's commands are.
func _enter_tree() -> void:
	Console.register(&"level", _cmd_level, "level <res:// path>: change to the Level at that path.")
	Console.register(&"dungeon", _cmd_dungeon, "dungeon [seed]: change to a new Dungeon with that Seed, or a random one.")


func _ready() -> void:
	change_level(_new_dungeon(_random_seed()))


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
	var dungeon := level as Dungeon
	if dungeon:
		pause_menu.show_seed(dungeon.seed)
		# Deferred to the end of the physics step that noticed it: the physics engine is still
		# reporting, and a Level's colliders can't leave the tree then.
		dungeon.exit_reached.connect(_to_new_dungeon, CONNECT_DEFERRED)
	else:
		pause_menu.hide_seed()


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
	if level is Dungeon:
		(level as Dungeon).seed = _random_seed()
	change_level(level as Node3D)
	return _changed_to()


func _cmd_dungeon(args: PackedStringArray) -> String:
	if args.size() > 1 or args.size() == 1 and not args[0].is_valid_int():
		return "Usage: dungeon [seed]"
	change_level(_new_dungeon(args[0].to_int() if args.size() == 1 else _random_seed()))
	return _changed_to()


func _to_new_dungeon() -> void:
	change_level(_new_dungeon(_random_seed()))


func _new_dungeon(seed: int) -> Dungeon:
	var dungeon: Dungeon = DUNGEON.instantiate()
	dungeon.seed = seed
	return dungeon


## A random Seed runs from 0 to 999 999, so it's short to read and type.
static func _random_seed() -> int:
	return randi_range(0, 999_999)


## The console's answer after a change: the Level, and its Seed if it has one.
func _changed_to() -> String:
	var dungeon := _level as Dungeon
	if dungeon:
		return "Level %s, Seed %d" % [_level.scene_file_path, dungeon.seed]
	return "Level %s" % _level.scene_file_path
