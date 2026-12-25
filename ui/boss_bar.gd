class_name BossBar
extends Control
## The Boss bar (see GLOSSARY.md): a Boss's name and its Health, at the bottom of the screen, between the
## thumbs, where it never covers a Boss that stands above the player. The game scene hands it the Boss of
## each new Level. The chunk just lost shows ivory before it drops too, as in the
## status group.

## How full the bar is, 0 to 1.
var fraction := 1.0
## Where the lost chunk ends: the Health before the latest drops, until HealthBar.LOST_TIME after.
var lost := 1.0

var _lost_left := 0.0 # how long the lost chunk still shows

@onready var _group: Control = $Group
@onready var _name: Label = %BossName
@onready var _well: Sticker = %Well
@onready var _fill: Control = %Fill


func _ready() -> void:
	_fill.draw.connect(_draw_fill)
	get_viewport().size_changed.connect(_layout)
	_layout()
	hide()


## Shows `boss`'s name and Health from when it notices the player until it dies, or nothing with null.
## Once `boss` is in the tree.
func show_boss(boss: Enemy) -> void:
	hide()
	if boss == null:
		return
	_name.text = boss.title
	fraction = 1.0
	lost = 1.0
	boss.health.changed.connect(_show_health)
	boss.health.died.connect(hide)
	boss.noticed.connect(show)
	_fill.queue_redraw()


func _show_health(current: float, max_health: float) -> void:
	var dropped := current / max_health < fraction
	fraction = current / max_health
	if dropped:
		_lost_left = HealthBar.LOST_TIME # the chunk keeps the Health from before the first drop
	else:
		lost = fraction
	_fill.queue_redraw()


func _process(delta: float) -> void:
	if _lost_left <= 0.0:
		return
	_lost_left -= delta
	if _lost_left <= 0.0:
		lost = fraction
		_fill.queue_redraw()


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_group.position = Vector2(inside.get_center().x - _group.size.x / 2.0, inside.end.y - _group.size.y)


func _draw_fill() -> void:
	var inside := Rect2(Vector2.ZERO, _well.size).grow(-float(get_theme_constant(&"ink_line", &"Sticker")))
	_fill.draw_set_transform_matrix(_well.drawn_at())
	_fill.draw_rect(Rect2(inside.position, Vector2(inside.size.x * lost, inside.size.y)), get_theme_color(&"cut_edge", &"Sticker"))
	var red := Rect2(inside.position, Vector2(inside.size.x * fraction, inside.size.y))
	_fill.draw_rect(red, get_theme_color(&"red", &"Sticker"))
	var light := float(get_theme_constant(&"light_band", &"Sticker"))
	_fill.draw_rect(Rect2(red.position, Vector2(red.size.x, light)), get_theme_color(&"red_light", &"Sticker"))
