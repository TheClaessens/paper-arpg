class_name SkillPage
extends Control
## The Skill page (see GLOSSARY.md): a Menu screen for one of the player's Skills, opened from the
## Skill bar view's page button (see PauseMenu), drawn as the developer's frame `frame:5yyi7oxwfb`
## (.scratch/ui-overhaul/spec.md, "Skill page"). Back and the Skill's title head it, and the Points
## pill shows the points left. On the left, the Skill's disc, the Skill level between − and + under
## it, and its Cooldown and Damage. From the disc runs the line: a tick for Skill level 1, the
## Sockets, then each Fork from the tick of the Skill level that opens it, fanning into one button per
## Branch. The line is lit in the Skill's colour as far as the Skill level reaches and into each
## taken Branch; a closed Fork is dashed, with what opening it costs under its tick.
## + spends a point on the Skill level and − gives it back (see Player.raise_skill_level()). Choosing
## a Branch takes it at once, and choosing the taken one empties its Fork (see Player.choose_branch());
## a closed Fork's Branches refuse. Choosing a Socket opens its Socket picker below it, over the
## dimmed line: one wordless tile per Support the player could put there, this Skill's own first,
## then those that fit, those that don't (faded) and copies on other Skills (faded). Choosing one puts
## it in at once (see Player.socket_support()), and choosing the one already there takes it out (Q53).
## While the picker is closed, the read-out line at the bottom reads out the focused piece, and on
## its right why a change was refused or what it took out, and inside a Dungeon the lock; while it is
## open, its caption reads out the focused tile, and a refused change says why there (Q54). Every
## control stays pressable inside a Dungeon (Q52). On a controller its Controller hints show.

## Back was pressed.
signal back_pressed

const ButtonScene := preload("res://ui/skill_page_button.tscn")
const CostScene := preload("res://ui/skill_page_cost.tscn")
## How a piece that can't be chosen is faded: a tint, not a colour.
const DIM := Color(1.0, 1.0, 1.0, 0.4)
const NO_SOCKET := SkillPageButton.NO_SOCKET

## Where the pieces sit in the content (the safe area less its margin), from the frame, but for
## the line, 38 higher, to leave the Socket picker room for a caption of two lines under its Socket.
const LINE_Y := 278.0
const DISC_AT := Vector2(116.0, LINE_Y)
const DISC := 192.0
## Along the line: the tick for Skill level 1, the first Socket after it, the Sockets apart, and
## from the last Socket to where the first Fork starts.
const FIRST_TICK := 240.0
const FIRST_SOCKET := 124.0
const SOCKET_PITCH := 98.0
const AFTER_SOCKETS := 74.0
## How far a Fork's Branches stand from its start, at most: less when the line would run past the
## content's right edge, short of END_INSET.
const FORK_HALF := 140.0
const END_INSET := 8.0
## A Fork's rows, from the line: three Branches take all, two the outer ones.
const ROWS: Array[float] = [-176.0, 0.0, 176.0]
## Each Socket's tilt and each picker tile's, in turn: drawn only.
const SOCKET_TILTS: Array[float] = [7.0, -4.0, 3.0]
const TILE_TILTS: Array[float] = [2.0, -3.0, 4.0]
## The line: its Ink under its colour, a closed stretch's dashes, a curve's points, the ticks, and
## the ring at its end.
const INK_WIDTH := 15.0
const LINE_WIDTH := 6.0
const DASHED_WIDTH := 5.0
const DASH := 5.0
const CURVE_STEPS := 20
const TICK := Vector2(14.0, 38.0)
const TICK_LINE := 3.0
const END_RADIUS := 10.0
## Where the disc's column ends: the stepper and the stat line stay left of it, and the Socket
## picker and the read-out line start PICKER_CLEAR right of it.
const COLUMN_END := 250.0
## The Socket picker: its tiles in as few columns as keep it SOCKET_CLEAR under its Socket, four
## at least, under its caption, which is as tall as its longest title and state need. It sits
## PICKER_CLEAR right of the disc's column, and the first Fork starts far enough along the line to
## leave it room and PICKER_CLEAR more before its cost pill and Branches.
const PICKER_COLUMNS := 4
const SOCKET_CLEAR := 6.0
## Half the widest cost pill, "2 POINTS": the first Fork's tick stands this far right of the picker.
const COST_HALF := 48.0
const PICKER_PAD := 12.0
const CAPTION_GAP := 14.0
const PICKER_CLEAR := 16.0
## How far the read-out line stops short of the Controller hints.
const READOUT_GAP := 16.0

## One tile of the Socket picker: its Support, the Socket of this Skill it sits in or NO_SOCKET,
## and why it can't be chosen.
class Entry:
	var support: Modifier
	var in_socket: int
	var notes: Array[String]

	func _init(shown: Modifier, socket: int, said: Array[String]) -> void:
		support = shown
		in_socket = socket
		notes = said


## How a stretch of the line is drawn: in the Skill's colour, open (Text faint), or closed (dashed).
enum Stroke { LIT, OPEN, CLOSED }

## Whose Skills it shows. The pause menu hands it its own.
var player: Player

var _skill: Skill # the Skill it shows
var _socket := NO_SOCKET # the Socket whose picker is open
var _by_pointer := false # the last press was a tap or a click, as the pause menu tracks it
var _strokes: Array[Array] = [] # each stretch of the line: its points, then its Stroke
var _ticks: Array[Vector2] = [] # each tick: its x, then 1.0 when its Skill level is reached, else 0.0
var _end := 0.0 # where the line ends
var _entries: Array[Entry] = [] # the picker's tiles, whichever Socket is open, in order
var _columns := PICKER_COLUMNS # the picker's: worked out before the line, which makes room for it
var _sockets: Array[SkillPageButton] = []
var _branches: Dictionary[Branch, SkillPageButton] = {}

@onready var _content: Control = %Content
@onready var _name: Label = %SkillName
@onready var _points: Label = %Points
@onready var _lines: Control = %Lines
@onready var _disc: SkillSlotButton = %Disc
@onready var _skill_level: Label = %SkillLevel
@onready var _raise: Button = %Raise
@onready var _lower: Button = %Lower
@onready var _stats: Label = %Stats
@onready var _points_pill: Control = %Content/PointsPill
@onready var _tree: Control = %Tree
@onready var _readout: Control = %Readout
@onready var _detail: Label = %Detail
@onready var _detail_state: Label = %DetailState
@onready var _report: Label = %Report
@onready var _lock_icon: Control = %LockIcon
@onready var _lock: Label = %Lock
@onready var _scrim: Button = %Scrim
@onready var _picker: Control = %Picker
@onready var _pointer: Control = %Pointer
@onready var _picker_socket: Label = %PickerSocket
@onready var _caption: Control = %Caption
@onready var _picker_title: Label = %PickerTitle
@onready var _picker_state: Label = %PickerState
@onready var _grid: GridContainer = %Grid
@onready var _hints: ControllerHints = %Hints


func _ready() -> void:
	(%Back as Button).pressed.connect(back_pressed.emit)
	_raise.pressed.connect(_raise_level)
	_lower.pressed.connect(_lower_level)
	_scrim.pressed.connect(back)
	for button: Button in [_lower, _raise]:
		button.focus_entered.connect(_read.bind(button.tooltip_text, ""))
	_lines.draw.connect(_draw_lines)
	_lock.text = Player.LOCKED
	_lock_icon.self_modulate = get_theme_color(&"text", &"Sticker")
	_disc.place(DISC_AT, DISC)
	# The stat line centred under the disc within its column, and the read-out line right of it.
	_stats.offset_left = 2.0 * DISC_AT.x - COLUMN_END
	_stats.offset_right = COLUMN_END
	_readout.offset_left = COLUMN_END + PICKER_CLEAR
	_caption.offset_left = PICKER_PAD
	_caption.offset_top = PICKER_PAD
	_caption.offset_right = -PICKER_PAD
	get_viewport().size_changed.connect(_layout)
	_layout()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_by_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_by_pointer = false


## Shows `skill`, with its picker closed, and focuses its first Socket.
func show_skill(skill: Skill) -> void:
	_skill = skill
	_socket = NO_SOCKET
	_report.text = ""
	_read("", "")
	_refresh()
	_focus_socket(0)


## Shows the Controller hints while a controller is the device in use. Handed by the pause menu.
func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER
	# The read-out line runs to the hints, or to the right margin by touch.
	_readout.offset_right = -(_hints.get_combined_minimum_size().x + READOUT_GAP) if _hints.visible else 0.0


## Closes the Socket picker, focusing its Socket again. Whether there was one to close.
func back() -> bool:
	if _socket == NO_SOCKET:
		return false
	var socket := _socket
	_socket = NO_SOCKET
	_refresh()
	_focus_socket(socket)
	return true


## Builds the page again from the Skill as it stands: the disc and stepper, the line, and the picker.
func _refresh() -> void:
	_name.text = _skill.title
	_disc.show_skill(_skill)
	_points.text = str(player.points)
	_skill_level.text = str(_skill.skill_level)
	# Faded only for their own reasons, never for the Dungeon lock: a press then says why (Q52).
	_lower.modulate = Color.WHITE if _skill.skill_level > 1 else DIM
	_raise.modulate = Color.WHITE if player.points > 0 and _skill.skill_level < _skill.highest_skill_level() else DIM
	_stats.text = "%s s Cooldown · %s Damage" % [_number(_skill.cooldown), _number(_skill.damage)]
	_lock.visible = not player.can_customise
	_lock_icon.visible = _lock.visible
	# Shown only with something to say, and said once inside a Dungeon, by the lock.
	_report.visible = _report.text != "" and not (_lock.visible and _report.text == Player.LOCKED)
	var open := _socket != NO_SOCKET
	# While the picker is open only its tiles take focus (Q54).
	for button: Button in [_lower, _raise]:
		button.focus_mode = FOCUS_NONE if open else FOCUS_ALL
	_entries = _picker_entries()
	_columns = _picker_columns()
	_build_line()
	_build_picker()
	_readout.visible = not open
	_lines.queue_redraw()


## Lays out the line from the disc: tick 1, the Sockets, then each Fork the chosen path offers with
## its Branches: a Fork that follows a Branch shows only while that Branch is chosen.
func _build_line() -> void:
	_clear(_tree)
	_strokes.clear()
	_ticks.clear()
	_sockets.clear()
	_branches.clear()
	_add_tick(FIRST_TICK, 1, true)
	var first := FIRST_TICK + FIRST_SOCKET
	for index in _skill.sockets:
		var button := _add_button()
		button.tilt = SOCKET_TILTS[index % SOCKET_TILTS.size()]
		button.show_socket(_skill, index, _skill.socketed[index])
		button.position = Vector2(first + index * SOCKET_PITCH, LINE_Y) - button.size / 2.0
		button.pressed.connect(_choose_socket.bind(index))
		button.z_index = 1 if index == _socket else 0 # over the scrim, as the Socket being filled
		_sockets.append(button)
	var x := first + (_skill.sockets - 1) * SOCKET_PITCH + AFTER_SOCKETS
	var shown: Array[int] = [] # the Forks the chosen path offers, at most one per Skill level
	for fork in _skill.forks.size():
		if _skill.is_offered(fork):
			shown.append(fork)
	var forks := shown.size()
	if forks > 0: # far enough along for the picker to clear the first Fork's Branches and its cost pill
		var picker_end := COLUMN_END + PICKER_CLEAR + _picker_width(_columns) + PICKER_CLEAR
		var clear := picker_end + SkillPageButton.BRANCH_SIZE / 2.0 # where the first Branches may stand
		# The first Fork's Branches stand `half` along, and `half` shrinks as more Forks share the room.
		var right := _content.size.x - END_INSET
		var branches_clear := maxf(clear - FORK_HALF, (2.0 * forks * clear - right) / (2.0 * forks - 1.0))
		# The cost pill gives way first: never so far along that the top Branch meets the Points pill.
		var under_points := _points_pill.position.x - PICKER_CLEAR - SkillPageButton.BRANCH_SIZE / 2.0 - FORK_HALF
		var wanted := maxf(branches_clear, minf(picker_end + COST_HALF, under_points))
		x = maxf(x, minf(wanted, _content.size.x - END_INSET - forks * SkillPageButton.BRANCH_SIZE))
	var half := minf(FORK_HALF, (_content.size.x - END_INSET - x) / (2.0 * maxi(forks, 1)))
	_strokes.append([PackedVector2Array([DISC_AT, Vector2(x, LINE_Y)]), Stroke.LIT])
	var ticked := 1 # the Skill level of the last tick
	for at_fork in forks:
		var fork := shown[at_fork]
		var opens := _skill.forks[fork].skill_level
		var open := _skill.is_open(fork)
		if opens > ticked: # a Fork at a Skill level already ticked follows on without one (Q56)
			_add_tick(x, opens, open)
			if not open:
				_add_cost(x, opens - _skill.skill_level)
			ticked = opens
		var join := x + 2.0 * half
		var onward := at_fork + 1 < forks and _skill.is_open(shown[at_fork + 1])
		var spine := Stroke.LIT if onward else Stroke.OPEN if open else Stroke.CLOSED
		_strokes.append([PackedVector2Array([Vector2(x, LINE_Y), Vector2(join, LINE_Y)]), spine])
		var branches := _skill.forks[fork].branches
		var rows: Array[float] = ROWS.duplicate()
		if branches.size() < ROWS.size(): # two Branches take the outer rows, or below the Points pill
			var top := Rect2(Vector2(x + half, LINE_Y + ROWS[0]) - Vector2.ONE * SkillPageButton.BRANCH_SIZE / 2.0, \
					Vector2.ONE * SkillPageButton.BRANCH_SIZE)
			rows.remove_at(0 if top.intersects(_points_pill.get_rect().grow(PICKER_CLEAR)) else 1)
		for index in branches.size():
			var branch := branches[index]
			var taken := open and _skill.chosen[fork] == branch
			var at := Vector2(x + half, LINE_Y + rows[index])
			var into := Stroke.LIT if taken else Stroke.OPEN if open else Stroke.CLOSED
			_strokes.append([_curve(Vector2(x, LINE_Y), at), into])
			var out := Stroke.LIT if taken and onward else Stroke.OPEN if open else Stroke.CLOSED
			_strokes.append([_curve(at, Vector2(join, LINE_Y)), out])
			var button := _add_button()
			var look := SkillPageButton.Look.TAKEN if taken else SkillPageButton.Look.UNTAKEN if open else SkillPageButton.Look.CLOSED
			button.show_branch(_skill, branch, look, opens)
			button.position = at - button.size / 2.0
			button.theme_type_variation = &"PageButtonRound"
			button.pressed.connect(_choose_branch.bind(fork, branch)) # refused while the Fork is closed
			_branches[branch] = button
		x = join
	_end = x


## A button of the line, read out while it has focus, and not focusable while the picker is open.
## Placed by its centre once shown, when its size is its kind's.
func _add_button() -> SkillPageButton:
	var button: SkillPageButton = ButtonScene.instantiate()
	_tree.add_child(button)
	button.focus_entered.connect(func() -> void: _read(button.title, button.state))
	button.focus_mode = FOCUS_NONE if _socket != NO_SOCKET else FOCUS_ALL
	return button


## A Skill level's tick at `x`, with its number above it, faint until the Skill level is `reached`.
func _add_tick(x: float, skill_level: int, reached: bool) -> void:
	_ticks.append(Vector2(x, 1.0 if reached else 0.0))
	var number := Label.new()
	number.theme_type_variation = &"TickNumber"
	number.text = str(skill_level)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.size = Vector2(TICK.x * 4.0, 0.0)
	number.position = Vector2(x - number.size.x / 2.0, LINE_Y - TICK.y / 2.0 - 40.0)
	if not reached:
		number.modulate = get_theme_color(&"text_faint", &"Sticker")
	_tree.add_child(number)


## The Purple pill under a closed Fork's tick: how many points opening it costs.
func _add_cost(x: float, points: int) -> void:
	var pill: Control = CostScene.instantiate()
	(pill.get_node(^"Margin/Points") as Label).text = "%d POINT%s" % [points, "" if points == 1 else "S"]
	_tree.add_child(pill, true) # readable names, "Cost2" for a second pill
	pill.position = Vector2(x - pill.get_combined_minimum_size().x / 2.0, LINE_Y + TICK.y / 2.0 + 8.0)


## The Socket picker for the open Socket: its tiles, its size and place right of the disc's column,
## its pointer at the Socket, and focus on the tile of the Support in it, else the first from the
## collection that fits, else the first.
func _build_picker() -> void:
	_clear(_grid)
	var open := _socket != NO_SOCKET
	_scrim.visible = open
	_picker.visible = open
	if not open:
		return
	_picker_socket.text = "SOCKET %d" % (_socket + 1)
	var tiles: Array[SkillPageButton] = []
	for entry in _entries:
		tiles.append(_add_tile(entry))
	_grid.columns = _columns
	var caption := _caption_height(_columns)
	_caption.offset_bottom = PICKER_PAD + caption
	_picker.size = Vector2(_picker_width(_columns), _picker_height(_columns))
	_picker.position = Vector2(COLUMN_END + PICKER_CLEAR, _content.size.y - _picker.size.y)
	var under := _sockets[_socket].position.x + _sockets[_socket].size.x / 2.0
	_pointer.position.x = clampf(under - _picker.position.x - _pointer.size.x / 2.0, PICKER_PAD, \
			_picker.size.x - PICKER_PAD - _pointer.size.x) # on the plate, wherever the Socket is
	_grid.position = Vector2(PICKER_PAD, PICKER_PAD + caption + CAPTION_GAP)
	_focus_tile(tiles)


## The picker's tiles: this Skill's own Supports, each in the Socket it sits in, then each copy in
## the collection once, those that fit before those that don't (Q58), then each copy on another
## Skill, which can't be chosen until it is taken out there.
func _picker_entries() -> Array[Entry]:
	var entries: Array[Entry] = []
	for index in _skill.sockets:
		if _skill.socketed[index]:
			entries.append(Entry.new(_skill.socketed[index], index, []))
	var listed: Array[Modifier] = []
	var unfit: Array[Entry] = []
	for support in player.supports:
		if support in listed or support in _skill.socketed:
			continue
		listed.append(support)
		var notes := _notes(support)
		(entries if notes.is_empty() else unfit).append(Entry.new(support, NO_SOCKET, notes))
	entries.append_array(unfit)
	var elsewhere := player.socketed_elsewhere(_skill)
	for other in elsewhere:
		for support: Modifier in elsewhere[other]:
			entries.append(Entry.new(support, NO_SOCKET, _notes(support, other)))
	return entries


## The fewest columns, from four, that keep the picker SOCKET_CLEAR under its Socket in two rows
## or more, with its caption read in full: more columns mean fewer rows and fewer caption lines.
## At most as many as fit right of the disc's column; past that the picker rises over its Socket.
func _picker_columns() -> int:
	var room := _content.size.y - (LINE_Y + SkillPageButton.SOCKET_SIZE / 2.0 + SOCKET_CLEAR)
	var columns := PICKER_COLUMNS
	while _picker_height(columns) > room \
			and COLUMN_END + PICKER_CLEAR + _picker_width(columns + 1) <= _content.size.x:
		columns += 1
	return columns


## How tall the picker is with its tiles in `columns`.
func _picker_height(columns: int) -> float:
	var rows := maxi(ceili(_entries.size() / float(columns)), 1)
	var gap := float(_grid.get_theme_constant(&"v_separation"))
	return PICKER_PAD * 2.0 + _caption_height(columns) + CAPTION_GAP \
			+ rows * SkillPageButton.TILE_SIZE + (rows - 1) * gap


## How tall the caption stands at the width of `columns`: as the longest title and the longest
## state among the tiles need, and the Dungeon lock, so nothing moves as focus does.
func _caption_height(columns: int) -> float:
	var titles: Array[String] = []
	var states: Array[String] = [Player.LOCKED]
	for entry in _entries:
		titles.append(entry.support.title)
		states.append(SkillPageButton.support_state(entry.in_socket, entry.notes))
	var inside := _picker_width(columns) - PICKER_PAD * 2.0
	return _tallest(_picker_title, titles, inside) + _caption.get_theme_constant(&"separation") \
			+ _tallest(_picker_state, states, inside)


## How wide the picker is with `columns` of tiles.
func _picker_width(columns: int) -> float:
	var gap := float(_grid.get_theme_constant(&"h_separation"))
	return columns * SkillPageButton.TILE_SIZE + (columns - 1) * gap + PICKER_PAD * 2.0


## How tall `label` stands at `width` with the longest of `texts`, wrapped.
func _tallest(label: Label, texts: Array[String], width: float) -> float:
	label.size.x = width
	var tallest := 0.0
	for text in texts:
		label.text = text
		tallest = maxf(tallest, label.get_minimum_size().y)
	return tallest


## Focuses the tile of the Support in the open Socket, else the first from the collection that
## fits, else the first.
func _focus_tile(tiles: Array[SkillPageButton]) -> void:
	if tiles.is_empty():
		_read("", "")
		return
	var focused := tiles[0]
	for tile in tiles:
		if tile.support == _skill.socketed[_socket]:
			focused = tile
			break
	if focused.support != _skill.socketed[_socket]:
		for tile in tiles:
			if tile.state == "": # a tile with nothing to say is one that fits
				focused = tile
				break
	focused.grab_focus(_by_pointer)


## A tile of the picker for `entry`'s Support, sunk with its pill when it sits in this Skill's
## Socket, faded when its notes say why it can't be chosen.
func _add_tile(entry: Entry) -> SkillPageButton:
	var support := entry.support
	var tile: SkillPageButton = ButtonScene.instantiate()
	tile.tilt = TILE_TILTS[_grid.get_child_count() % TILE_TILTS.size()]
	_grid.add_child(tile)
	tile.show_support(_skill, support, entry.in_socket, entry.notes)
	tile.focus_entered.connect(func() -> void:
		_read(tile.title, tile.state)
		_sockets[_socket].preview(support))
	tile.pressed.connect(_choose.bind(support)) # refused when it doesn't fit or sits elsewhere
	if not entry.notes.is_empty():
		tile.modulate = DIM
	return tile


## Why `support` can't be chosen here: where it sits if `on` another Skill, then the tags it lacks.
func _notes(support: Modifier, on: Skill = null) -> Array[String]:
	var notes: Array[String] = []
	if on:
		notes.append("on %s" % on.title)
	var lacking := _skill.fits(support)
	if not lacking.is_empty():
		notes.append("not %s" % ", ".join(lacking))
	return notes


## Reads out the focused piece: on the picker's caption while it is open, else on the read-out line.
func _read(title: String, state: String) -> void:
	var open := _socket != NO_SOCKET
	(_picker_title if open else _detail).text = title
	(_picker_state if open else _detail_state).text = state
	_detail_state.visible = _detail_state.text != ""
	_picker_state.visible = _picker_state.text != ""


## Opens the picker for Socket `index`, or closes it when it is already open for it.
func _choose_socket(index: int) -> void:
	if index == _socket:
		back()
		return
	_socket = index
	_refresh()


## Puts `support` in the open Socket, or takes it out when it is the one there (Q53), then closes the
## picker. A change the player refuses changes nothing; inside a Dungeon the caption says why.
func _choose(support: Modifier) -> void:
	var done := player.unsocket_support(_skill, _socket) if support == _skill.socketed[_socket] \
			else player.socket_support(_skill, _socket, support)
	if done:
		_report.text = "" # what the last change took out may be back in a Socket now
		back()
	elif not player.can_customise:
		_picker_state.text = Player.LOCKED # until focus moves
		_picker_state.visible = true


## Takes `branch` in Fork `fork`, or empties the Fork when `branch` is the taken one, then says
## which Branches it let go of and which Supports stopped fitting, and keeps focus on its button.
## A refused change changes nothing.
func _choose_branch(fork: int, branch: Branch) -> void:
	var before: Array[Branch] = []
	before.assign(_skill.chosen) # a copy
	var out := player.choose_branch(_skill, fork, null if branch == _skill.chosen[fork] else branch)
	_report.text = Player.took_out(Player.let_go(_skill, before, fork), out)
	_refresh()
	_branches[branch].grab_focus(_by_pointer)


## Raises the Skill level with a point, or says why it can't (see Player.why_not_raised()).
func _raise_level() -> void:
	_report.text = "" if player.raise_skill_level(_skill) else player.why_not_raised(_skill)
	_refresh()


## Lowers the Skill level, then says what it took out: the Branches of the Forks it closed, and
## Supports that stopped fitting.
func _lower_level() -> void:
	var lowered := player.lower_skill_level(_skill)
	_report.text = Player.took_out(lowered.branches, lowered.supports) if lowered else ""
	_refresh()


func _focus_socket(index: int) -> void:
	if index < _sockets.size():
		_sockets[index].grab_focus(_by_pointer)


## Points along a curve from `from` to `to` that leaves and arrives level, as the frame's lines do.
static func _curve(from: Vector2, to: Vector2) -> PackedVector2Array:
	var reach := Vector2((to.x - from.x) / 2.0, 0.0)
	var points := PackedVector2Array()
	for step in CURVE_STEPS + 1:
		points.append(from.bezier_interpolate(from + reach, to - reach, to, step / float(CURVE_STEPS)))
	return points


## Draws the line: the Ink under every open stretch, then the closed stretches' dashes, the open
## ones, the lit ones on top, the ticks and the ring at the end.
func _draw_lines() -> void:
	if _skill == null:
		return
	var ink := get_theme_color(&"ink", &"Sticker")
	var faint := get_theme_color(&"text_faint", &"Sticker")
	var lit := _skill_colour()
	for stroke in _strokes:
		if stroke[1] != Stroke.CLOSED:
			_lines.draw_polyline(stroke[0] as PackedVector2Array, ink, INK_WIDTH, true)
	for drawn: Stroke in [Stroke.CLOSED, Stroke.OPEN, Stroke.LIT]:
		for stroke in _strokes:
			var points := stroke[0] as PackedVector2Array
			if stroke[1] != drawn:
				continue
			if drawn == Stroke.CLOSED:
				_draw_dashes(points, faint)
			else:
				_lines.draw_polyline(points, lit if drawn == Stroke.LIT else faint, LINE_WIDTH, true)
	for tick in _ticks:
		var rect := Rect2(Vector2(tick.x, LINE_Y) - TICK / 2.0, TICK)
		_lines.draw_rect(rect.grow(TICK_LINE), ink)
		_lines.draw_rect(rect, get_theme_color(&"cut_edge" if tick.y > 0.0 else &"text_faint", &"Sticker"))
	_lines.draw_circle(Vector2(_end, LINE_Y), END_RADIUS, get_theme_color(&"well", &"Sticker"))
	_lines.draw_arc(Vector2(_end, LINE_Y), END_RADIUS, 0.0, TAU, 24, faint, 4.0, true)


## Dashes along `points`, measured along the whole of it so they keep their spacing round a curve.
func _draw_dashes(points: PackedVector2Array, colour: Color) -> void:
	var along := 0.0
	for index in points.size() - 1:
		var from := points[index]
		var to := points[index + 1]
		var length := from.distance_to(to)
		var at := 0.0
		while at < length:
			var into := fmod(along + at, DASH * 3.0) # a dash, then twice its length clear
			var left := (DASH - into) if into < DASH else (DASH * 3.0 - into)
			var end := minf(at + left, length)
			if into < DASH:
				_lines.draw_line(from.lerp(to, at / length), from.lerp(to, end / length), colour, DASHED_WIDTH, true)
			at = end
		along += length


## The Skill's colour, as its slot shows it: the SkillColour named after its scene, or Indigo.
func _skill_colour() -> Color:
	var named := StringName(_skill.scene_file_path.get_file().get_basename())
	return get_theme_color(named, &"SkillColour") if has_theme_color(named, &"SkillColour") \
			else get_theme_color(&"indigo", &"Sticker")


## `value` to one decimal, without ".0" when it is whole: "4", "0.5".
static func _number(value: float) -> String:
	return ("%.1f" % value).trim_suffix(".0")


func _clear(container: Control) -> void:
	for old in container.get_children():
		container.remove_child(old)
		old.queue_free()


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_content.position = inside.position
	_content.size = inside.size
	_scrim.position = -inside.position # over the whole screen
	_scrim.size = size
	if _skill:
		_refresh()
