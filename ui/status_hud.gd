class_name StatusHud
extends Control
## The HUD's status group, beside the Pause button at the top left: the Level badge, the player's Health
## and the Experience bar (see GLOSSARY.md), read by signal from the player's Health and CharacterLevel.
## While the player has points left, the Points badge shows how many, on the Level badge. Health always
## shows, as a number rounded up and a fill. The chunk just lost shows ivory with a Red edge for a moment
## before it drops too, and under a quarter of the maximum the fill blinks, as on a Health bar. The
## Experience bar has five pips, each a fifth of the way to the next Character level, filled only when
## whole. Below them the player's Gold shows once they have any.

## How many pips the Experience bar has.
const PIPS := 5
## A pip's size and the space between pips, and where the first one starts in its plate.
const PIP_SIZE := Vector2(18, 9)
const PIP_GAP := 4.0
const PIP_START := 2.0
## How many Ink ticks divide the Health fill: one every tenth.
const TICKS := 10
## How far the Experience plate reaches past its "0 / 5", in units.
const PLATE_END := 3.0

## The player's Character. Handed by the game scene.
@export var player: Player

## How full the Health fill is, 0 to 1.
var fraction := 1.0
## Where the lost chunk ends: the Health before the latest drops, until HealthBar.LOST_TIME after
## the last.
var lost := 1.0
## How many of the PIPS are full.
var pips := 0

var _lost_left := 0.0 # how long the lost chunk still shows
var _clock := 0.0 # seconds played, for the blink

@onready var _group: Control = $Group
@onready var _ticket: Sticker = $Group/Ticket
@onready var _health: Sticker = %Health
@onready var _plate: Sticker = %ExperiencePlate
@onready var _fills: Control = %Fills
@onready var _health_number: Label = %HealthNumber
@onready var _level_number: Label = %LevelNumber
@onready var _experience: Label = %ExperienceCount
@onready var _points: PointsBadge = %Points
@onready var _gold: Control = %Gold


func _ready() -> void:
	_fills.draw.connect(_draw_fills)
	_experience.resized.connect(_fit_plate)
	get_viewport().size_changed.connect(_layout)
	_layout()
	player.health.changed.connect(show_health)
	player.character_level.changed.connect(_show_character_level)
	player.build.points_left_changed.connect(_show_points)
	player.satchel.changed.connect(_show_gold)
	player.satchel.gold_gained.connect(func(_amount: int) -> void: _bounce(_gold, 1.25, 0.2))
	_show_gold()
	_show_points()
	show_health(player.health.current, player.health.max_health)
	_show_character_level()
	_fit_plate()


## Shows `current` Health of `max_health`. A drop leaves the lost chunk showing.
func show_health(current: float, max_health: float) -> void:
	var dropped := current / max_health < fraction
	fraction = current / max_health
	if dropped:
		_lost_left = HealthBar.LOST_TIME # the chunk keeps the Health from before the first drop
	else:
		lost = fraction
	_health_number.text = str(ceili(current)) # rounded up, so a living Character never reads 0
	_fills.queue_redraw()


func _show_points() -> void:
	_points.show_points(player.build.points)


## The middle of the Points badge, on the HUD: where a point just gained goes.
func points_at() -> Vector2:
	return _points.get_global_rect().get_center()


## The Points badge jumps and settles: a point landed on it.
func bounce_points() -> void:
	_bounce(_points, 1.8, 0.35)


# `what` jumps to `to` times its size and settles in `seconds`.
func _bounce(what: Control, to: float, seconds: float) -> void:
	what.pivot_offset = what.size / 2.0
	what.scale = Vector2.ONE * to
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(what, ^"scale", Vector2.ONE, seconds)


func _show_gold() -> void:
	(%GoldCount as Label).text = str(player.satchel.gold)
	_gold.visible = player.satchel.gold > 0


func _show_character_level() -> void:
	var level := player.character_level
	_level_number.text = str(level.current)
	_experience.text = "%d / %d" % [level.experience, level.needed()]
	pips = full_pips(level)
	_fills.queue_redraw()


## How many of the PIPS are full for `level`: each is a fifth of the way to the next Character
## level, and fills only when whole. The pause menu's Character card shows the same.
static func full_pips(level: CharacterLevel) -> int:
	return floori(float(level.experience) * PIPS / level.needed())


func _process(delta: float) -> void:
	_clock += delta
	if _lost_left > 0.0:
		_lost_left -= delta
		if _lost_left <= 0.0:
			lost = fraction
		_fills.queue_redraw()
	elif fraction < HealthBar.LOW:
		_fills.queue_redraw()


## Whether the Health fill shows this moment: under HealthBar.LOW it blinks, twice a second.
func is_fill_shown() -> bool:
	return fraction >= HealthBar.LOW or fmod(_clock * 2.0, 1.0) < 0.5


# The group's top left is the Pause button's: the top left of the safe-area margin.
func _layout() -> void:
	_group.position = SafeArea.within_margin(self).position


# The plate runs from its pips to just past its "0 / 5", however long that grows.
func _fit_plate() -> void:
	_plate.size.x = _experience.position.x - _plate.position.x + _experience.size.x + PLATE_END
	_ticket.size.x = _plate.position.x + _plate.size.x + 9.0 - _ticket.position.x


# On the Fills node, over the Stickers and under the numbers, slanted and tilted as its Sticker:
# the Health fill with its light and dark bands, the lost chunk, the ticks, then the pips.
func _draw_fills() -> void:
	MenuGround.airmail(_fills, Rect2(176, 4, 176, 6))
	var ink := get_theme_color(&"ink", &"Sticker")
	var inset := float(get_theme_constant(&"ink_line", &"Sticker"))
	var inside := Rect2(Vector2.ZERO, _health.size).grow(-inset)
	_fills.draw_set_transform_matrix(_on(_health))
	if is_fill_shown():
		var fill := Rect2(inside.position, Vector2(inside.size.x * fraction, inside.size.y))
		var light := float(get_theme_constant(&"light_band", &"Sticker"))
		var dark := float(get_theme_constant(&"dark_band", &"Sticker"))
		_fills.draw_rect(fill, get_theme_color(&"red", &"Sticker"))
		_fills.draw_rect(Rect2(fill.position, Vector2(fill.size.x, light)), get_theme_color(&"red_light", &"Sticker"))
		_fills.draw_rect(Rect2(fill.position.x, fill.end.y - dark, fill.size.x, dark), get_theme_color(&"red_dark", &"Sticker"))
	if lost > fraction:
		var chunk := Rect2(inside.position.x + inside.size.x * fraction, inside.position.y,
				inside.size.x * (lost - fraction), inside.size.y)
		_fills.draw_rect(chunk, get_theme_color(&"cut_edge", &"Sticker"))
		var edge := minf(inset, chunk.size.x)
		_fills.draw_rect(Rect2(chunk.end.x - edge, chunk.position.y, edge, chunk.size.y), get_theme_color(&"red", &"Sticker"))
	for tick in range(1, TICKS):
		var x := inside.position.x + inside.size.x * tick / TICKS
		_fills.draw_rect(Rect2(x - 1.0, inside.position.y, 2.0, inside.size.y), Color(ink, 0.5))
	_fills.draw_set_transform_matrix(_on(_plate))
	var top := (_plate.size.y - PIP_SIZE.y) / 2.0
	for pip in PIPS:
		var at := Vector2(PIP_START + pip * (PIP_SIZE.x + PIP_GAP), top)
		_fills.draw_rect(Rect2(at, PIP_SIZE), get_theme_color(&"blue" if pip < pips else &"pip", &"Sticker"))


# From the Fills node's space into `sticker`'s rect, tilted and slanted as it is drawn.
func _on(sticker: Sticker) -> Transform2D:
	return Transform2D(0.0, sticker.position - _fills.position) * sticker.drawn_at()
