class_name LearnCard
extends Button
## One Skill's card on the Learn screen (see GLOSSARY.md): its Preview, its title and what it does in a line.
## A Skill that isn't open to learn can't be pressed; its card shows its picture as a dark print, and a tag
## says why. The chosen card is ivory.

## The scene of the Skill it shows.
var scene: PackedScene
var title := ""

@onready var _sticker: Sticker = $Sticker
@onready var _title: Label = $Title
@onready var _line: Label = $Line
@onready var _preview: Preview = $Preview
@onready var _picture: SkillPicture = $Picture
@onready var _tag: Control = $Tag


func _ready() -> void:
	# A decoder can fail after this card was dealt, when Learn first comes into view.
	_preview.visibility_changed.connect(_show_picture)


func _show_picture() -> void:
	_picture.visible = not _preview.visible


## Shows the Skill of `of`, open to learn, or with `closed` saying why not.
func show_skill(of: PackedScene, closed: String) -> void:
	scene = of
	var skill := of.instantiate() as Skill # only to read from
	title = skill.title
	tooltip_text = title
	_title.text = title
	_line.text = skill.description
	_picture.texture = skill.icon
	disabled = closed != ""
	focus_mode = FOCUS_NONE if disabled else FOCUS_ALL
	_preview.show_film(null if disabled else skill.preview, "")
	_show_picture()
	_picture.look = SkillPicture.Look.PRINTED if disabled else SkillPicture.Look.FULL
	_tag.visible = disabled
	($Tag/Margin/Text as Label).text = closed
	skill.free()


## Makes it the chosen card, or not.
func choose(chosen: bool) -> void:
	_sticker.face = &"cut_edge" if chosen else &"tile"
	_title.theme_type_variation = &"LearnTitleInk" if chosen else &"LearnTitle"
	_line.theme_type_variation = &"LearnLineInk" if chosen else &"LearnLine"
