class_name SkillPage
extends Control
## The Skill page (see GLOSSARY.md): a Menu screen for one of the player's Skills, opened from the
## Skill bar view's page button (see PauseMenu). Back and the Skill's title head it, and the Points
## pill shows the points left. The Skill panel, on the left, shows the Skill's colour disc, its
## title, the slot it sits in, its Skill level between − and +, and its Cooldown and Damage. +
## spends a point on its Skill level and − gives it back (see Player.raise_skill_level()). In the
## middle, the Sockets, then each Fork with its Branches: choosing a Branch in an open Fork chooses
## it at once, and choosing the chosen one empties the Fork (see Player.choose_branch()); a closed
## Fork is faded, captioned with the Skill level that opens it. Choosing a Socket opens its list
## in the right-hand column: Empty first, then each Support the player can put there, faded when
## it doesn't fit, then faded copies on other Skills. Choosing one puts it in at once (see
## Player.socket_support()), and Empty takes it out. With no Socket chosen, the column shows the
## Supports in no Socket, which do nothing until a Socket is chosen (Q50). A faded tile still takes
## focus. The read-out line at the bottom reads out the focused tile in full, the reason included,
## on its left; on its right, why a change was refused or what it took out, and inside a Dungeon
## the lock. Every control stays pressable inside a Dungeon, and a refused change says why (Q52).
## On a controller its Controller hints show: A "Select", B "Back".

## Back was pressed.
signal back_pressed

const PageTileScene := preload("res://ui/skill_page_tile.tscn")
## How a tile or button that can't be chosen is faded: a tint, not a colour.
const DIM := Color(1.0, 1.0, 1.0, 0.4)
const NO_SOCKET := -1
## Where the colour disc's centre sits in the Skill panel, and how wide it is.
const DISC_AT := Vector2(64.0, 66.0)
const DISC := 97.0

## Whose Skills it shows. The pause menu hands it its own.
var player: Player

var _skill: Skill # the Skill it shows
var _socket := NO_SOCKET # the Socket whose list is open
var _by_pointer := false # the last press was a tap or a click, as the pause menu tracks it

@onready var _content: Control = %Content
@onready var _name: Label = %SkillName
@onready var _points: Label = %Points
@onready var _disc: SkillSlotButton = %Disc
@onready var _title: Label = %SkillTitle
@onready var _slot_chip: Control = %SlotChip
@onready var _slot_name: Label = %SlotName
@onready var _skill_level: Label = %SkillLevel
@onready var _raise: Button = %Raise
@onready var _lower: Button = %Lower
@onready var _cooldown: Label = %Cooldown
@onready var _damage: Label = %Damage
@onready var _sockets: GridContainer = %Sockets
@onready var _forks: VBoxContainer = %Forks
@onready var _list_title: Label = %ListTitle
@onready var _list_caption: Label = %ListCaption
@onready var _supports: GridContainer = %Supports
@onready var _scroll: ScrollContainer = %Scroll
@onready var _detail_token: Control = %DetailToken
@onready var _detail: Label = %Detail
@onready var _report: Label = %Report
@onready var _lock_icon: Control = %LockIcon
@onready var _lock: Label = %Lock
@onready var _hints: ControllerHints = %Hints


func _ready() -> void:
	(%Back as Button).pressed.connect(back_pressed.emit)
	_raise.pressed.connect(_raise_level)
	_lower.pressed.connect(_lower_level)
	_lock.text = Player.LOCKED
	_lock_icon.self_modulate = get_theme_color(&"text", &"Sticker")
	_disc.place(DISC_AT, DISC)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_by_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_by_pointer = false


## Shows `skill`, with no Socket chosen, and focuses its first Socket.
func show_skill(skill: Skill) -> void:
	_skill = skill
	_socket = NO_SOCKET
	_report.text = ""
	_detail.text = ""
	_detail_token.hide()
	_refresh()
	_focus_socket(0)


## Shows the Controller hints while a controller is the device in use. Handed by the pause menu.
func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER


## Closes the Socket's list, focusing its Socket again. Whether there was one to close.
func back() -> bool:
	if _socket == NO_SOCKET:
		return false
	var socket := _socket
	_socket = NO_SOCKET
	_refresh()
	_focus_socket(socket)
	return true


## Builds the page again from the Skill as it stands: the panel, the Sockets, the Forks and the
## right-hand column.
func _refresh() -> void:
	_name.text = _skill.title
	_title.text = _skill.title
	_disc.show_skill(_skill)
	var slot := _slot_of(_skill)
	_slot_chip.visible = slot != -1
	if slot != -1:
		_slot_name.text = SkillBarView.slot_tag(slot)
	_points.text = str(player.points)
	_skill_level.text = str(_skill.skill_level)
	# Faded only for their own reasons, never for the Dungeon lock: a press then says why (Q52).
	_lower.modulate = Color.WHITE if _skill.skill_level > 1 else DIM
	_raise.modulate = Color.WHITE if player.points > 0 and _skill.skill_level < _skill.highest_skill_level() else DIM
	_cooldown.text = "%s s" % _number(_skill.cooldown)
	_damage.text = _number(_skill.damage)
	_lock.visible = not player.can_customise
	_lock_icon.visible = _lock.visible
	# Shown only with something to say, so it leaves the focused tile's reading the whole line, and
	# said once inside a Dungeon, by the lock. A long one shares the line, ending in "…".
	_report.visible = _report.text != "" and not (_lock.visible and _report.text == Player.LOCKED)
	_clear(_sockets)
	for index in _skill.sockets:
		var held := _skill.socketed[index]
		var tile := _add_tile(_sockets, "Socket %d: %s" % [index + 1, held.title if held else "empty"])
		tile.show_socket(index, held, index == _socket)
		tile.pressed.connect(_choose_socket.bind(index))
	_clear(_forks)
	for fork in _skill.forks.size():
		_add_fork(fork)
	_clear(_supports)
	_list_title.text = "Collection" if _socket == NO_SOCKET else "Socket %d" % (_socket + 1)
	_list_caption.visible = _socket != NO_SOCKET
	if _socket == NO_SOCKET:
		for support in player.supports: # to look at until a Socket is chosen (Q50)
			_add_tile(_supports, support.title).show_support(support, false)
		return
	var held := _skill.socketed[_socket]
	var empty := _add_tile(_supports, "Empty")
	empty.show_empty(held == null)
	empty.pressed.connect(_choose.bind(null))
	# Each Support the player can put here once: from the collection or the Skill's other Socket.
	var listed: Array[Modifier] = []
	for support: Modifier in _skill.socketed + player.supports:
		if support == null or support in listed:
			continue
		listed.append(support)
		var lacking := _skill.fits(support)
		var tile := _add_tile(_supports, _reading(support, lacking))
		tile.show_support(support, support == held)
		tile.pressed.connect(_choose.bind(support)) # refused when it doesn't fit
		if not lacking.is_empty():
			tile.modulate = DIM
	# Each copy on another Skill, which can't be chosen until it is taken out there.
	var elsewhere := player.socketed_elsewhere(_skill)
	for other in elsewhere:
		for support: Modifier in elsewhere[other]:
			var tile := _add_tile(_supports, _reading(support, _skill.fits(support), other))
			tile.show_support(support, false)
			tile.modulate = DIM


## Fork `fork`: its heading, captioned with how it is chosen or the Skill level that opens it, then
## its Branches, faded while it is closed.
func _add_fork(fork: int) -> void:
	var open := _skill.is_open(fork)
	var group := VBoxContainer.new()
	group.theme_type_variation = &"PageGroup"
	_forks.add_child(group)
	var head := HBoxContainer.new()
	group.add_child(head)
	var heading := Label.new()
	heading.theme_type_variation = &"TitleLabel"
	heading.text = "Fork %d" % (fork + 1)
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(heading)
	var caption := Label.new()
	caption.theme_type_variation = &"CaptionLabel"
	caption.text = "Choose one Branch" if open else "Closed until Skill level %d" % _skill.forks[fork].skill_level
	caption.size_flags_vertical = SIZE_SHRINK_END
	head.add_child(caption)
	var branches := GridContainer.new()
	branches.columns = _sockets.columns
	group.add_child(branches)
	for branch in _skill.forks[fork].branches:
		var tile := _add_tile(branches, branch.title if open else "%s: closed" % branch.title)
		tile.show_branch(branch, branch == _skill.chosen[fork])
		tile.pressed.connect(_choose_branch.bind(fork, branch)) # refused while the Fork is closed
		if not open:
			tile.modulate = DIM


## A tile in `grid`, read out in full as `reading` on the read-out line while it has focus.
func _add_tile(grid: GridContainer, reading: String) -> SkillPageTile:
	var tile: SkillPageTile = PageTileScene.instantiate()
	tile.tooltip_text = reading
	grid.add_child(tile)
	tile.focus_entered.connect(func() -> void:
		_detail.text = reading
		_detail_token.visible = tile.support != null)
	return tile


## The slot `skill` sits in on the player's Skill bar, or -1 when it is in none.
func _slot_of(skill: Skill) -> int:
	for slot in SkillBar.SLOTS:
		if player.skill_bar.skill_in(slot) == skill:
			return slot
	return -1


## `value` to one decimal, without ".0" when it is whole: "4", "0.5".
static func _number(value: float) -> String:
	return ("%.1f" % value).trim_suffix(".0")


## A Support as its tile reads out: its title, then where it sits if `on` another Skill, then the
## tags it lacks for this Skill.
static func _reading(support: Modifier, lacking: Array[StringName], on: Skill = null) -> String:
	var notes: Array[String] = []
	if on:
		notes.append("on %s" % on.title)
	if not lacking.is_empty():
		notes.append("not %s" % ", ".join(lacking))
	return support.title if notes.is_empty() else "%s: %s" % [support.title, ", ".join(notes)]


## Opens the list for Socket `index`, or closes it when it is already open for it.
func _choose_socket(index: int) -> void:
	if index == _socket:
		back()
		return
	_socket = index
	_refresh()
	(_supports.get_child(0) as Control).grab_focus(_by_pointer)
	# Focus lands before the new tiles are laid out, which scrolls the list off its top.
	_scroll.set_deferred(&"scroll_vertical", 0)


## Puts `support` in the chosen Socket, or empties it for null, then closes its list. A
## change the player refuses (inside a Dungeon, or a Support that doesn't fit) changes nothing here
## either.
func _choose(support: Modifier) -> void:
	var done := player.socket_support(_skill, _socket, support) if support else player.unsocket_support(_skill, _socket)
	if done:
		_report.text = "" # what the last change took out may be back in a Socket now
		back()


## Chooses `branch` in Fork `fork`, or empties the Fork when `branch` is the chosen one, then says
## which Supports stopped fitting and keeps focus on the tile. A refused change changes nothing.
func _choose_branch(fork: int, branch: Branch) -> void:
	var out := player.choose_branch(_skill, fork, null if branch == _skill.chosen[fork] else branch)
	_report.text = Player.took_out([], out)
	_refresh()
	var tiles := _forks.get_child(fork).get_child(1) # each Fork is its heading, then its Branches
	(tiles.get_child(_skill.forks[fork].branches.find(branch)) as Control).grab_focus(_by_pointer)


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
	if index < _sockets.get_child_count():
		(_sockets.get_child(index) as Control).grab_focus(_by_pointer)


func _clear(container: Container) -> void:
	for old in container.get_children():
		container.remove_child(old)
		old.queue_free()


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_content.position = inside.position
	_content.size = inside.size
