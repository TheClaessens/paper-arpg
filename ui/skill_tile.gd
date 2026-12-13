class_name SkillTile
extends Button
## One tile in the Skill drawer (see GLOSSARY.md): a Tile-coloured Sticker on an Ink base with the
## Skill's colour disc, its title and its Skill level (Q33), which puts that Skill in the chosen slot;
## or the Empty tile, an empty disc and "Empty", which empties the slot. The tile of what is in the
## slot is white with an "IN SLOT" badge (Q34); it is not focus, which is only the yellow outline.
## A Skill with points left shows how many in a Purple badge at the top right (edge case 10 of
## .scratch/skill-tree-nodes/spec.md); tapping or clicking that badge opens the Skill's page instead
## of picking the tile, through a thumb-sized area around it that leaves the tile its size.

## The points badge was tapped or clicked.
signal points_pressed

## Where the disc's centre sits in the tile, left of its title, and how wide it is.
const DISC_AT := Vector2(44.0, 55.0)
const DISC := 64.0
## The smallest area around the points badge that takes its tap: a thumb's.
const POINTS_TARGET := Vector2(64.0, 64.0)

## Degrees, clockwise: the Sticker's tilt, drawn only, so the text and the touch area stay upright.
@export var tilt := 0.0

## The Skill it shows; null for the Empty tile.
var skill: Skill
## Whether it shows what is in the chosen slot.
var in_slot := false

@onready var _sticker: Sticker = $Sticker
@onready var _disc: SkillSlotButton = $Disc
@onready var _title: Label = $Title
@onready var _level: Label = $Level
@onready var _badge: Control = $InSlot
@onready var _points: Control = $Points

var _on_points := false # a press landed on the points badge; its release opens the page


func _ready() -> void:
	_sticker.tilt = tilt
	_disc.place(DISC_AT, DISC)


## Shows `shown`, or the Empty tile for null; `is_in_slot` makes it white with "IN SLOT".
func show_skill(shown: Skill, is_in_slot: bool) -> void:
	skill = shown
	in_slot = is_in_slot
	_disc.show_skill(shown)
	_disc.on_dark = not is_in_slot
	_title.text = shown.title if shown else "Empty"
	_level.text = "Skill level %d" % shown.skill_level if shown else ""
	_sticker.face = &"cut_edge" if is_in_slot else &"tile"
	_title.theme_type_variation = &"SkillTileTitleInSlot" if is_in_slot else &"SkillTileTitle"
	_level.theme_type_variation = &"SkillTileLevelInSlot" if is_in_slot else &"CaptionLabel"
	_badge.visible = is_in_slot
	show_points(_points, shown.points if shown else 0, true)


## Shows `count` points left on `pill`, a Pill: the points badge, Purple, hidden at none. With
## `words` it reads "2 POINTS", as on a tile; without, "2", small enough for a Skill slot.
static func show_points(pill: Control, count: int, words: bool) -> void:
	pill.visible = count > 0
	(pill.get_node("Sticker") as Sticker).face = &"purple"
	var text := "%d POINT%s" % [count, "S" if count > 1 else ""] if words else str(count)
	(pill.get_node("Margin/Text") as Label).text = text if count > 0 else ""


# The tile takes the badge's thumb-sized area too, where it reaches past the tile's edge.
func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point) or (_points.visible and _points_target().has_point(point))


# Runs before the Button's own handling: a press and release on the badge open the page and
# pick nothing. A controller's A is not a click, so it still picks the tile.
func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var on_badge := _points.visible and _points_target().has_point(click.position)
	if click.pressed and on_badge:
		_on_points = true
		accept_event()
	elif not click.pressed and _on_points:
		_on_points = false
		accept_event()
		if on_badge:
			points_pressed.emit()


func _points_target() -> Rect2:
	var badge := _points.get_rect()
	var target := badge.size.max(POINTS_TARGET)
	return Rect2(badge.get_center() - target / 2.0, target)
