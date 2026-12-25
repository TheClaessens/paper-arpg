class_name Ending
extends Control
## What an Act ends on once its last Exit is reached: a few words, and the way back to the title screen,
## or on to the Depot when the game is being saved.

const TITLE_SCREEN := "res://ui/title_screen.tscn"

@export var music: AudioStream

@onready var _inside: Control = %Inside
@onready var _to_title: Button = %ToTitle
@onready var _go_on: Button = %GoOn


func _ready() -> void:
	_to_title.pressed.connect(LoadAhead.change_scene.bind(get_tree(), TITLE_SCREEN))
	_go_on.pressed.connect(LoadAhead.change_scene.bind(get_tree(), TitleScreen.ACT))
	_go_on.visible = SaveGame.current != null
	(_go_on if _go_on.visible else _to_title).grab_focus(Input.get_connected_joypads().is_empty()) # the outline shows for a controller only
	get_viewport().size_changed.connect(_layout)
	_layout()
	Music.play(music)
	OS.low_processor_usage_mode = true # drawn only when something on it changes
	LoadAhead.want([TITLE_SCREEN, TitleScreen.ACT, Game.DEPOT])


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_inside.position = inside.position
	_inside.size = inside.size
