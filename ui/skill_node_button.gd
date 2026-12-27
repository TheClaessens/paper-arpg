class_name SkillNodeButton
extends Button
## One piece of the Skill page's tree that the player presses (see SkillPage): a Node, or the Skill
## itself at the root. A disc filled with its picture, a pill under it with its Rank, and its title under
## that. The root has a wax seal. Invested Nodes have a gold tab and locked Nodes carry a lock.
## A Travel node is a smaller disc, with what a point adds under it in place of its title.
## A Socket is a square frame with a yellow swap tab on its top edge (rule 19): the frame is the
## tree's, coloured as any Node, and inside it sits the Support, the player's, as a smaller tile with
## the Support's icon, named under the title, or an empty recessed place. While its panel is open it
## carries an ivory ring of its own (see inspected), apart from focus, the yellow outline of its
## Theme type.

const LOCK := preload("res://assets/kenney/kenney_mobile-controls/Sprites/Icons/Large (2×)/icon_lock.png")
## How wide a Node is, and the Skill at the root.
const NODE_SIZE := 88.0
## How wide a Travel node is. A press counts a little around it too (see _has_point()).
const TRAVEL_SIZE := 64.0
const ROOT_SIZE := 120.0
## A Travel node moves the Rank down and the badge right, so that neither covers its smaller picture.
const TRAVEL_RANK_DOWN := 6.0
const TRAVEL_BADGE_RIGHT := 12.0
## Leave room for the ring around the next Travel node in a column.
const TRAVEL_TITLE_UP := 12.0
## A Socket's corners.
const SOCKET_CORNER := 16
## How far outside the piece the inspected ring runs, and how wide its ivory is inside its Ink.
const RING_GAP := 12.0
const RING := 4.0

## The Node it shows, or null for the Skill itself.
var node: TreeNode
## Whether its panel is open: it draws the inspected ring.
var inspected := false:
	set(value):
		inspected = value
		_title.label_settings.font_color = _title.get_theme_color(&"post_gold" if value else &"post_cream", &"Sticker")
		queue_redraw()
## This Rank would lose points if the player pressed Take back.
var refund_marked := false:
	set(value):
		if refund_marked == value:
			return
		refund_marked = value
		_rank_sticker.visible = not value
		_rank.queue_redraw()

var _square := false # a Socket's frame
var _is_small := false # its Rank and badge are placed for a Travel node

@onready var _sticker: Sticker = $Sticker
@onready var _inner: Control = $Inner
@onready var _inner_sticker: Sticker = $Inner/Sticker
@onready var _picture: SkillPicture = $Picture
@onready var _icon: TextureRect = $Icon # a Support's
@onready var _tab: Control = $Tab
@onready var _badge: Control = $Badge
@onready var _badge_icon: TextureRect = $Badge/Icon
@onready var _rank: Control = $Rank
@onready var _rank_sticker: Sticker = $Rank/Sticker
@onready var _rank_text: Label = $Rank/Margin/Text
@onready var _title: Label = $Title
@onready var _holds: Label = $Holds


func _ready() -> void:
	PostPaper.title(_title, 21, &"post_cream")
	_title.label_settings.outline_size = 6
	_title.label_settings.outline_color = _title.get_theme_color(&"post_dark", &"Sticker")
	PostPaper.title(_holds, 18, &"post_gold")
	var ink := get_theme_color(&"ink", &"Sticker") # the icons are white
	_badge_icon.self_modulate = ink
	_icon.self_modulate = ink
	($Tab/Icon as TextureRect).self_modulate = ink
	_rank.draw.connect(_draw_rank_tear)


## Shows `shown` of `skill` as it stands now.
func show_node(skill: Skill, shown: TreeNode) -> void:
	node = shown
	var rank := skill.rank(shown)
	_look(skill, TRAVEL_SIZE if shown.is_travel else NODE_SIZE, shown.is_socket, rank > 0, skill.is_open(shown))
	_rank_text.text = "%d/%d" % [rank, shown.highest_rank]
	if shown.is_travel and not _is_small:
		_make_small()
	_title.text = shown.modifiers[0].title if shown.is_travel else shown.title
	tooltip_text = shown.title
	_inner.visible = shown.is_socket
	_tab.visible = shown.is_socket
	var held: Modifier = skill.socketed.get(shown)
	_holds.text = held.title if held else ""
	_picture.texture = shown.icon
	_picture.visible = not shown.is_socket
	_icon.texture = held.icon if held else null
	if not shown.is_socket:
		return
	# The Support as a light tile in the frame, or an empty place.
	_inner_sticker.paint_support_place(skill, held, "_light")


## Shows `skill` itself, the root of its tree.
func show_root(skill: Skill) -> void:
	_look(skill, ROOT_SIZE, false, true, true)
	_picture.texture = skill.icon
	_rank.visible = false
	_badge.visible = false
	tooltip_text = skill.title
	_title.text = skill.title


## Its own rect with its title's, in its parent.
func labelled_rect() -> Rect2:
	return get_rect().merge(Rect2(position + _title.position, _title.size))


## A press counts across the Theme's touch target at least, where the piece is drawn smaller.
func _has_point(point: Vector2) -> bool:
	var around := maxf(0.0, get_theme_constant(&"touch_target", &"Sticker") - size.x) / 2.0
	return Rect2(Vector2.ZERO, size).grow(around).has_point(point)


## Shows its title and the Support's name under it, or hides them while the piece itself is out of
## view, so they don't show alone at the map's edge.
func show_labels(shown: bool) -> void:
	_title.visible = shown
	_holds.visible = shown


## Places the Rank and the badge for a Travel node, once: a button shows the same Node all its life.
func _make_small() -> void:
	_is_small = true
	_title.position.y -= TRAVEL_TITLE_UP
	_rank.offset_top += TRAVEL_RANK_DOWN
	_rank.offset_bottom += TRAVEL_RANK_DOWN
	_badge.offset_left += TRAVEL_BADGE_RIGHT
	_badge.offset_right += TRAVEL_BADGE_RIGHT


func _look(skill: Skill, across: float, square: bool, held: bool, open: bool) -> void:
	_square = square
	custom_minimum_size = Vector2.ONE * across
	size = custom_minimum_size
	theme_type_variation = &"PageButton" if square else &"PageButtonRound"
	_sticker.corner_radius = SOCKET_CORNER if square else roundi(across / 2.0)
	if held:
		_sticker.paint_skill(skill)
	else:
		_sticker.face_type = &"Sticker"
		_sticker.face = &"tile" if open else &"well"
	_picture.look = SkillPicture.Look.FULL if open else SkillPicture.Look.FADED
	_badge.visible = not open
	_badge_icon.texture = LOCK
	_rank_sticker.face = &"yellow" if held else &"cut_edge"
	queue_redraw()


## A jagged Cut edge and the lifted piece beside it. The label keeps its upright position.
func _draw_rank_tear() -> void:
	if not refund_marked:
		return
	# Keep the torn edge outside the text's right margin, even when both Ranks have two digits.
	var edge := _rank.size.x + 2.0
	var h := _rank.size.y
	var tear := PackedVector2Array([
		Vector2(edge - 3, 0), Vector2(edge - 6, 4), Vector2(edge - 3, 7), Vector2(edge - 6, 11),
		Vector2(edge - 2, 13), Vector2(edge - 2, 17), Vector2(edge + 2, h - 2),
	])
	var paper := PackedVector2Array([Vector2(4, 0)])
	paper.append_array(tear)
	paper.append_array([Vector2(edge - 4, h), Vector2(4, h), Vector2(0, h - 4), Vector2(0, 4)])
	_rank.draw_set_transform_matrix(_rank_sticker.drawn_at())
	_rank.draw_colored_polygon(paper, get_theme_color(&"yellow", &"Sticker"))
	paper.append(paper[0])
	var brown := _rank.get_theme_color(&"post_brown", &"Sticker")
	var cream := _rank.get_theme_color(&"post_cream", &"Sticker")
	_rank.draw_polyline(paper, brown, 2.5, true)
	_rank.draw_polyline(tear, cream, 4.5, true)

	var corner := PackedVector2Array([
		Vector2(edge + 5, -5), Vector2(edge + 14, -4), Vector2(edge + 20, 1), Vector2(edge + 20, 15),
		Vector2(edge + 14, 13), Vector2(edge + 13, 9), Vector2(edge + 9, 8), Vector2(edge + 11, 3),
	])
	_rank.draw_colored_polygon(corner, _rank.get_theme_color(&"post_red", &"Sticker"))
	corner.append(corner[0])
	_rank.draw_polyline(corner, brown, 4.0, true)
	_rank.draw_polyline(corner, cream, 2.0, true)


# The inspected ring: ivory inside an Ink line, RING_GAP outside the piece's own shape.
func _draw() -> void:
	if not node:
		PostPaper.seal(self, size / 2.0, size.x / 2.0 + 8, get_theme_color(&"post_red", &"Sticker"))
	if not inspected:
		return
	var ink_line := float(get_theme_constant(&"ink_line", &"Sticker"))
	for layer: Array in [[&"ink", RING + 2.0 * ink_line], [&"cut_edge", RING]]:
		var colour := get_theme_color(layer[0] as StringName, &"Sticker")
		var width: float = layer[1]
		if _square:
			draw_rect(Rect2(Vector2.ZERO, size).grow(RING_GAP), colour, false, width)
		else:
			draw_arc(size / 2.0, size.x / 2.0 + RING_GAP, 0.0, TAU, 64, colour, width)
