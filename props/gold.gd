class_name Gold
extends Area3D
## Gold (see GLOSSARY.md) lying on the ground. Its scene's mask sees only the player's body: once that is
## near, the coins fly to it and are theirs. What still lies in a Level as the player leaves it comes along
## (see Game).

## Every one in the tree is in this group, set in its scene.
const GROUP := &"gold"
## From how much on it shows as a heap.
const HEAP := 10
const HeapPrint := preload("res://standin_art/loot/gold-pile.png")
## How fast it flies, in world units a second: at first, and how much faster each second.
const SPEED := 3.0
const SPEEDS_UP := 26.0
## How near the player it is gained, and how high it flies at them.
const ARRIVES := 0.35
const FLIES_AT := 0.6

## The Sounds of it landing, and of it gained.
@export var lands_sound: AudioStream
@export var gained_sound: AudioStream

## How much it is. Set before it enters the tree.
var amount := 1

var _to: Player # whom it flies to, or null while it lies
var _speed := SPEED

@onready var _look: Sprite3D = $Look


func _ready() -> void:
	if amount >= HEAP:
		_look.texture = HeapPrint
	body_entered.connect(_on_body_entered)
	Sounds.play(lands_sound)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_to) or not _to.is_inside_tree():
		return
	_speed += SPEEDS_UP * delta
	var goal := _to.global_position + Vector3.UP * FLIES_AT
	global_position = global_position.move_toward(goal, _speed * delta)
	if global_position.distance_to(goal) < ARRIVES:
		collect(_to)


## `player` gains it, wherever they are.
func collect(player: Player) -> void:
	if not is_queued_for_deletion():
		queue_free()
		Sounds.play(gained_sound)
		player.satchel.gain_gold(amount)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_to = body as Player
