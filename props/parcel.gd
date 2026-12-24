class_name Parcel
extends Area3D
## A Parcel (see GLOSSARY.md): one Skill, lying in a Level. Its scene's mask sees only the player's body,
## so the player's Character walking over it learns the Skill and the Parcel is gone. The game scene takes
## away one whose Skill the player already has as the Level starts (Game.change_level()).

## It is gone: the player took it now, or already has its Skill.
signal taken

## Every Parcel in the tree is in this group, set in its scene.
const GROUP := &"parcels"

## The Skill it holds: the Skill's scene.
@export var skill: PackedScene
## The Sound of the player taking it.
@export var take_sound: AudioStream

@onready var _title: Label3D = $Title


func _ready() -> void:
	var held := skill.instantiate() as Skill
	_title.text = held.title
	held.free()
	# Deferred: a Skill's nodes can't enter the tree while the physics engine is still reporting.
	body_entered.connect(_on_body_entered, CONNECT_DEFERRED)


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player == null or is_queued_for_deletion():
		return
	player.learn(skill)
	Sounds.play(take_sound)
	take_away()


## Takes it out of its Level, its Skill in the player's hands.
func take_away() -> void:
	taken.emit()
	queue_free()
