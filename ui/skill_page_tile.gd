class_name SkillPageTile
extends Button
## One tile on the Skill page (see SkillPage), on a Tile-coloured Sticker: a Socket, with its
## "SOCKET 1" tag and what it holds; a Branch, by its title alone; a Support; or the Empty tile,
## which empties a Socket. A Support's token is white (Q47), and an empty one is dashed. A
## Support's tile in the right-hand column carries no tag (Q49): the page's read-out line says why
## it can't be chosen. The chosen one (the Socket whose list is open, the Branch chosen in its
## Fork, the Support in that Socket) has a white Cut edge and a white tick badge at its top right
## (Q48). Focus is only the yellow outline. Its height is fixed by its kind, so nothing on the page
## moves with what a tile holds.

## How tall each kind of tile is. A Support's title, the longest on four lines, reads in full: on a
## Support's tile beside its token, at the frame's 104; on a Socket tile under its token and tag,
## which needs more than the frame's 92.
const SOCKET_HEIGHT := 124.0
const BRANCH_HEIGHT := 72.0
const SUPPORT_HEIGHT := 104.0
## A Branch's title shows on at most two lines, then "…": the read-out line says it in full.
const BRANCH_LINES := 2
## How far apart the empty token's dashes are, and how wide.
const DASH := 3.0
const DASH_WIDTH := 2.0

## Whether it is chosen: the white Cut edge and the tick.
var current := false
## The Support it shows: in a Socket, or listed in the right-hand column. Null for a Branch, an
## empty Socket and the Empty tile.
var support: Modifier

@onready var _sticker: Sticker = $Sticker
@onready var _row: Control = %Row
@onready var _token: Control = %Token
@onready var _token_face: Sticker = %Token/Sticker
@onready var _tag: Control = %Tag
@onready var _tag_name: Label = %TagName
@onready var _title: Label = %Title
@onready var _tick: Control = $Tick


func _ready() -> void:
	($Tick/Icon as TextureRect).self_modulate = get_theme_color(&"ink", &"Sticker") # the icon is white
	_token.draw.connect(_draw_dashes)


## Shows Socket `index` (counted from 0) and the Support in it, or "Empty" for null.
func show_socket(index: int, held: Modifier, is_current: bool) -> void:
	_tag_name.text = "SOCKET %d" % (index + 1)
	_show(held, held.title if held else "Empty", true, true, SOCKET_HEIGHT, is_current)
	_title.theme_type_variation = &"PageTileTitle" if held else &"CaptionLabel"


func show_branch(branch: Branch, is_current: bool) -> void:
	_show(null, branch.title, false, false, BRANCH_HEIGHT, is_current)
	_title.max_lines_visible = BRANCH_LINES
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER # alone on its tile


func show_support(shown: Modifier, is_current: bool) -> void:
	_show(shown, shown.title, true, false, SUPPORT_HEIGHT, is_current)
	_title_beside_token()


## Shows the Empty tile, which empties the chosen Socket.
func show_empty(is_current: bool) -> void:
	_show(null, "Empty", true, false, SUPPORT_HEIGHT, is_current)
	_title_beside_token()


# A Support's tile in the right-hand column has no tag, so its title takes the row beside the
# token, and the whole tile's height.
func _title_beside_token() -> void:
	_title.reparent(_row)
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_row.size_flags_vertical = SIZE_EXPAND_FILL


func _show(shown: Modifier, title: String, token: bool, tag: bool, height: float, is_current: bool) -> void:
	support = shown
	current = is_current
	_title.text = title
	_token.visible = token
	_token_face.visible = shown != null # without a Support, the token is only its dashed outline
	_token.queue_redraw()
	_tag.visible = tag
	_row.visible = token or tag
	custom_minimum_size.y = height
	_sticker.edged = is_current
	_tick.visible = is_current


# The dashed outline of an empty token (Q47): a line of dashes along each side.
func _draw_dashes() -> void:
	if _token_face.visible:
		return
	var area := _token.size
	var corners: Array[Vector2] = [Vector2.ZERO, Vector2(area.x, 0.0), area, Vector2(0.0, area.y)]
	for side in corners.size():
		_token.draw_dashed_line(corners[side], corners[(side + 1) % corners.size()],
				get_theme_color(&"text_faint", &"Sticker"), DASH_WIDTH, DASH)
