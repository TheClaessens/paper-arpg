class_name SkillPage
extends PanelContainer
## The Skill page (see GLOSSARY.md): one of the player's Skills, its Skill level, Forks and Sockets,
## opened from the Skill drawer (see PauseMenu). Previous and Next, or LB and RB, step through every
## Skill the player has, and the list of them on the left shows any one of them. Raise spends a
## point on its Skill level and Lower gives it back (see Player.raise_skill_level()). Choosing a
## Branch in an open Fork chooses it at once, and choosing the chosen one empties the Fork (see
## Player.choose_branch()). A line says what a change took out: the Branches lowering cleared,
## and Supports that stopped fitting. Choosing a Socket lists the player's Supports beside the
## Sockets: choosing one there puts it in at once (see
## Player.socket_support()), and the Empty tile takes it out. A Support that
## doesn't fit, or whose copy sits on another Skill, is listed dimmed and can't be chosen; its
## tile still takes focus, and the line at the bottom reads out the focused tile in full, the
## reason included. Inside a Dungeon the page opens to look only, and says so. Its look is its
## own Theme's, ui/theme/clean.tres; its tiles are the flat Skill tiles of skill_page_tile.tscn.

const SkillTileScene := preload("res://ui/skill_page_tile.tscn")
## How a tile that can't be chosen is dimmed: a tint, not a colour.
const DIM := Color(1.0, 1.0, 1.0, 0.4)
const NO_SOCKET := -1

## Whose Skills it shows. The pause menu hands it its own.
var player: Player

var _skill: Skill # the Skill it shows
var _socket := NO_SOCKET # the Socket whose Supports are listed
var _by_pointer := false # the last press was a tap or a click, as the pause menu tracks it

@onready var _skills: VBoxContainer = %Skills
@onready var _name: Label = %SkillName
@onready var _lock: Label = %Lock
@onready var _skill_level: Label = %SkillLevel
@onready var _character_level: Label = %CharacterLevel
@onready var _forks: VBoxContainer = %Forks
@onready var _report: Label = %Report
@onready var _sockets: GridContainer = %Sockets
@onready var _list_title: Label = %ListTitle
@onready var _supports: GridContainer = %Supports
@onready var _detail: Label = %Detail


func _ready() -> void:
	(%Previous as Button).pressed.connect(step.bind(-1))
	(%Next as Button).pressed.connect(step.bind(1))
	(%Raise as Button).pressed.connect(_raise)
	(%Lower as Button).pressed.connect(_lower)
	_lock.text = Player.LOCKED


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_by_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_by_pointer = false


## Shows `skill`, with no Supports listed, and focuses its first Socket.
func show_skill(skill: Skill) -> void:
	_skill = skill
	_socket = NO_SOCKET
	_report.text = ""
	_list_skills()
	_refresh()
	_focus_socket(0)


## Shows the Skill `by` places on in the player's Skills, round from the last to the first.
func step(by: int) -> void:
	var skills := player.skills
	show_skill(skills[posmod(skills.find(_skill) + by, skills.size())])


## Closes the list of Supports, focusing its Socket again. Whether there was one to close.
func back() -> bool:
	if _socket == NO_SOCKET:
		return false
	var socket := _socket
	_socket = NO_SOCKET
	_refresh()
	_focus_socket(socket)
	return true


## Builds the page again from the Skill as it stands: its Skill level, its Forks, its Sockets, and
## the list of Supports for the chosen one.
func _refresh() -> void:
	_name.text = _skill.title
	_lock.visible = not player.can_customise
	_report.visible = not (_lock.visible and _report.text == Player.LOCKED) # said once, by the lock
	_skill_level.text = "Skill level %d. Points left: %d" % [_skill.skill_level, player.points]
	_character_level.text = player.character_level_line()
	_clear(_forks)
	for fork in _skill.forks.size():
		var opens_at := _skill.forks[fork].skill_level
		var open := _skill.is_open(fork)
		var heading := Label.new()
		heading.theme_type_variation = &"CaptionLabel"
		heading.text = "Fork %d" % (fork + 1) if open else "Fork %d: closed until Skill level %d" % [fork + 1, opens_at]
		_forks.add_child(heading)
		var branches := GridContainer.new()
		branches.columns = _sockets.columns
		_forks.add_child(branches)
		for branch in _skill.forks[fork].branches:
			var tile := _add_tile(branches, branch, branch == _skill.chosen[fork], branch.title if open else "%s: closed" % branch.title)
			tile.pressed.connect(_choose_branch.bind(fork, branch)) # refused while the Fork is closed
			if not open:
				tile.modulate = DIM
	_clear(_sockets)
	for index in _skill.sockets:
		var support := _skill.socketed[index]
		var tile := _add_tile(_sockets, support, index == _socket, "Socket %d: %s" % [index + 1, support.title if support else "empty"])
		tile.pressed.connect(_choose_socket.bind(index))
	_clear(_supports)
	_list_title.text = "Collection" if _socket == NO_SOCKET else "Socket %d" % (_socket + 1)
	_supports.visible = _socket != NO_SOCKET
	if _socket == NO_SOCKET:
		return
	var held := _skill.socketed[_socket]
	_add_tile(_supports, null, held == null, "Empty").pressed.connect(_choose.bind(null))
	# Each Support the player can put here once: from the collection or the Skill's other Socket.
	var listed: Array[Modifier] = []
	for support: Modifier in _skill.socketed + player.supports:
		if support == null or support in listed:
			continue
		listed.append(support)
		var lacking := _skill.fits(support)
		var tile := _add_tile(_supports, support, support == held, _reading(support, lacking))
		tile.pressed.connect(_choose.bind(support)) # refused when it doesn't fit
		if not lacking.is_empty():
			tile.modulate = DIM
	# Each copy on another Skill, which can't be chosen until it is taken out there.
	var elsewhere := player.socketed_elsewhere(_skill)
	for other in elsewhere:
		for support: Modifier in elsewhere[other]:
			_add_tile(_supports, support, false, _reading(support, _skill.fits(support), other)).modulate = DIM


## One button per Skill the player has, with its icon, the shown one marked as chosen: choosing one
## shows it, as Previous and Next do.
func _list_skills() -> void:
	_clear(_skills)
	for skill in player.skills:
		var button := Button.new()
		button.text = skill.title
		button.icon = skill.icon
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = get_theme_constant(&"touch_target", &"Clean")
		button.theme_type_variation = &"ChosenButton" if skill == _skill else &""
		button.pressed.connect(show_skill.bind(skill))
		_skills.add_child(button)


## A tile in `grid` for `item`, a Branch or a Support, or the Empty tile for null, read out in full
## as `reading`.
func _add_tile(grid: GridContainer, item: Resource, current: bool, reading: String) -> SkillTile:
	var tile: SkillTile = SkillTileScene.instantiate()
	tile.tooltip_text = reading
	grid.add_child(tile)
	if item is Branch:
		tile.show_branch(item as Branch, current)
	elif item is Modifier:
		tile.show_support(item as Modifier, current)
	else:
		tile.show_skill(null, current)
	tile.focus_entered.connect(func() -> void: _detail.text = reading)
	return tile


## A Support as its tile reads out: its title, then where it sits if `on` another Skill, then the
## tags it lacks for this Skill.
static func _reading(support: Modifier, lacking: Array[StringName], on: Skill = null) -> String:
	var notes: Array[String] = []
	if on:
		notes.append("on %s" % on.title)
	if not lacking.is_empty():
		notes.append("not %s" % ", ".join(lacking))
	return support.title if notes.is_empty() else "%s: %s" % [support.title, ", ".join(notes)]


## Lists the Supports for Socket `index`, or closes the list when it is already open for it.
func _choose_socket(index: int) -> void:
	if index == _socket:
		back()
		return
	_socket = index
	_refresh()
	(_supports.get_child(0) as Control).grab_focus(_by_pointer)


## Puts `support` in the listed Socket, or empties it for null, then closes the list. A change the
## player refuses (inside a Dungeon, or a Support that doesn't fit) changes nothing here either.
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
	var tiles := _forks.get_child(fork * 2 + 1) # each Fork is its heading, then its Branches
	(tiles.get_child(_skill.forks[fork].branches.find(branch)) as Control).grab_focus(_by_pointer)


## Raises the Skill level with a point, or says why it can't (see Player.why_not_raised()).
func _raise() -> void:
	_report.text = "" if player.raise_skill_level(_skill) else player.why_not_raised(_skill)
	_refresh()


## Lowers the Skill level, then says what it took out: the Branches of the Forks it closed, and
## Supports that stopped fitting.
func _lower() -> void:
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
