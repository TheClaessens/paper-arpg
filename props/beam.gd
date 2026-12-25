class_name Beam
extends Control
## The Beam (see GLOSSARY.md) of a rare, epic or legendary Drop, drawn up from its own position: a light in
## the Rarity's colour that shoots up, breathes and carries scraps of paper, over a glow on the ground. A
## legendary one has slow rays round its foot. A common Drop has none.

## By Rarity, in HUD units: how high it stands and how wide it is, and how many rays.
const HEIGHTS: Array[float] = [0.0, 190.0, 290.0, 430.0]
const WIDTHS: Array[float] = [0.0, 20.0, 27.0, 36.0]
const RAYS: Array[int] = [0, 0, 0, 9]
## How long it takes to shoot up, in seconds.
const RISES := 0.3
## How flat a circle on the ground looks from the camera.
const FLAT := 0.38
## One scrap of paper for this much height.
const SCRAP_EVERY := 22.0

var rarity := Rarity.Tier.COMMON:
	set(value):
		rarity = value
		set_process(value != Rarity.Tier.COMMON)
		queue_redraw()

var _age := 0.0


func _ready() -> void:
	rarity = rarity # processing starts on by itself


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	if rarity == Rarity.Tier.COMMON:
		return
	var colour := Rarity.colour(self, rarity)
	var risen := ease(clampf(_age / RISES, 0.0, 1.0), 0.3)
	var high := HEIGHTS[rarity] * risen
	var wide := WIDTHS[rarity] * (1.0 + sin(_age * 3.0) * 0.06)
	_draw_rays(colour, high * 0.42)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, FLAT))
	for ring in 6:
		draw_circle(Vector2.ZERO, wide * (1.0 + ring * 0.28), Color(colour, 0.2))
	draw_set_transform(Vector2.ZERO)
	for band in 5: # narrower ones over each other: brightest in the middle
		_draw_band(wide * (1.0 - band * 0.15), high, Color(colour, 0.42))
	_draw_band(wide * 0.3, high * 0.9, Color(get_theme_color(&"paper", &"Sticker"), 0.75))
	_draw_scraps(colour, high, wide)


# A strip of light, `wide` to each side at its foot, that thins out and fades toward its top.
func _draw_band(wide: float, high: float, colour: Color) -> void:
	var gone := Color(colour, 0.0)
	draw_polygon([Vector2(-wide, 0.0), Vector2(wide, 0.0), Vector2(wide * 0.72, -high), Vector2(-wide * 0.72, -high)],
			[colour, colour, gone, gone])


func _draw_rays(colour: Color, reach: float) -> void:
	for ray in RAYS[rarity]:
		var turn := TAU * ray / RAYS[rarity] + _age * 0.35
		var one := Vector2.from_angle(turn) * Vector2(reach, reach * FLAT)
		var other := Vector2.from_angle(turn + 0.2) * Vector2(reach, reach * FLAT)
		draw_polygon([Vector2.ZERO, one, other], [Color(colour, 0.75), Color(colour, 0.0), Color(colour, 0.0)])


# Scraps of paper that rise in it, turning, each at its own pace.
func _draw_scraps(colour: Color, high: float, wide: float) -> void:
	for scrap in int(HEIGHTS[rarity] / SCRAP_EVERY):
		var way := fposmod(_age * (0.32 + (scrap % 3) * 0.09) + scrap * 0.37, 1.0)
		var side := 3.2 + scrap % 3
		draw_set_transform(Vector2(sin(scrap * 12.9 + way * 4.0) * wide * 1.2, -way * high * 0.85), way * 5.0 + scrap)
		draw_rect(Rect2(-side, -side, side * 2.0, side * 2.0), Color(get_theme_color(&"paper", &"Sticker"), 1.0 - way))
		draw_rect(Rect2(-side, -side, side * 2.0, side * 2.0).grow(-1.4), Color(colour, 1.0 - way))
	draw_set_transform(Vector2.ZERO)
