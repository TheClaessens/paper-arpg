class_name PauseMenu
extends Control
## Pausing, and changing the Skill bar (see GLOSSARY.md). The Pause button (top left, inside the
## safe-area margin), Esc or Start pauses the game and shows the pause menu; while a controller is
## the device in use, a "START Pause" hint stands in the Pause button's place. The menu's "Skill
## bar" item opens the Skill bar view: choosing a slot opens the Skill drawer, and choosing a tile
## there puts that Skill in the slot, or empties it. The drawer's "Skill page" item, or Y, opens the
## Skill page (see SkillPage) on the slot's Skill, or on the player's first Skill from an empty
## slot. In the view and on the page, Back stands at the top left. Back, Esc, Start and the
## controller's B step out one level: the page's list of Supports, the page, the drawer, then the
## view, then the menu. Under its buttons the menu shows the Level's Seed, which the game scene
## hands it (see show_seed()), and the player's Character level, Experience and points, read each
## time it opens.
## Focus shows only after a controller or key press: when a tap or a click opens a screen, the
## item it focuses keeps its focus hidden until the next press.

enum View { PLAY, MENU, SKILL_BAR, SKILL_PAGE }

const SkillTileScene := preload("res://ui/skill_tile.tscn")

@export var player: Player
@export var hud: SkillBarHud

var _view := View.PLAY
var _drawer_slot := SkillBar.NONE # the slot the drawer is open for
var _page_slot := SkillBar.NONE # the slot whose drawer opened the Skill page
var _by_pointer := false # the last press was a tap or a click, not a key or a controller button
var _device := InputDevice.Device.TOUCH

@onready var _pause: Button = %Pause
@onready var _back: Button = %Back
@onready var _start_hint: Control = %StartHint
@onready var _dim: ColorRect = %Dim
@onready var _menu: Control = %Menu
@onready var _skill_bar_item: Button = %SkillBarItem
@onready var _strip: Control = %Strip
@onready var _title: Label = %Title
@onready var _hint: Label = %Hint
@onready var _seed: Label = %Seed
@onready var _character_level: Label = %CharacterLevel
@onready var _drawer: Control = %Drawer
@onready var _drawer_title: Label = %DrawerTitle
@onready var _tiles: GridContainer = %Tiles
@onready var _page: SkillPage = %SkillPage


func _ready() -> void:
	_dim.color = get_theme_color(&"scrim", &"Sticker")
	_pause.pressed.connect(open)
	_back.pressed.connect(back)
	_skill_bar_item.pressed.connect(_show.bind(View.SKILL_BAR))
	(%Resume as Button).pressed.connect(close)
	(%SkillPageItem as Button).pressed.connect(_open_page)
	_page.player = player
	hud.slot_chosen.connect(_on_slot_chosen)
	get_viewport().size_changed.connect(_layout)
	_hint.resized.connect(_layout) # it grows with a longer hint
	_layout()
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
## controller. Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_device = device
	_show_pause()


## Shows `seed` under the menu's buttons: the Seed of the Level the game is in.
func show_seed(seed: int) -> void:
	_seed.text = "Seed %d" % seed
	_seed.show()


## Hides the Seed line, for a Level that has no Seed.
func hide_seed() -> void:
	_seed.hide()


## Steps out one level: the Skill page's list of Supports, the page (back to its drawer), the
## drawer, then the Skill bar view, then the pause menu.
func back() -> void:
	if _view == View.SKILL_PAGE:
		if not _page.back():
			_show(View.SKILL_BAR)
			_open_drawer(_page_slot)
	elif _drawer_slot != SkillBar.NONE:
		_close_drawer()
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
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


func _show(view: View) -> void:
	_view = view
	_close_drawer()
	_dim.visible = view != View.PLAY
	_menu.visible = view == View.MENU
	_strip.visible = view == View.SKILL_BAR or view == View.SKILL_PAGE
	_page.visible = view == View.SKILL_PAGE
	_title.text = "Skill page" if view == View.SKILL_PAGE else "Skill bar"
	if view == View.SKILL_PAGE:
		_hint.text = "Choose a Branch, or a Socket to change its Support"
	_back.visible = view == View.SKILL_BAR or view == View.SKILL_PAGE
	_show_pause()
	hud.set_editing(view == View.SKILL_BAR)
	# Under the scrim behind the pause menu and the Skill page; over it in the Skill bar view, where
	# its slots are chosen.
	hud.z_index = -1 if view == View.MENU or view == View.SKILL_PAGE else 0
	if view == View.MENU:
		_character_level.text = player.character_level_line()
		_skill_bar_item.grab_focus(_by_pointer)
	elif view == View.SKILL_BAR:
		hud.focus_slot(0, _by_pointer)


# The Pause button and its hint show only in play, the one that fits the device in use.
func _show_pause() -> void:
	_pause.visible = _view == View.PLAY and _device == InputDevice.Device.TOUCH
	_start_hint.visible = _view == View.PLAY and _device == InputDevice.Device.CONTROLLER


func _on_slot_chosen(slot: int) -> void:
	if slot == _drawer_slot:
		_close_drawer()
	else:
		_open_drawer(slot)


## Opens the Skill drawer for `slot`: an Empty tile, then every Skill the player has.
## Rebuilt each time, so it always matches the slot.
func _open_drawer(slot: int) -> void:
	_drawer_slot = slot
	hud.ring(slot)
	# Slot 2 to Slot 5 in fan order from the lowest up, as the Console's `bar` command numbers them.
	_drawer_title.text = "Main slot" if slot == 0 else "Slot %d" % (slot + 1)
	_hint.text = "Pick a Skill for this slot"
	for old in _tiles.get_children():
		_tiles.remove_child(old) # now, so the new tiles get the same names
		old.queue_free()
	var current := player.skill_bar.skill_in(slot)
	_add_tile(null, current == null)
	for skill in player.skills:
		_add_tile(skill, current == skill)
	_drawer.show()


func _add_tile(skill: Skill, current: bool) -> void:
	var tile: SkillTile = SkillTileScene.instantiate()
	tile.name = skill.title if skill else "Empty"
	tile.tooltip_text = tile.name
	_tiles.add_child(tile)
	tile.show_skill(skill, current)
	tile.pressed.connect(_choose.bind(skill))
	if current:
		tile.grab_focus(_by_pointer)


func _choose(skill: Skill) -> void:
	var slot := _drawer_slot
	player.skill_bar.set_skill(slot, skill)
	_close_drawer()
	hud.focus_slot(slot, _by_pointer)


## Opens the Skill page from the drawer, on the Skill in the drawer's slot, or on the player's
## first Skill from an empty slot.
func _open_page() -> void:
	_page_slot = _drawer_slot
	var skill := player.skill_bar.skill_in(_page_slot)
	_show(View.SKILL_PAGE)
	_page.show_skill(skill if skill else player.skills[0])


func _close_drawer() -> void:
	if _drawer_slot != SkillBar.NONE and _view == View.SKILL_BAR:
		hud.focus_slot(_drawer_slot, _by_pointer)
	_drawer_slot = SkillBar.NONE
	hud.ring(SkillBar.NONE)
	_drawer.hide()
	_hint.text = "Choose a slot to change its Skill"


# The header strip runs across the top, reaching as far below Back as Back is from the top. Its
# title follows Back, its hint ends at the margin; the drawer opens under it.
func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	var gap := get_theme_constant(&"space_m", &"Sticker")
	_pause.position = inside.position
	_start_hint.position = inside.position
	_back.position = inside.position
	var back := _back.get_rect()
	_strip.offset_bottom = back.end.y + back.position.y
	_title.position = Vector2(back.end.x + gap, back.get_center().y - _title.size.y / 2.0)
	# The hint's text sits at its right edge, so a shorter hint after a longer one still ends there.
	_hint.position = Vector2(inside.end.x - _hint.size.x, back.get_center().y - _hint.size.y / 2.0)
	_drawer.position = Vector2(inside.position.x, _strip.offset_bottom + gap)
	_page.position = _drawer.position
	_page.size = inside.end - _page.position # the whole space under the strip, whatever it holds
