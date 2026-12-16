class_name Game
extends Node
## The game scene: the pixelated view with World and the player's Character in it, and the HUD.
## It changes Levels (see GLOSSARY.md), starting in a Dungeon: see change_level(). When the player
## dies, it restarts the Level they died in.

const DUNGEON := preload("res://scenes/dungeon.tscn")
## The Seed of a Level that has none. Handed to change_level(): a random Seed, for a Dungeon.
const NO_SEED := -1

## A playable study can start in a particular Level. The Exit still leads to a fresh Dungeon.
@export var opening_level: PackedScene = DUNGEON
@export var opening_seed := NO_SEED

## Holds the player's Character, then the Level and anything a Skill leaves in the world.
@export var world: Node3D
@export var player: Player
@export var pause_menu: PauseMenu
@export var map_hud: MapHud
@export var skill_bar_hud: SkillBarHud
## The device in use, which the game hands to the screens that follow it.
@export var input_device: InputDevice
## How long after the player's Standee has sunk the Level restarts, in seconds.
@export var restart_delay := 1.5

## Where random Seeds come from: a generator randomized as it is made. A test seeds it before
## the game enters the tree to pin the Seeds it gets, the first Dungeon's included.
var seeds := RandomNumberGenerator.new()

var _level: Node3D # the Level the game is in
var _seed := NO_SEED # its Seed
var _restart: SceneTreeTimer # the restart the player's death set going, or null


# Registered while in the tree, as the Player's commands are.
func _enter_tree() -> void:
	Console.register(&"level", _cmd_level, "level <res:// path>: change to the Level at that path.")
	Console.register(&"dungeon", _cmd_dungeon, "dungeon [seed]: change to a new Dungeon with that Seed, or a random one.")


func _ready() -> void:
	Settings.changed.connect(_on_setting_changed)
	player.sunk.connect(_on_player_sunk)
	player.health.restored.connect(_call_off_restart)
	input_device.changed.connect(pause_menu.show_device)
	input_device.changed.connect(map_hud.show_device)
	input_device.changed.connect(skill_bar_hud.show_device)
	pause_menu.map_chosen.connect(map_hud.show_map)
	change_level(opening_level.instantiate() as Node3D, opening_seed)


## Changes to `level`, a Level's scene instanced and not yet in the tree. A Dungeon is laid out
## from `seed`, or from a random Seed with NO_SEED; any other Level has none. The player's Skills,
## Skill bar and Cooldowns carry over unchanged.
func change_level(level: Node3D, seed := NO_SEED) -> void:
	# The one place that tells a Dungeon from other Levels.
	var dungeon := level as Dungeon
	_seed = NO_SEED
	if dungeon:
		_seed = seed if seed != NO_SEED else _random_seed()
		dungeon.seed = _seed
		# Deferred to the end of the physics step that noticed it: the physics engine is still
		# reporting, and a Level's colliders can't leave the tree then.
		dungeon.exit_reached.connect(_to_new_dungeon, CONNECT_DEFERRED)
	if _level:
		world.remove_child(_level) # now, so two Levels' navmeshes and colliders never overlap for a frame
		_level.queue_free()
	for child in world.get_children():
		if child != player: # anything of the player's still in flight
			world.remove_child(child)
			child.queue_free()
	world.add_child(level) # last, after the player's Character, so the player takes their physics step first
	_level = level
	_update_can_customise()
	player.global_position = (level.get_node("Entrance") as Node3D).global_position
	player.velocity = Vector3.ZERO
	player.health.restore() # even from 0, which ends the player's death
	map_hud.show_level(level) # after the player is on the Entrance, where the Explored cells start
	if _seed == NO_SEED:
		pause_menu.hide_seed()
	else:
		pause_menu.show_seed(_seed)


# No changes to Skills inside a Dungeon, unless the testing-aid Setting lifts that.
func _update_can_customise() -> void:
	player.build.can_customise = not _level is Dungeon or Settings.get_value(&"customise_in_dungeon")


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == &"customise_in_dungeon":
		_update_can_customise()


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
	return _changed_to()


func _cmd_dungeon(args: PackedStringArray) -> String:
	if args.size() > 1 or args.size() == 1 and not (args[0].is_valid_int() and args[0].to_int() >= 0):
		return "Usage: dungeon [seed]"
	change_level(_new_dungeon(), args[0].to_int() if args.size() == 1 else NO_SEED)
	return _changed_to()


## Restarts the Level once restart_delay has passed. A timer of the game's, so a pause or a
## hitstop holds it.
func _on_player_sunk() -> void:
	_restart = get_tree().create_timer(restart_delay, false)
	_restart.timeout.connect(_restart_level)


## The player was restored before their death's restart came: it doesn't come.
func _call_off_restart() -> void:
	if _restart:
		_restart.timeout.disconnect(_restart_level)
		_restart = null


## Restarts the Level from its scene file, a Dungeon with its own Seed.
func _restart_level() -> void:
	_restart = null
	change_level((load(_level.scene_file_path) as PackedScene).instantiate() as Node3D, _seed)


func _to_new_dungeon() -> void:
	change_level(_new_dungeon())


func _new_dungeon() -> Node3D:
	return DUNGEON.instantiate() as Node3D


## A random Seed runs from 0 to 999 999, so it's short to read and type.
func _random_seed() -> int:
	return seeds.randi_range(0, 999_999)


## The console's answer after a change: the Level, and its Seed if it has one.
func _changed_to() -> String:
	if _seed == NO_SEED:
		return "Level %s" % _level.scene_file_path
	return "Level %s, Seed %d" % [_level.scene_file_path, _seed]
