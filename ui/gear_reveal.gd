class_name GearReveal
extends Control
## The reveal of the one special piece an Act gives (GearPiece.is_special): the game pauses, the piece turns
## up large before slow gold rays, with its name and what it does, and the player wears it right there or
## later. It is the only Gear that goes on away from a Postbox. It waits until the game runs: for a
## Conversation, the pause menu or the Console to close. Runs while paused.

## How long the piece takes to swell to its full size, in seconds, and how long until a press counts, so
## one meant for a Skill doesn't answer it.
const SWELLS := 0.6
const ANSWERS_AFTER := 0.7
## The rays behind it: how many, and how fast they turn, in radians a second.
const RAYS := 14
const TURNS := 0.12

@export var player: Player
## The Sounds of it turning up, and of the piece put on.
@export var sound: AudioStream
@export var wear_sound: AudioStream

var _waiting: Array[GearPiece] = []
var _piece: GearPiece # the one it shows
var _age := 0.0 # how long it has shown it, in seconds

@onready var _art: TextureRect = %Art
@onready var _inside: Control = %Inside


func _ready() -> void:
	player.satchel.gained.connect(_on_gained)
	(%WearIt as Button).pressed.connect(_answer.bind(true))
	(%Later as Button).pressed.connect(_answer.bind(false))
	get_viewport().size_changed.connect(_layout)
	# A wrapping Label is tall until it has its width, and the column keeps that height: fit again.
	_inside.minimum_size_changed.connect(_layout)


func _on_gained(item: Resource) -> void:
	var piece := item as GearPiece
	if piece and piece.is_special and player.satchel.sockets(piece).size() <= piece.sockets:
		_waiting.append(piece)


func _process(delta: float) -> void:
	if visible:
		_age += delta
		var grown := clampf(_age / SWELLS, 0.0, 1.0)
		_art.scale = Vector2.ONE * (Tween.interpolate_value(0.2, 0.8, grown, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT) as float)
		_art.rotation = sin(_age * 1.3) * 0.03
		_inside.modulate.a = clampf((_age - SWELLS * 0.6) / 0.3, 0.0, 1.0)
		queue_redraw()
	elif not _waiting.is_empty() and not get_tree().paused:
		_reveal(_waiting.pop_front() as GearPiece)


func _reveal(piece: GearPiece) -> void:
	_piece = piece
	_age = 0.0
	_art.texture = piece.texture
	(%Name as Label).text = piece.title
	(%Power as Label).text = piece.power_line
	get_tree().paused = true
	show()
	_layout()
	(%WearIt as Button).grab_focus()
	Sounds.play(sound)


func _answer(wears: bool) -> void:
	if not visible or _age < ANSWERS_AFTER or Console.is_open():
		return
	hide()
	get_tree().paused = false
	if wears:
		Sounds.play(wear_sound)
		player.satchel.wear(_piece, true)
		player.satchel.see(_piece)


# Back means Later. It takes every other press too, so the pause menu under it hears none.
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		_answer(false)
	get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(get_theme_color(&"ink", &"Sticker"), 0.94))
	var middle := _art.position + _art.size / 2.0
	var reach := size.length()
	var gold := Color(get_theme_color(&"star", &"GradeStars"), 0.16)
	for ray in RAYS:
		var turn := TAU * ray / RAYS + _age * TURNS
		var half := TAU / RAYS / 4.0
		draw_colored_polygon([middle, middle + Vector2.from_angle(turn - half) * reach,
				middle + Vector2.from_angle(turn + half) * reach], gold)
	MenuGround.airmail(self, Rect2(0, 0, size.x, 10.0))
	MenuGround.airmail(self, Rect2(0, size.y - 10.0, size.x, 10.0))


# The piece in the left half, the words and buttons in the right.
func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	var side := minf(inside.size.x * 0.42, inside.size.y)
	_art.size = Vector2.ONE * side
	_art.pivot_offset = _art.size / 2.0
	_art.position = Vector2(inside.position.x + (inside.size.x * 0.44 - side) / 2.0, inside.get_center().y - side / 2.0)
	_inside.position = Vector2(inside.position.x + inside.size.x * 0.46, inside.position.y)
	_inside.size = Vector2(inside.size.x * 0.54, inside.size.y)
	queue_redraw()
