class_name SkillTile
extends Button
## One tile in the Skill drawer (see GLOSSARY.md): a Tile-coloured Sticker on an Ink base with the
## Skill's colour disc, its title and its Skill level (Q33), which puts that Skill in the chosen slot;
## or the Empty tile, an empty disc and "Empty", which empties the slot. The tile of what is in the
## slot is white with an "IN SLOT" badge (Q34); it is not focus, which is only the yellow outline.

## Where the disc's centre sits in the tile, and how wide it is: a small Skill slot's disc.
const DISC_AT := Vector2(92.0, 54.0)
const DISC := 88.0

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
