class_name LootChest
extends Area3D
## A chest (see GLOSSARY.md) lying in a Level: the player's Character walking up to it opens it, and what its
## Drop table rolls leaps out on the ground. It opens once. In a Level of an Act it stays open when the Level
## restarts, as the player's Satchel remembers it.

## It opened. Emitted once.
signal opened

## Every chest in the tree is in this group, set in its scene.
const GROUP := &"loot_chests"
const OpenPrint := preload("res://standin_art/loot/chest-open.png")

## What it holds.
@export var table: DropTable
## Its Sound as it opens, or null.
@export var sound: AudioStream

var is_open := false

@onready var _print: Sprite3D = $Print


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## Opens it for `player`: its table leaves its Drops between it and them. Nothing for one that is open.
func open(player: Player) -> void:
	if is_open:
		return
	_show_open()
	var place := _place()
	if not place.is_empty():
		player.satchel.opened[place] = true
	Sounds.play(sound)
	var toward := player.global_position - global_position
	toward.y = 0.0
	player.drops.lay(player.drops.roll(table, Drops.level_of(self)), get_parent(), global_position + toward.limit_length(1.0))
	opened.emit()


## Stands open from the start if `satchel` remembers it opened: the game scene asks as its Level starts.
func remember(satchel: Satchel) -> void:
	if satchel.opened.has(_place()):
		_show_open()


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player:
		open(player)


func _show_open() -> void:
	is_open = true
	_print.texture = OpenPrint


# How the Satchel remembers it: its Level of an Act and where it stands in it. Empty anywhere else, as a
# Dungeon's chests are new each time.
func _place() -> String:
	var level: Node = get_parent()
	while level and not level is ActLevel:
		level = level.get_parent()
	return "%s:%s" % [level.scene_file_path, level.get_path_to(self)] if level else ""
