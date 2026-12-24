class_name Banner
extends Control
## A few words at the top of the screen for a moment, over the game, which goes on: a Round's Depth and Seal
## as each of its Dungeons begins, and how the Round went.

## How long it stays, in seconds, and how long it takes to go.
const STAY := 3.5
const FADE := 0.4

var _tween: Tween

@onready var _plate: Control = $Plate
@onready var _heading: Label = %Heading
@onready var _line: Label = %Line


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_plate.resized.connect(_layout)
	hide()


## Shows `heading`, with `line` under it unless that is empty, in place of what it showed.
func say(heading: String, line := "") -> void:
	_heading.text = heading
	_line.text = line
	_line.visible = not line.is_empty()
	_plate.reset_size()
	_layout()
	modulate.a = 1.0
	show()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(STAY)
	_tween.tween_property(self, ^"modulate:a", 0.0, FADE)
	_tween.tween_callback(hide)


## Takes it away at once.
func clear() -> void:
	if _tween:
		_tween.kill()
	hide()


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_plate.position = Vector2(inside.get_center().x - _plate.size.x / 2.0, inside.position.y + 8.0)
