class_name StatusHud
extends Control
## The HUD's status group, beside the Pause button at the top left: the Level badge, the player's Health
## and the Experience bar (see GLOSSARY.md), read by signal from the player's Health and CharacterLevel.
## While the player has points left, the Points badge shows how many, on the Level badge. Health always
## shows, as a number rounded up and a fill. The chunk just lost shows ivory with a Red edge for a moment
## before it drops too, and under a quarter of the maximum the fill blinks, as on a Health bar. The
## Experience bar has five pips, each a fifth of the way to the next Character level, filled only when
## whole. Below them the player's Gold shows once they have any.

const PIPS := 5
## A pip's size and the space between pips, and where the first one starts in its plate.
const PIP_SIZE := Vector2(7.0, 9.0)
const PIP_GAP := 19.0
const PIP_START := 13.0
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
@onready var _health: Control = %Health
@onready var _health_case: Sticker = $Group/HealthCase
@onready var _portrait: TextureRect = %Portrait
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
	_health_number.resized.connect(_fit_health)
	get_viewport().size_changed.connect(_layout)
	_layout()
	player.health.changed.connect(show_health)
	player.character_level.changed.connect(_show_character_level)
	player.build.points_left_changed.connect(_show_points)
	player.satchel.changed.connect(_show_gold)
	player.satchel.gold_gained.connect(func(_amount: int) -> void: _bounce(_gold, 1.25, 0.2))
	_portrait.texture = player.portrait.neutral
	_show_gold()
	_show_points()
	show_health(player.health.current, player.health.max_health)
	_show_character_level()
	_fit_plate()
	_fit_health()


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
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		return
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


func _fit_health() -> void:
	_health_case.size.x = _health_number.position.x - _health_case.position.x + _health_number.size.x + 4.0


# On the Fills node, over the Stickers and under the numbers: recent damage, Health and Experience.
func _draw_fills() -> void:
	var inset := float(get_theme_constant(&"ink_line", &"Sticker"))
	var inside := Rect2(_health.position, _health.size).grow(-inset)
	if lost > fraction:
		_fill_to(inside, lost, _fills.get_theme_color(&"post_cream", &"Sticker"))
	if is_fill_shown():
		_fill_to(inside, fraction, _fills.get_theme_color(&"post_red", &"Sticker"))
	elif lost > fraction:
		_fill_to(inside, fraction, _fills.get_theme_color(&"post_cloth", &"Sticker"))
	var gold := _fills.get_theme_color(&"post_gold", &"Sticker")
	var empty := _fills.get_theme_color(&"pip", &"Sticker")
	for pip in PIPS:
		var at := _plate.position + Vector2(PIP_START + pip * PIP_GAP, _plate.size.y / 2.0)
		var tip_x := Vector2(PIP_SIZE.x, 0.0)
		var tip_y := Vector2(0.0, PIP_SIZE.y)
		_fills.draw_colored_polygon([at - tip_y, at + tip_x, at + tip_y, at - tip_x],
				gold if pip < pips else empty)


func _fill_to(inside: Rect2, amount: float, color: Color) -> void:
	var width := inside.size.x * amount
	if width <= 0.0:
		return
	var radius := mini(floori(inside.size.y / 2.0), floori(width / 2.0))
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(radius)
	_fills.draw_style_box(fill, Rect2(inside.position, Vector2(width, inside.size.y)))
