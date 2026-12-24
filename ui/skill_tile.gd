class_name SkillTile
extends Button
## One tile in the Skill drawer (see GLOSSARY.md): a Tile-coloured Sticker on an Ink base with the
## Skill's colour disc, its title and the points it holds (see held()), which puts that Skill in the
## chosen slot; or the Empty tile, an empty disc and "Empty", which empties the slot. The tile
## of what is in the slot is ivory with an "IN SLOT" badge (Q34); it is not focus, which is only the
## yellow outline.

## Where the disc's centre sits in the tile, left of its title, and how wide it is.
const DISC_AT := Vector2(44.0, 55.0)
const DISC := 56.0

## Degrees, clockwise: the Sticker's tilt, drawn only, so the text and the touch area stay upright.
@export var tilt := 0.0

## The Skill it shows; null for the Empty tile.
var skill: Skill

@onready var _sticker: Sticker = $Sticker
@onready var _disc: SkillSlotButton = $Disc
@onready var _title: Label = $Title
@onready var _points: Label = $Points
@onready var _badge: Control = $InSlot


func _ready() -> void:
	_sticker.tilt = tilt
	_disc.place(DISC_AT, DISC)


## Shows `shown`, or the Empty tile for null; `is_in_slot` makes it ivory with "IN SLOT".
func show_skill(shown: Skill, is_in_slot: bool) -> void:
	skill = shown
	_disc.show_skill(shown)
	_disc.on_dark = not is_in_slot
	_title.text = shown.title if shown else "Empty"
	_points.text = held(shown) if shown else ""
	_sticker.face = &"cut_edge" if is_in_slot else &"tile"
	_title.theme_type_variation = &"SkillTileTitleInSlot" if is_in_slot else &"SkillTileTitle"
	_points.theme_type_variation = &"SkillTilePointsInSlot" if is_in_slot else &"CaptionLabel"
	_badge.visible = is_in_slot


## The points `of` holds out of what its Skill tree takes in all, "2 / 6 points", or empty for a Skill
## without Nodes. The page button and the Skill page's own panel read the same.
static func held(of: Skill) -> String:
	return "%d / %d points" % [of.points_held(), of.most_points()] if of.most_points() > 0 else ""
