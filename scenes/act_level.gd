class_name ActLevel
extends Node3D
## A Level of an Act (see GLOSSARY.md): hand-built, with a ribbon across its Exit that tears once every
## Enemy under its Enemies node is dead and its Parcel, if it has one, is taken. Then the Exit leads to
## `next`, or ends the Act without one. The game scene changes the Level (Game.change_level()); this only
## says when.

## The player's Character walked into the open Exit. Emitted once.
signal exit_reached

## The ribbon's print once torn.
@export var torn_ribbon: Texture2D
## The Sound of it tearing.
@export var tear_sound: AudioStream
## The Level its Exit leads to, or null in the last Level of the Act.
@export var next: PackedScene
## The Boss in it, or null: the game scene shows its Boss bar.
@export var boss: Enemy
## How much of it the camera shows from top to bottom, in world units: more where a Boss needs the room.
@export var view_height := Game.VIEW_HEIGHT
## The Music from when its Boss notices the player until it dies, or null.
@export var boss_music: AudioStream
## How hard it counts for what drops in it: the higher, the higher the grades of its Stamps (see Drops).
@export var drop_level := 1

var _left := 0 # what still keeps the Exit closed: living Enemies, and a Parcel not taken

@onready var _exit: Area3D = $Exit
@onready var _ribbon: Sprite3D = $Ribbon


func _ready() -> void:
	_exit.monitoring = false
	# The Exit area masks only the `player` layer, so whatever enters it is the player's Character.
	_exit.body_entered.connect(func(_body: Node3D) -> void: exit_reached.emit(), CONNECT_ONE_SHOT)
	for enemy: Enemy in $Enemies.get_children():
		_left += 1
		enemy.sunk.connect(_count_down)
	var parcel := get_node_or_null(^"Parcel") as Parcel
	if parcel:
		_left += 1
		parcel.taken.connect(_count_down)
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
