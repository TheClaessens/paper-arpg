class_name PauseMenu
extends Control
## Pausing, and changing the Skill bar (see GLOSSARY.md). The Pause button (top left, inside the
## safe-area margin), Esc or Start pauses the game and shows the pause menu; while a controller is
## the device in use, a "START Pause" hint stands in the Pause button's place.
## The pause menu is a Menu screen that hides the game (Q11): "PAUSED", the Level's Seed, the
## Character card, three tiles and a button that leaves the Level. Resume lets the game run again; focus starts on it (Q10). The
## Skill bar tile, showing the player's slotted Skills, opens the Skill bar view. The Map tile
## resumes the game with the Map overlay on (see MapHud, Q12); outside a Dungeon it is faded and
## skipped by focus (Q9). On a controller its Controller hints show: A "Select", B "Resume".
## The Skill bar view (see SkillBarView) changes what is in each slot, and its page button opens the
## Skill page (see SkillPage), a Menu screen too. Back, Esc, Start and the controller's B step out
## one level: the page's list for a Socket, the page (back to the Skill bar view), then the view,
## then the menu. The menu shows the Level's Seed, which the game scene hands it (see
## show_seed()), and the Character card: the player's Character level and Experience, read each
## time it opens.
## Focus shows only after a controller or key press: when a tap or a click opens a screen, the
## item it focuses keeps its focus hidden until the next press.

## The Map tile was chosen: the game runs again, and the map HUD shows the Map overlay.
signal map_chosen
## The Skill bar view a Postbox opened was closed.
signal postbox_left
## The leave button was pressed: the game runs again, and the game scene leads out of the Level.
signal leave_chosen

enum View { PLAY, MENU, SKILL_BAR, SKILL_PAGE }

## How faded the Map tile is outside a Dungeon (a tint, not a colour).
const FADED := Color(1, 1, 1, 0.4)
## The Skill bar tile's slots from left to right: the main slot in the middle, Slot 2 and Slot 3
## beside it, Slot 4 and Slot 5 outside them. An empty slot doesn't show.
const TILE_ORDER: Array[int] = [3, 1, 0, 2, 4]
## Across the Skill bar tile: a small slot, the main slot's diamond and its touch area (corner to
## corner), and the space between slots.
const TILE_SLOT := 44.0
const TILE_DIAMOND := 62.0
const TILE_DIAMOND_AREA := 88.0
const TILE_SLOT_GAP := 2.0

@export var player: Player
## The HUD's Skill bar, kept under the Menu screens' ground.
@export var hud: SkillBarHud

var _view := View.PLAY
var _from_postbox := false # opened on the Skill bar view by a Postbox, which Back then closes
var _by_pointer := false # the last press was a tap or a click, not a key or a controller button
var _device := InputDevice.Device.TOUCH

@onready var _pause: Button = %Pause
@onready var _start_hint: Control = %StartHint
@onready var _menu: Control = %Menu
@onready var _content: Control = %Content
@onready var _resume: Button = %Resume
@onready var _skill_bar_tile: Button = %SkillBarTile
@onready var _map_tile: Button = %MapTile
@onready var _slots: Control = %Slots
@onready var _skill_bar_points: PointsBadge = %SkillBarPoints
@onready var _leave: Button = %Leave
@onready var _leave_word: Label = %LeaveWord
@onready var _hints: Control = %Hints
@onready var _seed: Control = %Seed
@onready var _seed_number: Label = %SeedNumber
@onready var _level_number: Label = %LevelNumber
@onready var _character_level: Label = %CharacterLevel
@onready var _experience: Label = %ExperienceCount
@onready var _pips: Control = %Pips
@onready var _skill_bar: SkillBarView = %SkillBarView
@onready var _page: SkillPage = %SkillPage
@onready var _portrait: TextureRect = %Portrait


func _ready() -> void:
	_pause.pressed.connect(open)
	_skill_bar_tile.pressed.connect(_show.bind(View.SKILL_BAR))
	_resume.pressed.connect(close)
	_map_tile.pressed.connect(_open_map)
	_leave.pressed.connect(_on_leave)
	_skill_bar.player = player
	_skill_bar.back_pressed.connect(back)
	_skill_bar.page_chosen.connect(_open_page)
	_page.player = player
	_page.back_pressed.connect(back)
	get_viewport().size_changed.connect(_layout)
	_layout()
	hide_seed()
	_show(View.PLAY)


## Pauses the game and shows the pause menu. Not while the Console is open: it has paused the
## game and restores the pause it found, so open() and close() both wait for it.
func open() -> void:
	if Console.is_open():
		return
	get_tree().paused = true
	_from_postbox = false
	_show(View.MENU)


## Pauses the game and shows the Skill bar view at once, from a Postbox: Back lets the game run again.
## Not while the Console is open, as open() isn't.
func open_skill_bar() -> void:
	if Console.is_open():
		return
	get_tree().paused = true
	_from_postbox = true
	_show(View.SKILL_BAR)


## Lets the game run again.
func close() -> void:
	if Console.is_open():
		return
	get_tree().paused = false
	_show(View.PLAY)
	if _from_postbox:
		_from_postbox = false
		postbox_left.emit()


## Shows the Pause button while touch is the device in use, or the "START Pause" hint on a
## controller, and the menu's Controller hints on a controller. Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_device = device
	_show_for_device()
	_skill_bar.show_device(device)
	_page.show_device(device)


## Shows `seed` at the menu's top right: the Seed of the Level the game is in. Only a Dungeon has a
## Seed, so the Map tile turns the Map overlay on from here on.
func show_seed(seed: int) -> void:
	_seed_number.text = str(seed)
	_seed.show()
	_set_map_tile(true)


## Hides the Seed, for a Level that has no Seed: one that isn't a Dungeon, so it has no Map overlay
## either.
func hide_seed() -> void:
	_seed.hide()
	_set_map_tile(false)


# Faded and skipped by focus where there is no Map overlay, so the tiles never move (Q9).
func _set_map_tile(on: bool) -> void:
	_map_tile.disabled = not on
	_map_tile.focus_mode = FOCUS_ALL if on else FOCUS_NONE
	_map_tile.modulate = Color.WHITE if on else FADED


# The Map tile: the game runs again with the Map overlay on. Not while the Console is open, as
# close() isn't.
func _open_map() -> void:
	if Console.is_open():
		return
	close()
	map_chosen.emit()


## What the leave button reads: where it leads. The game scene says so with each Level.
func show_leave(words: String) -> void:
	_leave_word.text = words


func _on_leave() -> void:
	if Console.is_open():
		return
	close()
	leave_chosen.emit()


## Steps out one level: the Skill page's list for a Socket, the page (back to the Skill bar view),
## then the view, then the pause menu (Q31), which the view skips when a Postbox opened it.
func back() -> void:
	if _view == View.SKILL_PAGE:
		if not _page.back():
			_show(View.SKILL_BAR)
	elif _view == View.SKILL_BAR and not _from_postbox:
		_show(View.MENU)
	else:
		close()


# Stick motion doesn't count: it drifts, and moving focus with it shows focus anyway.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_by_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_by_pointer = false


# Runs while paused (process_mode ALWAYS).
func _unhandled_input(event: InputEvent) -> void:
	if _view == View.PLAY:
		if event.is_action_pressed(&"pause"):
			get_viewport().set_input_as_handled()
			open()
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


func _show(view: View) -> void:
	var from := _view
	_view = view
	_menu.visible = view == View.MENU
	_skill_bar.visible = view == View.SKILL_BAR
	_page.visible = view == View.SKILL_PAGE
	_show_for_device()
	hud.z_index = 0 if view == View.PLAY else -1 # under every Menu screen's ground
	if view == View.MENU:
		_show_character()
		_show_slots()
		_resume.grab_focus(_by_pointer)
	elif view == View.SKILL_BAR and from == View.SKILL_PAGE:
		_skill_bar.come_back(_by_pointer)
	elif view == View.SKILL_BAR:
		_skill_bar.open(_by_pointer)


# The Pause button and its hint show only in play, the one that fits the device in use; the menu's
# Controller hints only on the menu, on a controller.
func _show_for_device() -> void:
	var controller := _device == InputDevice.Device.CONTROLLER
	_pause.visible = _view == View.PLAY and not controller
	_start_hint.visible = _view == View.PLAY and controller
	_hints.visible = _view == View.MENU and controller


# The Character card: the fox as its Appearance shows it, the Level badge, the Character level, the
# Experience with its pips (as the HUD's Experience bar fills them).
func _show_character() -> void:
	_portrait.texture = player.appearance.pause_crop
	var level := player.character_level
	_level_number.text = str(level.current)
	_character_level.text = "Character level %d" % level.current
	_experience.text = "%d / %d" % [level.experience, level.needed()]
	var full := StatusHud.full_pips(level)
	for pip in _pips.get_child_count():
		(_pips.get_child(pip) as Control).theme_type_variation = &"ExperiencePipFull" if pip < full else &"ExperiencePip"


# The Skill bar tile's slots: each slot that holds a Skill, in TILE_ORDER, in a row centred on the
# Slots node, which stands at the tile's middle. Its Points badge counts the player's points left.
func _show_slots() -> void:
	_skill_bar_points.show_points(player.build.points)
	var shown: Array[SkillSlotButton] = []
	var row := -TILE_SLOT_GAP # the row's width: every slot shown, with a gap between each two
	for slot in TILE_ORDER:
		var button := _slots.get_child(slot) as SkillSlotButton
		var skill := player.skill_bar.skill_in(slot)
		button.visible = skill != null
		button.show_skill(skill)
		if skill:
			shown.append(button)
			row += _across(button) + TILE_SLOT_GAP
	var x := -row / 2.0
	for button in shown:
		var across := _across(button)
		button.place(Vector2(x + across / 2.0, _slots.size.y / 2.0), across, TILE_DIAMOND if button.diamond else across)
		x += across + TILE_SLOT_GAP


# How much of the Skill bar tile's row a slot takes.
func _across(button: SkillSlotButton) -> float:
	return TILE_DIAMOND_AREA if button.diamond else TILE_SLOT


## Opens `skill`'s Skill page, from the Skill bar view.
func _open_page(skill: Skill) -> void:
	_show(View.SKILL_PAGE)
	_page.show_skill(skill)


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_content.position = inside.position
	_content.size = inside.size
	_pause.position = inside.position
	_start_hint.position = inside.position
