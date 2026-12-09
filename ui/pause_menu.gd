class_name PauseMenu
extends Control
## Pausing, and changing the Skill bar (see GLOSSARY.md). The Pause button (top left, inside the
## safe-area margin), Esc or Start pauses the game and shows the pause menu; while a controller is
## the device in use, a "START Pause" hint stands in the Pause button's place.
## The pause menu is a Menu screen that hides the game (Q11): "PAUSED", the Level's Seed, the
## Character card and three tiles. Resume lets the game run again; focus starts on it (Q10). The
## Skill bar tile, showing the player's slotted Skills, opens the Skill bar view. The Map tile
## opens the Map; outside a Dungeon it is faded and skipped by focus (Q9). On a controller its
## Controller hints show: A "Select", B "Resume".
## The Map (see MapHud) also opens from play, by the Map button or `toggle_map` (open_map()), and
## pauses the game while it shows (Q12). Back returns to where it was opened from: play, or the
## menu with focus on the Map tile.
## The Skill bar view (see SkillBarView) changes what is in each slot, and its page button opens the
## Skill page (see SkillPage), over the dimmed game with Back at the top left until step 08 rebuilds
## it. Back, Esc, Start and the controller's B step out one level: the page's list of Supports, the
## page (back to the Skill bar view), then the view, then the menu. The menu shows the Level's Seed,
## which the game scene hands it (see show_seed()), and the Character card: the player's Character
## level, Experience and points, read each time it opens.
## Focus shows only after a controller or key press: when a tap or a click opens a screen, the
## item it focuses keeps its focus hidden until the next press.

## The Map opens (true) or closes (false): the map HUD shows or hides it.
signal map_shown(on: bool)

enum View { PLAY, MENU, SKILL_BAR, SKILL_PAGE, MAP }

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
## The HUD's Skill bar, kept under the Menu screens' ground and the Skill page's scrim.
@export var hud: SkillBarHud

var _view := View.PLAY
var _map_from := View.PLAY # where the Map was opened from, for Back
var _by_pointer := false # the last press was a tap or a click, not a key or a controller button
var _device := InputDevice.Device.TOUCH

@onready var _pause: Button = %Pause
@onready var _back: Button = %Back
@onready var _start_hint: Control = %StartHint
@onready var _dim: ColorRect = %Dim
@onready var _menu: Control = %Menu
@onready var _content: Control = %Content
@onready var _resume: Button = %Resume
@onready var _skill_bar_tile: Button = %SkillBarTile
@onready var _map_tile: Button = %MapTile
@onready var _slots: Control = %Slots
@onready var _hints: Control = %Hints
@onready var _strip: Control = %Strip
@onready var _title: Label = %Title
@onready var _hint: Label = %Hint
@onready var _seed: Control = %Seed
@onready var _seed_number: Label = %SeedNumber
@onready var _level_number: Label = %LevelNumber
@onready var _character_level: Label = %CharacterLevel
@onready var _experience: Label = %ExperienceCount
@onready var _pips: Control = %Pips
@onready var _points: Label = %Points
@onready var _skill_bar: SkillBarView = %SkillBarView
@onready var _page: SkillPage = %SkillPage


func _ready() -> void:
	_dim.color = get_theme_color(&"scrim", &"Sticker")
	_pause.pressed.connect(open)
	_back.pressed.connect(back)
	_skill_bar_tile.pressed.connect(_show.bind(View.SKILL_BAR))
	_resume.pressed.connect(close)
	_map_tile.pressed.connect(open_map)
	_skill_bar.player = player
	_skill_bar.back_pressed.connect(back)
	_skill_bar.page_chosen.connect(_open_page)
	_page.player = player
	get_viewport().size_changed.connect(_layout)
	_hint.resized.connect(_layout) # it grows with a longer hint
	_layout()
	hide_seed()
	_show(View.PLAY)


## Pauses the game and shows the pause menu. Not while the Console is open: it has paused the
## game and restores the pause it found, so open() and close() both wait for it.
func open() -> void:
	if Console.is_open():
		return
	get_tree().paused = true
	_show(View.MENU)


## Lets the game run again.
func close() -> void:
	if Console.is_open():
		return
	get_tree().paused = false
	_show(View.PLAY)


## Shows the Pause button while touch is the device in use, or the "START Pause" hint on a
## controller, and the menu's Controller hints on a controller. Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_device = device
	_show_for_device()
	_skill_bar.show_device(device)


## Shows `seed` at the menu's top right: the Seed of the Level the game is in. Only a Dungeon has a
## Seed, so the Map tile opens the Map from here on.
func show_seed(seed: int) -> void:
	_seed_number.text = str(seed)
	_seed.show()
	_set_map_tile(true)


## Hides the Seed, for a Level that has no Seed: one that isn't a Dungeon, so it has no Map either.
func hide_seed() -> void:
	_seed.hide()
	_set_map_tile(false)


# Faded and skipped by focus where there is no Map, so the tiles never move (Q9).
func _set_map_tile(on: bool) -> void:
	_map_tile.disabled = not on
	_map_tile.focus_mode = FOCUS_ALL if on else FOCUS_NONE
	_map_tile.modulate = Color.WHITE if on else FADED


## Opens the Map, pausing the game, from play or from the pause menu. Not while the Console is open,
## as open() isn't.
func open_map() -> void:
	if Console.is_open():
		return
	_map_from = _view
	get_tree().paused = true
	_show(View.MAP)


## Steps out one level: the Skill page's list of Supports, the page (back to the Skill bar view),
## then the view, then the pause menu (Q31); the Map, back to where it was opened from.
func back() -> void:
	if _view == View.MAP and _map_from == View.MENU:
		_show(View.MENU)
		_map_tile.grab_focus(_by_pointer)
	elif _view == View.MAP:
		close()
	elif _view == View.SKILL_PAGE:
		if not _page.back():
			_show(View.SKILL_BAR)
	elif _view == View.SKILL_BAR:
		_show(View.MENU)
	elif _view == View.MENU:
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
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel") \
			or (_view == View.MAP and event.is_action_pressed(&"toggle_map")):
		get_viewport().set_input_as_handled()
		back()


func _show(view: View) -> void:
	var from := _view
	_view = view
	_dim.visible = view == View.SKILL_PAGE # a Menu screen's ground hides the game
	_menu.visible = view == View.MENU
	_skill_bar.visible = view == View.SKILL_BAR
	_strip.visible = view == View.SKILL_PAGE
	_page.visible = view == View.SKILL_PAGE
	_back.visible = view == View.SKILL_PAGE
	if (view == View.MAP) != (from == View.MAP):
		map_shown.emit(view == View.MAP)
	_show_for_device()
	hud.z_index = 0 if view == View.PLAY else -1 # under every Menu screen's ground and the scrim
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


# The Character card: the Level badge, the Character level, the Experience with its pips (as the
# HUD's Experience bar fills them) and the points left.
func _show_character() -> void:
	var level := player.character_level
	_level_number.text = str(level.current)
	_character_level.text = "Character level %d" % level.current
	_experience.text = "%d / %d" % [level.experience, level.needed()]
	var full := StatusHud.full_pips(level)
	for pip in _pips.get_child_count():
		(_pips.get_child(pip) as Control).theme_type_variation = &"ExperiencePipFull" if pip < full else &"ExperiencePip"
	_points.text = str(player.points)


# The Skill bar tile's slots: each slot that holds a Skill, in TILE_ORDER, in a row centred on the
# Slots node, which stands at the tile's middle.
func _show_slots() -> void:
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


# The Skill page's header strip runs across the top, reaching as far below Back as Back is from the
# top. Its title follows Back, its hint ends at the margin; the page fills the space under it.
func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	var gap := get_theme_constant(&"space_m", &"Sticker")
	_content.position = inside.position
	_content.size = inside.size
	_pause.position = inside.position
	_start_hint.position = inside.position
	_back.position = inside.position
	var back := _back.get_rect()
	_strip.offset_bottom = back.end.y + back.position.y
	_title.position = Vector2(back.end.x + gap, back.get_center().y - _title.size.y / 2.0)
	# The hint's text sits at its right edge, so a shorter hint after a longer one still ends there.
	_hint.position = Vector2(inside.end.x - _hint.size.x, back.get_center().y - _hint.size.y / 2.0)
	_page.position = Vector2(inside.position.x, _strip.offset_bottom + gap)
	_page.size = inside.end - _page.position # the whole space under the strip, whatever it holds
