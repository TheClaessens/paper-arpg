class_name SkillTile
extends Button
## One tile in the Skill drawer (see GLOSSARY.md): a Tile-coloured Sticker on an Ink base with the
## Skill's colour disc, its title and its Skill level (Q33), which puts that Skill in the chosen slot;
## or the Empty tile, an empty disc and "Empty", which empties the slot. The tile of what is in the
## slot is white with an "IN SLOT" badge (Q34); it is not focus, which is only the yellow outline.
## A Skill with points left shows how many in a Purple badge at the top right (edge case 10 of
## .scratch/skill-tree-nodes/spec.md).

## Where the disc's centre sits in the tile, left of its title, and how wide it is.
const DISC_AT := Vector2(44.0, 55.0)
const DISC := 64.0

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


func _ready() -> void:
	_sticker.tilt = tilt
	_disc.place(DISC_AT, DISC)
	($Points/Sticker as Sticker).face = &"purple"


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
	_points.visible = shown != null and shown.points > 0
	($Points/Margin/Text as Label).text = "%d POINT%s" % [shown.points, "S" if shown.points > 1 else ""] if _points.visible else ""
