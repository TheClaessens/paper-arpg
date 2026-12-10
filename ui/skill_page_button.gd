class_name SkillPageButton
extends Button
## One piece of the Skill page's line that the player presses (see SkillPage): a Socket, a Branch,
## or a tile of the Socket picker. It shows only an icon, the Support's or the Branch's,
## with an Ink shadow as a Skill slot's; its title and its state are what the page's caption, read-out
## line or picker caption say while it has focus, and `tooltip_text` says both in full.
## A taken Branch carries the white tick badge (Q48), and a Support in a Socket of this Skill a
## "SOCKET 1" pill. An empty Socket and a closed Fork's Branch are dashed, and a Branch on a path not
## taken is small too. Focus is only the yellow outline, drawn by the Theme around its shape.

## How it looks: a Socket filled or empty; a Branch untaken in an open Fork, taken, or in a closed
## Fork; a picker tile, or a picker tile for a Support in one of this Skill's Sockets.
enum Look { FILLED, EMPTY, UNTAKEN, TAKEN, CLOSED, TILE, SUNK }

## How wide each kind is: a Branch's disc, on the chosen path and on a path not taken, and the
## square of a Socket and of a picker tile.
const BRANCH_SIZE := 80.0
const SMALL_BRANCH := 60.0
const SOCKET_SIZE := 76.0
const TILE_SIZE := 72.0
## The icon across, as a share of the piece, and on a sunk tile, whose face is smaller.
const ICON := 0.54
const SUNK_ICON := 0.4
## A sunk tile's face, as a share of the tile, on its base in the Skill's dark tone.
const SUNK_FACE := 0.72
## The dashes of an empty Socket's and a closed Branch's outline: how long, and how thick.
const DASH := 6.0
const DASH_WIDTH := 4.0
## The Socket of a Support in none of this Skill's Sockets.
const NO_SOCKET := -1

## What the read-out line or the picker's caption says it is, and what state it is in.
var title := ""
var state := ""
## The Support it shows: in a Socket, or on a picker tile. Null on a Branch and an empty Socket.
var support: Modifier
var look := Look.TILE
## Degrees, clockwise: its Sticker's tilt, drawn only, so the icon and the touch area stay upright.
var tilt := 0.0

var _previewing := false # a Socket whose picker is open

@onready var _sticker: Sticker = $Sticker
@onready var _icon: TextureRect = $Icon
@onready var _shadow: TextureRect = $Icon/Shadow
@onready var _tick: Control = $Tick
@onready var _pill: Control = $Pill
@onready var _pill_name: Label = %PillName


func _ready() -> void:
	_shadow.self_modulate = get_theme_color(&"ink", &"Sticker")
	($Tick/Icon as TextureRect).self_modulate = get_theme_color(&"ink", &"Sticker") # the icon is white


## Shows Socket `index` (counted from 0) of `skill`, and the Support in it, or none for null.
func show_socket(skill: Skill, index: int, held: Modifier) -> void:
	_show(Look.FILLED if held else Look.EMPTY, skill, held.icon if held else null, SOCKET_SIZE, 16)
	support = held
	title = "Socket %d" % (index + 1)
	state = held.title if held else "Empty"
	tooltip_text = "%s: %s" % [title, held.title if held else "empty"]


## Shows `branch` of `skill` as `shown`: UNTAKEN, TAKEN or CLOSED, whose Fork opens at `opens_at`.
## A Branch of a Fork that `follows` a Branch not chosen is small and CLOSED, and says what it follows.
func show_branch(skill: Skill, branch: Branch, shown: Look, opens_at: int, follows: Branch = null) -> void:
	var across := SMALL_BRANCH if follows else BRANCH_SIZE
	_show(shown, skill, branch.icon, across, roundi(across / 2.0))
	title = branch.title
	tooltip_text = title
	if follows:
		state = "Follows %s" % follows.title
		tooltip_text = "%s: follows %s" % [title, follows.title]
		return
	state = {Look.TAKEN: "Taken", Look.UNTAKEN: "", Look.CLOSED: "Closed until Skill level %d" % opens_at}[shown]
	if shown == Look.CLOSED:
		tooltip_text = "%s: closed" % title


## Shows `shown` on a picker tile for `skill`: sunk, with its pill, when it sits in this Skill's
## Socket `in_socket`, or NO_SOCKET. `notes` say why it can't be chosen ("not Projectile").
func show_support(skill: Skill, shown: Modifier, in_socket: int, notes: Array[String]) -> void:
	_show(Look.SUNK if in_socket != NO_SOCKET else Look.TILE, skill, shown.icon, TILE_SIZE, 17)
	support = shown
	_pill.visible = in_socket != NO_SOCKET
	_pill_name.text = "SOCKET %d" % (in_socket + 1)
	title = shown.title
	state = support_state(in_socket, notes)
	tooltip_text = title if state == "" else "%s: %s" % [title, state.left(1).to_lower() + state.substr(1)]


## What a picker tile says of its Support's state: the Socket of this Skill it sits in, or
## NO_SOCKET, then `notes`, as one line starting with a capital ("In Socket 1", "Not Projectile").
static func support_state(in_socket: int, notes: Array[String]) -> String:
	var said: Array[String] = []
	said.assign(notes)
	if in_socket != NO_SOCKET:
		said.push_front("in Socket %d" % (in_socket + 1))
	var line := ", ".join(said)
	return line.left(1).to_upper() + line.substr(1)


## Shows the Support `previewed` in this Socket while its picker is open: at three quarters, or
## at full when it is the one already in it.
func preview(previewed: Modifier) -> void:
	if look == Look.EMPTY or look == Look.FILLED:
		_icon.texture = previewed.icon if previewed else null
		_icon.modulate.a = 1.0 if previewed == support else 0.75
		_previewing = true
		queue_redraw() # an empty Socket's dashes turn white


func _show(shown: Look, skill: Skill, icon: Texture2D, across: float, corner: int) -> void:
	look = shown
	_previewing = false
	custom_minimum_size = Vector2.ONE * across
	size = custom_minimum_size
	var sunk := shown == Look.SUNK
	var icon_across := across * (SUNK_ICON if sunk else ICON)
	_icon.size = Vector2.ONE * icon_across
	_icon.position = (size - _icon.size) / 2.0 - (Vector2(0.0, 3.0) if sunk else Vector2.ZERO)
	_icon.texture = icon
	_icon.modulate = Color.WHITE
	_icon.self_modulate = get_theme_color(&"text_faint" if shown == Look.CLOSED else &"text_muted" if shown == Look.UNTAKEN else &"text", &"Sticker")
	_shadow.visible = shown not in [Look.CLOSED, Look.UNTAKEN]
	_sticker.corner_radius = corner
	_sticker.tilt = tilt
	_sticker.hatched = shown in [Look.FILLED, Look.TAKEN, Look.TILE, Look.SUNK]
	_sticker.edged = shown in [Look.FILLED, Look.TAKEN, Look.TILE]
	_sticker.face_scale = SUNK_FACE if sunk else 1.0
	match shown:
		Look.FILLED, Look.TAKEN, Look.SUNK:
			_sticker.paint_skill(skill)
		Look.TILE:
			_sticker.face_type = &"Sticker"
			_sticker.face = &"indigo"
		Look.UNTAKEN:
			_sticker.face_type = &"Sticker"
			_sticker.face = &"tile"
		Look.EMPTY, Look.CLOSED:
			_sticker.face_type = &"Sticker"
			_sticker.face = &"well"
	_tick.visible = shown == Look.TAKEN
	_pill.visible = false
	queue_redraw()


# The dashed outline of an empty Socket and a closed Fork's Branch: a ring of dashes just inside
# the Ink line, drawn on the Sticker (which sits behind the button).
func _draw() -> void:
	if look not in [Look.EMPTY, Look.CLOSED]:
		return
	var colour := get_theme_color(&"cut_edge" if _previewing else &"text_muted" if look == Look.EMPTY else &"text_faint", &"Sticker")
	var inset := get_theme_constant(&"ink_line", &"Sticker") + DASH_WIDTH / 2.0
	if look == Look.CLOSED:
		var radius := size.x / 2.0 - inset
		var dashes := floori(TAU * radius / (DASH * 2.0))
		for dash in dashes:
			var from := TAU * dash / dashes
			draw_arc(size / 2.0, radius, from, from + TAU / dashes / 2.0, 4, colour, DASH_WIDTH)
		return
	draw_set_transform_matrix(_sticker.drawn_at())
	var area := Rect2(Vector2.ONE * inset, size - Vector2.ONE * inset * 2.0)
	var corners: Array[Vector2] = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
	for side in corners.size():
		draw_dashed_line(corners[side], corners[(side + 1) % corners.size()], colour, DASH_WIDTH, DASH)
