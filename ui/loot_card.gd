class_name LootCard
extends Control
## The Loot card (see GLOSSARY.md): what the player just gained, for a moment, at the bottom of the screen
## between the thumbs. A Stamp shows small, a piece of Gear larger, with its Sockets by its name, what it does
## and where to put it on; a piece they already had says that it opened a Socket. Several wait for each other,
## and one the player has looked at on the Gear screen meanwhile is left out. It takes no input, and waits
## while the game is paused. The one special piece an Act gives shows as a GearReveal instead.

## How long a Stamp's card and a piece of Gear's stay, in seconds, and how long one takes to come and to go.
const STAMP_SECONDS := 1.6
const GEAR_SECONDS := 4.0
const SLIDE := 0.18
## How wide the two are, in HUD units.
const STAMP_WIDTH := 380.0
const GEAR_WIDTH := 560.0
const GEAR_ART := 104.0
const STAMP_ART := 60.0
const AT_POSTBOX := "Put it on at a red postbox"
const PUT_IT_ON := "Put it on from the pause menu"

@export var player: Player
## What gaining a Stamp and a piece of Gear sound like, at once, whichever card shows.
@export var stamp_sound: AudioStream
@export var gear_sound: AudioStream

var _waiting: Array[Resource] = []
var _are_new: Array[bool] = [] # for each waiting: false for a piece the player already had
var _left := 0.0 # how long the card still stays, in seconds

@onready var _card: Control = $Card


func _ready() -> void:
	player.satchel.gained.connect(_on_gained)


func _on_gained(item: Resource, is_new: bool) -> void:
	var piece := item as GearPiece
	if piece and piece.is_special and is_new:
		return # the GearReveal's
	Sounds.play(gear_sound if piece else stamp_sound)
	_waiting.append(item)
	_are_new.append(is_new)


func _process(delta: float) -> void:
	if _card.visible:
		_left -= delta * (2.0 if _waiting.size() > 1 else 1.0) # quicker while more wait
		_place()
		if _left <= 0.0:
			_card.hide()
	while not _card.visible and not _waiting.is_empty():
		var next := _waiting.pop_front() as Resource
		var is_new := _are_new.pop_front() as bool
		if next in player.satchel.unseen:
			_show_item(next, is_new)


func _show_item(item: Resource, is_new: bool) -> void:
	var stamp := item as Stamp
	var piece := item as GearPiece
	(%Art as TextureRect).texture = stamp.texture if stamp else piece.texture
	(%Art as TextureRect).custom_minimum_size = Vector2.ONE * (STAMP_ART if stamp else GEAR_ART)
	(%Name as Label).text = stamp.title if stamp else piece.title
	(%Stars as GradeStars).grade = stamp.grade if stamp else 0
	(%Line as Label).text = stamp.line if stamp else piece.power_line if is_new else "It opened a socket on yours."
	var where := AT_POSTBOX if player.build.why_locked == Build.NOT_AT_POSTBOX else PUT_IT_ON
	(%Where as Label).text = where
	(%Where as Label).visible = piece != null and is_new
	var held: Array[Stamp] = []
	(%Sockets as SocketMarks).show_sockets(player.satchel.sockets(piece) if piece else held)
	(%HasSocket as Label).visible = piece != null and is_new and (%Sockets as SocketMarks).count() > 0
	_card.size.x = STAMP_WIDTH if stamp else GEAR_WIDTH
	_left = STAMP_SECONDS if stamp else GEAR_SECONDS
	_card.show()
	_place()


# At the bottom of the safe area, sliding in from below and out again, as high as its text needs.
func _place() -> void:
	var inside := SafeArea.within_margin(self)
	var whole := STAMP_SECONDS if _card.size.x == STAMP_WIDTH else GEAR_SECONDS
	_card.size.y = ($Card/Row as Control).get_combined_minimum_size().y + 20.0
	var shown := clampf(minf(whole - _left, _left) / SLIDE, 0.0, 1.0)
	var below := (1.0 - ease(shown, 0.4)) * (_card.size.y + size.y - inside.end.y)
	_card.position = Vector2(inside.get_center().x - _card.size.x / 2.0, inside.end.y - _card.size.y + below)
