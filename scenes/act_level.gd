class_name ActLevel
extends Node3D
## A Level of an Act (see GLOSSARY.md): hand-built, with a ribbon across its Exit that tears once every Enemy
## under its Enemies node is dead. Those under its Optional node, in side rooms, don't hold it. Then the Exit
## leads to `next`, or ends the Act without one. The game scene changes the Level (Game.change_level()); this
## only says when.

## The player's Character walked into the open Exit. Emitted once.
signal exit_reached
## The player's Character came up to the rocks that only Burrow leads past, its AtRocks area. Each time.
signal rocks_reached

@export var look: GardenLook
## The ribbon's print once torn.
@export var torn_ribbon: Texture2D
## The Sound of it tearing.
@export var tear_sound: AudioStream
## The file of the Level its Exit leads to, or empty in the last Level of the Act. A path, so that a Level in
## memory doesn't hold the rest of the Act there too: the game scene loads the next one ahead (LoadAhead).
@export_file("*.tscn") var next := ""
## The Boss or mini-boss in it, or null: the game scene shows its Boss bar.
@export var boss: Enemy
## How much of it the camera shows from top to bottom, in world units: more where a Boss needs the room.
@export var view_height := Game.VIEW_HEIGHT
## How much more Health than their kind its Enemies have, and how much more Damage they do (see
## Enemy.make_tougher()): the later Levels are harder. Its Boss stays as it is.
@export var health_factor := 1.0
@export var damage_factor := 1.0
## How hard it counts for what drops in it: the higher, the higher the grades of its Stamps (see Drops).
@export var drop_level := 1
## The Music from when its Boss notices the player until it dies, or null.
@export var boss_music: AudioStream

var _made_tougher := false
var _left := 0 # what still keeps the Exit closed: living Enemies

@onready var _exit: Area3D = $Exit
@onready var _ribbon: Sprite3D = $Ribbon


# Before its children enter: that is when an Enemy can be made tougher.
func _enter_tree() -> void:
	if _made_tougher:
		return
	_made_tougher = true
	if look:
		($Garden as Garden).wear(look)
	for group: Node in [$Enemies, get_node_or_null(^"Optional")]:
		for enemy: Enemy in (group.get_children() if group else []):
			if enemy != boss:
				enemy.make_tougher(health_factor, damage_factor)


func _ready() -> void:
	_exit.monitoring = false
	# The Exit area masks only the `player` layer, so whatever enters it is the player's Character.
	_exit.body_entered.connect(func(_body: Node3D) -> void: exit_reached.emit(), CONNECT_ONE_SHOT)
	for enemy: Enemy in $Enemies.get_children():
		_left += 1
		enemy.sunk.connect(_count_down)
	var at_rocks := get_node_or_null(^"AtRocks") as Area3D # masks only the `player` layer too
	if at_rocks:
		at_rocks.body_entered.connect(func(_body: Node3D) -> void: rocks_reached.emit())
	if _left == 0:
		_open_exit()


## Whether its Exit is open: its ribbon torn.
func is_open() -> bool:
	return _left == 0


func _count_down() -> void:
	_left -= 1
	if _left == 0:
		Sounds.play(tear_sound)
		_open_exit()


# A player already standing in the Exit enters it as it starts looking.
func _open_exit() -> void:
	_ribbon.texture = torn_ribbon
	_exit.monitoring = true
