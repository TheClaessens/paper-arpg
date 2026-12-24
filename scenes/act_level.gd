class_name ActLevel
extends Node3D
## A Level of an Act (see GLOSSARY.md): hand-built, with a ribbon across its Exit that tears once every
## Enemy under its Enemies node is dead. Then the Exit leads to `next`, or ends the Act without one. The
## game scene changes the Level (Game.change_level()); this only says when.

## The player's Character walked into the open Exit. Emitted once.
signal exit_reached

## The ribbon's print once torn.
@export var torn_ribbon: Texture2D
## The Level its Exit leads to, or null in the last Level of the Act.
@export var next: PackedScene
## The Boss in it, or null: the game scene shows its Boss bar.
@export var boss: Enemy
## How much of it the camera shows from top to bottom, in world units: more where a Boss needs the room.
@export var view_height := Game.VIEW_HEIGHT

var _enemies_left := 0

@onready var _exit: Area3D = $Exit
@onready var _ribbon: Sprite3D = $Ribbon


func _ready() -> void:
	_exit.monitoring = false
	# The Exit area masks only the `player` layer, so whatever enters it is the player's Character.
	_exit.body_entered.connect(func(_body: Node3D) -> void: exit_reached.emit(), CONNECT_ONE_SHOT)
	for enemy: Enemy in $Enemies.get_children():
		_enemies_left += 1
		enemy.sunk.connect(_on_enemy_sunk)
	if _enemies_left == 0:
		_open_exit()


## Whether its Exit is open: its ribbon torn.
func is_open() -> bool:
	return _enemies_left == 0


func _on_enemy_sunk() -> void:
	_enemies_left -= 1
	if _enemies_left == 0:
		_open_exit()


# A player already standing in the Exit enters it as it starts looking.
func _open_exit() -> void:
	_ribbon.texture = torn_ribbon
	_exit.monitoring = true
