class_name GearReveal
extends Control
## The Reveal of a legendary piece of Gear, such as the one the end Boss of an Act leaves: the game
## pauses, the piece turns up large before slow gold rays, with its name, its power and its Stats, and the
## player wears it right there or later. It waits until the game runs: for a Conversation, the pause menu
## or the Console to close. Runs while paused.

## The player answered it, and the game runs again.
signal answered

## When the piece lands full size, as its Sound's stamp hits, in seconds: until then it gathers, small. How
## long it takes to settle after, and how long until a press counts, so one meant for a Skill doesn't
## answer it.
const LANDS := 1.2
const SETTLES := 0.25
const ANSWERS_AFTER := 1.3
## How large it gathers to, and how large it comes down, against its full size.
const GATHERED := 0.5
const COMES_DOWN := 1.35
## What stands over its name: for the piece the end Boss of an Act kept, and for any other.
const BOSS_LINE := "He kept this for himself"
const FOUND_LINE := "You found legendary gear"
## The rays behind it: how many, and how fast they turn, in radians a second.
const RAYS := 14
const TURNS := 0.12

@export var player: Player
## The Sounds of it turning up, and of the piece put on.
@export var sound: AudioStream
@export var wear_sound: AudioStream

var _waiting: Array[Gear] = []
var _gear: Gear # the one it shows
var _age := 0.0 # how long it has shown it, in seconds
var _by_pointer := Input.get_connected_joypads().is_empty() # the last press was a tap or a click

@onready var _art: TextureRect = %Art
@onready var _inside: Control = %Inside


func _ready() -> void:
	player.satchel.gained.connect(_on_gained)
	(%WearIt as Button).pressed.connect(_answer.bind(true))
	(%Later as Button).pressed.connect(_answer.bind(false))
	get_viewport().size_changed.connect(_layout)
	# A wrapping Label is tall until it has its width, and the column keeps that height: fit again.
	_inside.minimum_size_changed.connect(_layout)


## Whether it shows, or will as soon as the game runs.
func is_waiting() -> bool:
	return visible or not _waiting.is_empty()


func _on_gained(item: Resource) -> void:
	var gear := item as Gear
	if gear and gear.rarity == Rarity.Tier.LEGENDARY:
		_waiting.append(gear)


func _process(delta: float) -> void:
	if visible:
		_age += delta
		_move_piece()
		_inside.modulate.a = clampf((_age - LANDS) / SETTLES, 0.0, 1.0)
		queue_redraw()
	elif not _waiting.is_empty() and not get_tree().paused:
		_reveal(_waiting.pop_front() as Gear)


# It gathers, turning, then comes down as a stamp does and stays, swaying a little.
func _move_piece() -> void:
	if _age < LANDS:
		var gathered := _age / LANDS
		_art.scale = Vector2.ONE * GATHERED * ease(gathered, 0.5)
		_art.rotation = -TAU * (1.0 - ease(gathered, 0.4)) * 0.5
	else:
		var settled := ease(clampf((_age - LANDS) / SETTLES, 0.0, 1.0), 0.3)
		_art.scale = Vector2.ONE * lerpf(COMES_DOWN, 1.0, settled)
		_art.rotation = sin((_age - LANDS) * 1.3) * 0.03


func _reveal(gear: Gear) -> void:
	_gear = gear
	_age = 0.0
	_art.scale = Vector2.ZERO
	_inside.modulate.a = 0.0
	_art.texture = gear.piece.texture
	(%Found as Label).text = BOSS_LINE if gear.piece.is_special else FOUND_LINE
	(%Name as Label).text = gear.title()
	(%Power as Label).text = "%s\n%s" % [gear.piece.power_line, ", ".join(gear.stat_lines())]
	(%Sockets as SocketMarks).show_sockets(gear.stamps)
	(%Socket as Control).visible = (%Sockets as SocketMarks).count() > 0
	get_tree().paused = true
	show()
	_layout()
	(%WearIt as Button).grab_focus(_by_pointer) # no outline for a tap or a click
	Sounds.play(sound)


func _answer(wears: bool) -> void:
	if not visible or _age < ANSWERS_AFTER or Console.is_open():
		return
	hide()
	get_tree().paused = false
	if wears:
		Sounds.play(wear_sound)
		player.satchel.wear(_gear)
		player.satchel.see(_gear)
	answered.emit()


# Heard while it is hidden too, as the title screen tracks it.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_by_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_by_pointer = false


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
