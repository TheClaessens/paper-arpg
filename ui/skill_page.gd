class_name SkillPage
extends Control
## The Skill page (see GLOSSARY.md): a Menu screen for one of the player's Skills, opened from the
## Skill bar view's page button (see PauseMenu), drawn as the developer's frame `frame:5yyi7oxwfb`
## (.scratch/ui-overhaul/spec.md, "Skill page"). Back and the Skill's title head it, and the Points
## pill shows the points left. On the left, the Skill's disc, the Skill level between − and + under
## it, and its Cooldown and Damage. From the disc runs the line: a tick for Skill level 1 (the first Fork's,
## when it opens there), the Sockets, then every Fork of the Skill, from the tick of the Skill level that
## opens it, fanning into one button per Branch. Forks on the line stand on it; the Forks that follow a Branch
## stack down their column, each path in its own lane, and paths that stay apart meet again before the next
## Fork on the line, or end apart. The path the player is on is full size and lit in the Skill's colour as far
## as the Skill level reaches and into each taken Branch; a closed Fork on it is dashed, and a Fork that
## follows a Branch not chosen is small and dashed. The next Skill level to buy shows its cost by its tick, on
## the path, or on every path while none is chosen.
## + spends a point on the Skill level and − gives it back (see Build.raise_skill_level()). Choosing
## a Branch takes it at once, and choosing the taken one empties its Fork (see Build.choose_branch());
## a Branch of a Fork not open refuses and says why: what it follows, or when it opens. The focused
## Branch's caption sits beside it where it covers nothing drawn, or else in the band over the tree.
## Choosing a Socket opens its Socket picker below it, over the dimmed line and tree: one wordless
## tile per Support the player could put there, this Skill's own first, then those that fit, those
## that don't (faded) and copies on other Skills (faded). Choosing one puts it in at once (see
## Build.socket_support()), and choosing the one already there takes it out (Q53).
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

## The disc's size in the content (the safe area less its margin), from the frame; it stands at
## SkillPageLine.DISC_AT, where the line starts.
const DISC := 192.0
## The Forks that follow a Branch stand TREE_CLEAR over the read-out line at the lowest.
const TREE_CLEAR := 8.0
## A tick's number under it.
const NUMBER_GAP := 2.0
## Each Socket's tilt and each picker tile's, in turn: drawn only.
const SOCKET_TILTS: Array[float] = [7.0, -4.0, 3.0]
const TILE_TILTS: Array[float] = [2.0, -3.0, 4.0]
## The line: its Ink under its colour, a closed stretch's dashes, and the ticks.
const INK_WIDTH := 15.0
const LINE_WIDTH := 6.0
const DASHED_WIDTH := 5.0
const DASH := 5.0
const TICK := Vector2(14.0, 38.0)
const TICK_LINE := 3.0
## Where the disc's column ends: the stepper and the stat line stay left of it, and the Socket
## picker and the read-out line start PICKER_CLEAR right of it.
const COLUMN_END := 250.0
## The Socket picker: its tiles in as few columns as keep it SOCKET_CLEAR under its Socket, four
## at least, under its caption, which is as tall as its longest title and state need. It sits
## PICKER_CLEAR right of the disc's column, over the tree.
const PICKER_COLUMNS := 4
const SOCKET_CLEAR := 6.0
const PICKER_PAD := 12.0
const CAPTION_GAP := 14.0
const PICKER_CLEAR := 16.0
## How far the read-out line stops short of the Controller hints.
const READOUT_GAP := 16.0
## The focused Branch's caption: BRANCH_CAPTION_GAP beside it, its words BRANCH_CAPTION_PAD inside,
## and at most BRANCH_CAPTION_MAX wide; a longer one is read out on the read-out line instead.
const BRANCH_CAPTION_GAP := 10.0
const BRANCH_CAPTION_PAD := Vector2(14.0, 8.0)
const BRANCH_CAPTION_MAX := 320.0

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


## Whose Skills it shows. The pause menu hands it its own.
var player: Player

var _skill: Skill # the Skill it shows
var _socket := NO_SOCKET # the Socket whose picker is open
var _by_pointer := false # the last press was a tap or a click, as the pause menu tracks it
var _line: SkillPageLine # where everything on the line stands, as last refreshed
var _entries: Array[Entry] = [] # the picker's tiles, whichever Socket is open, in order
var _columns := PICKER_COLUMNS # the picker's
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
@onready var _branch_caption: Control = %BranchCaption
@onready var _branch_caption_words: Control = %BranchCaption/Words
@onready var _branch_caption_title: Label = %BranchCaptionTitle
@onready var _branch_caption_state: Label = %BranchCaptionState


func _ready() -> void:
	(%Back as Button).pressed.connect(back_pressed.emit)
	_raise.pressed.connect(_raise_level)
	_lower.pressed.connect(_lower_level)
	_scrim.pressed.connect(back)
	for button: Button in [_lower, _raise]:
		button.focus_entered.connect(_read.bind(button.tooltip_text, ""))
	_lines.draw.connect(_draw_lines)
	_lock.text = Build.LOCKED
	_lock_icon.self_modulate = get_theme_color(&"text", &"Sticker")
	_disc.place(SkillPageLine.DISC_AT, DISC)
	# The stat line centred under the disc within its column, and the read-out line right of it.
	_stats.offset_left = 2.0 * SkillPageLine.DISC_AT.x - COLUMN_END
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
	_points.text = str(player.build.points)
	_skill_level.text = str(_skill.skill_level)
	# Faded only for their own reasons, never for the Dungeon lock: a press then says why (Q52).
	_lower.modulate = Color.WHITE if player.build.why_not_lowered(_skill).is_empty() else DIM
	_raise.modulate = Color.WHITE if player.build.why_not_raised(_skill).is_empty() else DIM
	_stats.text = "%s s Cooldown · %s Damage" % [_number(_skill.cooldown), _number(_skill.damage)]
	_lock.visible = not player.build.can_customise
	_lock_icon.visible = _lock.visible
	# Shown only with something to say, and said once inside a Dungeon, by the lock.
	_report.visible = _report.text != "" and not (_lock.visible and _report.text == Build.LOCKED)
	var open := _socket != NO_SOCKET
	# While the picker is open only its tiles take focus (Q54).
	for button: Button in [_lower, _raise]:
		button.focus_mode = FOCUS_NONE if open else FOCUS_ALL
	_entries = _picker_entries()
	_columns = _picker_columns()
	_build_line()
	_build_picker()
	_show_readout()
	_lines.queue_redraw()


## Lays out the line from the disc where SkillPageLine says: tick 1, the Sockets, then every Fork
## with its tick, its cost pill at the next Skill level to buy, and its Branches.
func _build_line() -> void:
	_clear(_tree)
	_branch_caption.visible = false
	_sockets.clear()
	_branches.clear()
	_line = SkillPageLine.new(_skill, _content.size.x, _content.size.y + _readout.offset_top - TREE_CLEAR)
	var forks_from := _line.ticks.size() - _skill.forks.size() # the Forks' ticks come last
	if forks_from > 0: # Skill level 1's tick, unless a Fork opening there has its own
		_add_tick(_line.ticks[0])
	for index in _skill.sockets:
		var button := _add_button()
		button.tilt = SOCKET_TILTS[index % SOCKET_TILTS.size()]
		button.show_socket(_skill, index, _skill.socketed[index])
		button.position = _line.sockets[index] - button.size / 2.0
		button.pressed.connect(_choose_socket.bind(index))
		button.z_index = 1 if index == _socket else 0 # over the scrim, as the Socket being filled
		_sockets.append(button)
	for fork in _skill.forks.size():
		var tick := _line.ticks[forks_from + fork]
		var number := _add_tick(tick)
		for cost in _line.costs:
			if cost.tick == tick:
				_add_cost(cost, number)
		for spot in _line.branches:
			if spot.fork == fork:
				_add_branch(spot)


## A Branch's button at `spot`, with its own caption while it has focus.
func _add_branch(spot: SkillPageLine.BranchSpot) -> void:
	var button := _add_button(false)
	button.focus_entered.connect(_show_branch_caption.bind(button))
	button.focus_exited.connect(_branch_caption.hide)
	button.show_branch(_skill, spot.branch, spot.look, spot.opens, spot.follows)
	button.position = spot.at - button.size / 2.0
	button.theme_type_variation = &"PageButtonRound"
	button.pressed.connect(_choose_branch.bind(spot.fork, spot.branch)) # refused while the Fork is closed
	_branches[spot.branch] = button


## A button of the line, read out while it has focus, and not focusable while the picker is open.
## Placed by its centre once shown, when its size is its kind's.
func _add_button(reads := true) -> SkillPageButton:
	var button: SkillPageButton = ButtonScene.instantiate()
	_tree.add_child(button)
	if reads: # a Branch has its own caption instead
		button.focus_entered.connect(func() -> void: _read(button.title, button.state))
	button.focus_mode = FOCUS_NONE if _socket != NO_SOCKET else FOCUS_ALL
	return button


## Shows the caption of the focused Branch `button` beside it, at the first place that covers
## nothing drawn: above, below, right or left of it, centred or flush with its edges. With no
## such place, or a caption too long, the read-out line reads it out instead.
func _show_branch_caption(button: SkillPageButton) -> void:
	_branch_caption_title.text = button.title
	_branch_caption_state.text = button.state
	_branch_caption_state.visible = button.state != ""
	_branch_caption_words.size = Vector2.ZERO
	var words := _branch_caption_words.get_combined_minimum_size()
	var size := words + BRANCH_CAPTION_PAD * 2.0
	var spot := _branch_caption_spot(button.get_rect(), size) if size.x <= BRANCH_CAPTION_MAX else Vector2.INF
	_branch_caption.visible = spot != Vector2.INF
	_read("" if _branch_caption.visible else button.title, "" if _branch_caption.visible else button.state)
	if _branch_caption.visible:
		_branch_caption.position = spot
		_branch_caption.size = size
		_branch_caption_words.position = BRANCH_CAPTION_PAD
		_branch_caption_words.size = words


## Where a caption `size` big beside `beside` covers nothing drawn, or Vector2.INF.
func _branch_caption_spot(beside: Rect2, size: Vector2) -> Vector2:
	var taken: Array[Rect2] = [Rect2(0.0, 0.0, COLUMN_END, _content.size.y)] # the disc's column
	for control: Control in [%Back, _name, _points_pill, _readout, _hints]:
		if control.visible:
			taken.append(control.get_rect())
	for child in _tree.get_children():
		taken.append((child as Control).get_rect())
	for tick in _line.ticks:
		taken.append(Rect2(tick.at - TICK / 2.0, TICK).grow(TICK_LINE))
	var points := _line.points()
	var bounds := Rect2(Vector2.ZERO, _content.size)
	var middle := beside.get_center() - size / 2.0
	var spots: Array[Vector2] = []
	for y: float in [beside.position.y - BRANCH_CAPTION_GAP - size.y, beside.end.y + BRANCH_CAPTION_GAP]:
		for x: float in [middle.x, beside.position.x, beside.end.x - size.x]:
			spots.append(Vector2(x, y))
	for x: float in [beside.end.x + BRANCH_CAPTION_GAP, beside.position.x - BRANCH_CAPTION_GAP - size.x]:
		for y: float in [middle.y, beside.position.y, beside.end.y - size.y]:
			spots.append(Vector2(x, y))
	# Else in the band over the tree, between the title and the Points pill, as near over it as fits.
	var band := Rect2(_name.get_rect().end.x + BRANCH_CAPTION_GAP, 0.0, 0.0, SkillPageLine.TREE_TOP - BRANCH_CAPTION_GAP)
	band.end.x = _points_pill.position.x - BRANCH_CAPTION_GAP
	spots.append(Vector2(clampf(middle.x, band.position.x, band.end.x - size.x), maxf(0.0, band.end.y - size.y)))
	for spot in spots:
		var rect := Rect2(spot, size)
		if bounds.encloses(rect) and not _covers(rect, taken, points):
			return spot
	return Vector2.INF


## Whether `rect`, with its drawn edge, covers any of `taken`, or comes within the line's Ink of any
## of `points`.
func _covers(rect: Rect2, taken: Array[Rect2], points: PackedVector2Array) -> bool:
	var drawn := rect.grow(BRANCH_CAPTION_GAP / 2.0) # a Sticker's Ink edge is drawn past its rect
	for other in taken:
		if drawn.intersects(other):
			return true
	var near := rect.grow(INK_WIDTH / 2.0)
	for point in points:
		if near.has_point(point):
			return true
	return false


## `tick`'s number under it, faint until its Skill level is reached. Its number.
func _add_tick(tick: SkillPageLine.Tick) -> Label:
	var number := Label.new()
	number.theme_type_variation = &"TickNumber"
	number.text = str(tick.skill_level)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.size = Vector2(TICK.x * 4.0, 0.0)
	number.position = Vector2(tick.at.x - number.size.x / 2.0, tick.at.y + TICK.y / 2.0 + NUMBER_GAP)
	if not tick.reached:
		number.modulate = get_theme_color(&"text_faint", &"Sticker")
	_tree.add_child(number)
	return number


## The Purple pill of `cost` by its tick: what the next Skill level costs, one point. Over the tick,
## or under its tick's `number`; centred on it, but ending at its `before` at the furthest, short of
## its Fork's Branches.
func _add_cost(cost: SkillPageLine.Cost, number: Label) -> void:
	var at := cost.tick.at
	var pill: Control = CostScene.instantiate()
	(pill.get_node(^"Margin/Points") as Label).text = "1 POINT"
	_tree.add_child(pill, true) # readable names, "Cost2" for a second pill
	var size := pill.get_combined_minimum_size()
	var y := at.y - TICK.y / 2.0 - SkillPageLine.COST_GAP - size.y
	if cost.under_number:
		y = number.position.y + number.get_combined_minimum_size().y + SkillPageLine.COST_GAP
	pill.position = Vector2(minf(at.x - size.x / 2.0, cost.before - size.x), y)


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
	for support in player.build.collection:
		if support in listed or support in _skill.socketed:
			continue
		listed.append(support)
		var notes := _notes(support)
		(entries if notes.is_empty() else unfit).append(Entry.new(support, NO_SOCKET, notes))
	entries.append_array(unfit)
	var elsewhere := player.build.socketed_elsewhere(_skill)
	for other in elsewhere:
		for support: Modifier in elsewhere[other]:
			entries.append(Entry.new(support, NO_SOCKET, _notes(support, other)))
	return entries


## The fewest columns, from four, that keep the picker SOCKET_CLEAR under its Socket in two rows
## or more, with its caption read in full: more columns mean fewer rows and fewer caption lines.
## At most as many as fit right of the disc's column; past that the picker rises over its Socket.
func _picker_columns() -> int:
	var room := _content.size.y - (SkillPageLine.LINE_Y + SkillPageButton.SOCKET_SIZE / 2.0 + SOCKET_CLEAR)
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
	var states: Array[String] = [Build.LOCKED]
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
	_show_readout()


## Shows the read-out line while the picker is closed and it has something to say.
func _show_readout() -> void:
	_readout.visible = _socket == NO_SOCKET and (_detail.text != "" or _report.visible or _lock.visible)
	_picker_state.visible = _picker_state.text != ""


## Opens the picker for Socket `index`, or closes it when it is already open for it.
func _choose_socket(index: int) -> void:
	if index == _socket:
		back()
		return
	_socket = index
	_refresh()


## Puts `support` in the open Socket, or takes it out when it is the one there (Q53), then closes the
## picker. A refused change changes nothing; inside a Dungeon the caption says why.
func _choose(support: Modifier) -> void:
	var answer := player.build.unsocket_support(_skill, _socket) if support == _skill.socketed[_socket] \
			else player.build.socket_support(_skill, _socket, support)
	if answer.refusal.is_empty():
		_report.text = "" # what the last change took out may be back in a Socket now
		back()
	elif answer.refusal == Build.LOCKED:
		_picker_state.text = Build.LOCKED # until focus moves
		_picker_state.visible = true


## Takes `branch` in Fork `fork`, or empties the Fork when `branch` is the taken one, then says
## why it was refused, or which Branches it let go of and which Supports stopped fitting, and keeps
## focus on its button.
func _choose_branch(fork: int, branch: Branch) -> void:
	_say(player.build.choose_branch(_skill, fork, null if branch == _skill.chosen[fork] else branch))
	_refresh()
	_branches[branch].grab_focus(_by_pointer)


## Raises the Skill level with a point, or says why it can't.
func _raise_level() -> void:
	_say(player.build.raise_skill_level(_skill))
	_refresh()


## Lowers the Skill level, then says why it can't, or what it took out: the Branches of the Forks
## it closed, and Supports that stopped fitting.
func _lower_level() -> void:
	_say(player.build.lower_skill_level(_skill))
	_refresh()


## Puts the Build's `answer` on the read-out line: why the change was refused, or what it took out.
func _say(answer: Build.Answer) -> void:
	_report.text = answer.refusal if not answer.refusal.is_empty() else Build.took_out(answer)


func _focus_socket(index: int) -> void:
	if index < _sockets.size():
		_sockets[index].grab_focus(_by_pointer)


## Draws the line: the Ink under every open stretch, then the closed stretches' dashes, the open
## ones, the lit ones on top, the ticks and the ring at the end.
func _draw_lines() -> void:
	if _skill == null:
		return
	var ink := get_theme_color(&"ink", &"Sticker")
	var faint := get_theme_color(&"text_faint", &"Sticker")
	var lit := _skill_colour()
	for stretch in _line.stretches:
		if stretch.stroke != SkillPageLine.Stroke.CLOSED:
			_lines.draw_polyline(stretch.points, ink, INK_WIDTH, true)
	for drawn: SkillPageLine.Stroke in [SkillPageLine.Stroke.CLOSED, SkillPageLine.Stroke.OPEN, SkillPageLine.Stroke.LIT]:
		for stretch in _line.stretches:
			if stretch.stroke != drawn:
				continue
			if drawn == SkillPageLine.Stroke.CLOSED:
				_draw_dashes(stretch.points, faint)
			else:
				_lines.draw_polyline(stretch.points, lit if drawn == SkillPageLine.Stroke.LIT else faint, LINE_WIDTH, true)
	for tick in _line.ticks:
		var rect := Rect2(tick.at - TICK / 2.0, TICK)
		_lines.draw_rect(rect.grow(TICK_LINE), ink)
		_lines.draw_rect(rect, get_theme_color(&"cut_edge" if tick.reached else &"text_faint", &"Sticker"))
	for end in _line.ends:
		_lines.draw_circle(end, SkillPageLine.END_RADIUS, get_theme_color(&"well", &"Sticker"))
		_lines.draw_arc(end, SkillPageLine.END_RADIUS, 0.0, TAU, 24, faint, 4.0, true)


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
