class_name SkillNodeButton
extends Button
## One piece of the Skill page's tree that the player presses (see SkillPage): a Node, or the Skill
## itself at the root. A disc, or a square for a Socket (rule 19), with its icon, a pill under it
## with its Rank, and its title under that. A Node that holds points is in the Skill's colour with
## a tick; an open one that holds none is in the Sticker colour `tile`; one that is not open is in
## the darker `well`, with a lock. A Socket with a Support shows the Support's icon. Focus is the
## yellow outline of its Theme type.

const TICK := preload("res://assets/kenney/kenney_mobile-controls/Sprites/Icons/Large (2×)/icon_checkmark.png")
const LOCK := preload("res://assets/kenney/kenney_mobile-controls/Sprites/Icons/Large (2×)/icon_lock.png")
## How wide a Node is, and the Skill at the root.
const NODE_SIZE := 88.0
const ROOT_SIZE := 120.0
## A Socket's corners.
const SOCKET_CORNER := 16

## The Node it shows, or null for the Skill itself.
var node: TreeNode

@onready var _sticker: Sticker = $Sticker
@onready var _icon: TextureRect = $Icon
@onready var _badge: Control = $Badge
@onready var _badge_icon: TextureRect = $Badge/Icon
@onready var _rank: Control = $Rank
@onready var _rank_text: Label = $Rank/Margin/Text
@onready var _title: Label = $Title


func _ready() -> void:
	_badge_icon.self_modulate = get_theme_color(&"ink", &"Sticker") # the icons are white


## Shows `shown` of `skill` as it stands now.
func show_node(skill: Skill, shown: TreeNode) -> void:
	node = shown
	var rank := skill.rank(shown)
	var held: Modifier = skill.socketed.get(shown)
	_look(skill, NODE_SIZE, shown.is_socket, held.icon if held else shown.icon, rank > 0, skill.is_open(shown))
	_rank_text.text = "%d/%d" % [rank, shown.highest_rank]
	_title.text = shown.title
	tooltip_text = shown.title


## Shows `skill` itself, the root of its tree.
func show_root(skill: Skill) -> void:
	node = null
	_look(skill, ROOT_SIZE, false, skill.icon, true, true)
	_rank.visible = false
	_badge.visible = false
	_title.text = ""
	tooltip_text = skill.title


func _look(skill: Skill, across: float, square: bool, icon: Texture2D, held: bool, open: bool) -> void:
	custom_minimum_size = Vector2.ONE * across
	size = custom_minimum_size
	theme_type_variation = &"PageButton" if square else &"PageButtonRound"
	_sticker.corner_radius = SOCKET_CORNER if square else roundi(across / 2.0)
	if held:
		_sticker.paint_skill(skill)
	else:
		_sticker.face_type = &"Sticker"
		_sticker.face = &"tile" if open else &"well"
	_icon.texture = icon
	_icon.self_modulate = get_theme_color(&"text" if held else &"text_muted" if open else &"text_faint", &"Sticker")
	_badge.visible = held or not open
	_badge_icon.texture = TICK if held else LOCK
	_rank.visible = true
