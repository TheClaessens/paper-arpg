class_name LootCard
extends Control
## The Loot card (see GLOSSARY.md): what the player just gained, for a moment, at the bottom of the screen
## between the thumbs. A Stamp shows small, a piece of Gear larger, with its Rarity and its Sockets by its
## name, what it does and where to put it on. Several wait for each other,
## and one the player has looked at on the Gear screen meanwhile is left out. It takes no input, and waits
## while the game is paused. A legendary piece shows as a GearReveal instead.

## How long a Stamp's card and a piece of Gear's stay, in seconds, and how long one takes to come and to go.
const STAMP_SECONDS := 1.6
const GEAR_SECONDS := 4.0
const SLIDE := 0.18
## How wide the two are, in HUD units.
const STAMP_WIDTH := 380.0
const GEAR_WIDTH := 560.0
## How much the Skill slots take at the right: on a narrow screen the card stays left of them.
const SLOTS_WIDTH := 345.0
const GEAR_ART := 104.0
const STAMP_ART := 60.0

@export var player: Player
## What gaining a Stamp and a piece of Gear sound like, at once, whichever card shows.
@export var stamp_sound: AudioStream
@export var gear_sound: AudioStream

var _waiting: Array[Resource] = []
var _whole := 0.0 # how long the card stays in all, in seconds
var _left := 0.0 # how long the card still stays, in seconds

@onready var _card: Control = $Card


func _ready() -> void:
	player.satchel.gained.connect(_on_gained)


func _on_gained(item: Resource, source: Satchel.Source) -> void:
	if source == Satchel.Source.TRADE:
		return # the counter already showed and sounded the purchase
	var gear := item as Gear
	if gear and gear.rarity == Rarity.Tier.LEGENDARY:
		return # the GearReveal's
	if source == Satchel.Source.PICKUP: # the map pays all its rewards with one Sound
		Sounds.play(gear_sound if gear else stamp_sound)
	_waiting.append(item)


func _process(delta: float) -> void:
	if not visible: # leave the Boss bar clear
		return
	if _card.visible:
		_left -= delta * (2.0 if _waiting.size() > 1 else 1.0) # quicker while more wait
		_place()
		if _left <= 0.0:
			_card.hide()
	while not _card.visible and not _waiting.is_empty():
		var next := _waiting.pop_front() as Resource
		if next in player.satchel.unseen:
			_show_item(next)


func _show_item(item: Resource) -> void:
	var stamp := item as Stamp
	var gear := item as Gear
	(%Art as TextureRect).texture = stamp.texture if stamp else gear.piece.texture
	(%Art as TextureRect).custom_minimum_size = Vector2.ONE * (STAMP_ART if stamp else GEAR_ART)
	(%Name as Label).text = stamp.title if stamp else gear.title()
	(%Rarity as RarityMark).rarity = Rarity.of(item)
	(%Stars as GradeStars).grade = stamp.grade if stamp else 0
	(%Line as Label).text = stamp.line if stamp else "\n".join(gear.stat_lines())
	(%Where as Label).visible = gear != null
	var held: Array[Stamp] = []
	(%Sockets as SocketMarks).show_sockets(gear.stamps if gear else held)
	(%HasSocket as Label).visible = gear != null and (%Sockets as SocketMarks).count() > 0
	# A long name wraps, while a Stamp's has its stars right behind it.
	(%Name as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if gear else TextServer.AUTOWRAP_OFF
	(%Name as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL if gear else Control.SIZE_FILL
	_whole = STAMP_SECONDS if stamp else GEAR_SECONDS
	_card.size.x = minf(STAMP_WIDTH if stamp else GEAR_WIDTH, SafeArea.within_margin(self).size.x - SLOTS_WIDTH)
	_left = _whole
	_card.show()
	_place()


# At the bottom of the safe area, sliding in from below and out again, as high as its text needs.
func _place() -> void:
	var inside := SafeArea.within_margin(self)
	_card.size.y = ($Card/Row as Control).get_combined_minimum_size().y + 20.0
	var shown := clampf(minf(_whole - _left, _left) / SLIDE, 0.0, 1.0)
	var below := (1.0 - ease(shown, 0.4)) * (_card.size.y + size.y - inside.end.y)
	var left := minf(inside.get_center().x - _card.size.x / 2.0, inside.end.x - SLOTS_WIDTH - _card.size.x)
	_card.position = Vector2(maxf(left, inside.position.x), inside.end.y - _card.size.y + below)
