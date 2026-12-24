class_name TitleScreen
extends Control
## What the game opens on: the title screen, and the Class screen behind its Start button (see
## GLOSSARY.md). Set out starts the Act; the Dungeon button starts a Dungeon with all the Skills.
## The page showing holds the focus, so keys and a controller work from the start.

const ACT := "res://scenes/first_act/first_act.tscn"
const DUNGEON := "res://scenes/game.tscn"

## The Sounds of starting the Act, and of going back to the title screen.
@export var set_out_sound: AudioStream
@export var back_sound: AudioStream
@export var music: AudioStream

# Whether the last press was a tap or a click: focus then stays hidden until a key or a button is pressed.
var _by_pointer := Input.get_connected_joypads().is_empty()

@onready var _title_page: Control = %TitlePage
@onready var _class_page: Control = %ClassPage
@onready var _start: Button = %Start
@onready var _set_out: Button = %SetOut
@onready var _insides: Array[Control] = [%TitleInside, %ClassInside]
@onready var _picture: Control = %Picture


func _ready() -> void:
	_start.pressed.connect(show_classes)
	_set_out.pressed.connect(Sounds.play.bind(set_out_sound))
	_set_out.pressed.connect(_change_to.bind(ACT))
	(%Dungeon as Button).pressed.connect(_change_to.bind(DUNGEON))
	(%Back as Button).pressed.connect(_step_back)
	get_viewport().size_changed.connect(_layout)
	_layout()
	# The fox on the middle stand is the one the game shows: its Appearance prints it.
	(%Fox as TextureRect).texture = ($Appearance as Appearance).frames.get_frame_texture(&"idle", 0)
	show_title()
	Music.play(music)


## Shows the title screen.
func show_title() -> void:
	_class_page.hide()
	_title_page.show()
	_start.grab_focus(_by_pointer)


## Shows the Class screen.
func show_classes() -> void:
	_title_page.hide()
	_class_page.show()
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


func _change_to(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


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
