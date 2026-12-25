class_name TitleScreen
extends Control
## What the game opens on: the title screen, and the Class screen behind its Start button (see
## GLOSSARY.md). Set out starts the Act with a new Save; the Dungeon button starts a Dungeon with all the
## Skills, which saves nothing. With a Save, Continue stands in Start's place and New game beside the
## Dungeon button, and Set out asks once more before it replaces the Save.
## The page showing holds the focus, so keys and a controller work from the start.

const ACT := "res://scenes/first_act/first_act.tscn"
const SET_OUT := "Set out"
## What Set out reads once it was pressed while there is a Save.
const REPLACE := "Replace save?"
const DUNGEON := "res://scenes/game.tscn"

## The Sounds of starting the Act, and of going back to the title screen.
@export var set_out_sound: AudioStream
@export var back_sound: AudioStream
@export var music: AudioStream

var _sure := false # Set out was pressed once while there is a Save
# Whether the last press was a tap or a click: focus then stays hidden until a key or a button is pressed.
var _by_pointer := Input.get_connected_joypads().is_empty()

@onready var _title_page: Control = %TitlePage
@onready var _class_page: Control = %ClassPage
@onready var _start: Button = %Start
@onready var _continue: Button = %Continue
@onready var _new_game: Button = %NewGame
@onready var _set_out: Button = %SetOut
@onready var _set_out_word: Label = %SetOutWord
@onready var _insides: Array[Control] = [%TitleInside, %ClassInside]
@onready var _picture: Control = %Picture


func _ready() -> void:
	_start.pressed.connect(show_classes)
	_continue.pressed.connect(_go_on)
	_new_game.pressed.connect(show_classes)
	_set_out.pressed.connect(_on_set_out)
	(%Dungeon as Button).pressed.connect(_change_to.bind(DUNGEON))
	SaveGame.current = null
	(%Back as Button).pressed.connect(_step_back)
	get_viewport().size_changed.connect(_layout)
	_layout()
	# The fox on the middle stand is the one the game shows: its Appearance prints it.
	(%Fox as TextureRect).texture = ($Appearance as Appearance).frames.get_frame_texture(&"idle", 0)
	show_title()
	Music.play(music)
	OS.low_processor_usage_mode = true # drawn only when something on it changes


## Shows the title screen.
func show_title() -> void:
	_class_page.hide()
	_title_page.show()
	var save := SaveGame.read()
	var saved := save != null
	LoadAhead.want([ACT, save.level_file() if saved else ""])
	_start.visible = not saved
	_continue.visible = saved
	_new_game.visible = saved
	(_continue if saved else _start).grab_focus(_by_pointer)


## Shows the Class screen.
func show_classes() -> void:
	_title_page.hide()
	_class_page.show()
	_sure = false
	_set_out_word.text = SET_OUT
	_set_out.grab_focus(_by_pointer)


# Stick motion doesn't count, as in the pause menu: it drifts.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_by_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_by_pointer = false


func _unhandled_input(event: InputEvent) -> void:
	if _class_page.visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_step_back()


func _step_back() -> void:
	Sounds.play(back_sound)
	show_title()


# A Save that can't be read is set aside, so the title then offers Start.
func _go_on() -> void:
	SaveGame.current = SaveGame.read()
	if SaveGame.current:
		_change_to(ACT)
	else:
		show_title()


func _on_set_out() -> void:
	if SaveGame.exists() and not _sure:
		_sure = true
		_set_out_word.text = REPLACE
		return
	Sounds.play(set_out_sound)
	SaveGame.current = SaveGame.new()
	_change_to(ACT)


func _change_to(scene: String) -> void:
	LoadAhead.change_scene(get_tree(), scene)


# The paintings cover the screen, the Class screen's with the fox and the stands' words on it; what is
# pressed and read keeps inside the safe area.
func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	for page in _insides:
		page.position = inside.position
		page.size = inside.size
	var cover := maxf(size.x / _picture.size.x, size.y / _picture.size.y)
	_picture.scale = Vector2.ONE * cover
	_picture.position = (size - _picture.size * cover) / 2.0
