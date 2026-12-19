class_name PauseMenu
extends Control
## Pausing, and changing the Skill bar (see GLOSSARY.md). The Pause button (top left, inside the
## safe-area margin), Esc or Start pauses the game and shows the pause menu; while a controller is
## the device in use, a "START Pause" hint stands in the Pause button's place.
## The pause menu is a Menu screen that hides the game (Q11), as approved in
## .scratch/fox-gear-mvp2/spec.md: on the left the Character card, the fox's own Standee in its
## current Appearance standing in the courtyard, with the Level badge and the Experience; on the
## right three Postal tags, Gear, Skill bar and More, and below them Resume, which lets the game run
## again. The tags and Resume are one column for focus, and focus starts on Resume (Q10). On a
## controller its Controller hints show: A "Select", B "Resume".
## The Gear tag opens the Gear screen, for now only its title and Back; the More tag the More page,
## which shows the Level's Seed (see show_seed()); the Skill bar tag, which carries the Points
## badge of the slotted Skills, the Skill bar view (see SkillBarView), which changes what is in each
## slot, and whose page button opens the Skill page (see SkillPage). Back, Esc, Start and the
## controller's B step out one level: the page's list for a Socket, the page (back to the Skill bar
## view), then the view, the Gear screen or the More page, then the menu.
## Focus shows only after a controller or key press: when a tap or a click opens a screen, the
## item it focuses keeps its focus hidden until the next press.

enum View { PLAY, MENU, SKILL_BAR, SKILL_PAGE, GEAR, MORE }

## How far right of the safe area's margin the Character card reaches: where the binding runs.
const CARD_WIDTH := 448.0
## How long after the one above it each Postal tag settles as the menu opens.
## The most the card's picture is drawn above base size (see _layout()).
const PICTURE_SCALE := 1.7
const SETTLE_STEP := 0.08

@export var player: Player
## The HUD's Skill bar, kept under the Menu screens' ground.
@export var hud: SkillBarHud

var _view := View.PLAY
var _by_pointer := false # the last press was a tap or a click, not a key or a controller button
var _device := InputDevice.Device.TOUCH

@onready var _pause: Button = %Pause
@onready var _start_hint: Control = %StartHint
@onready var _menu: Control = %Menu
@onready var _card: Control = %Card
@onready var _board: Control = %Board
@onready var _view_3d: SubViewport = %Courtyard3D
@onready var _resume: Button = %Resume
@onready var _tags: Array[PostalTag] = [%GearTag as PostalTag, %SkillBarTag as PostalTag, %MoreTag as PostalTag]
@onready var _gear_count: Label = %GearCount
@onready var _skill_bar_points: PointsBadge = %SkillBarPoints
@onready var _hints: Control = %Hints
@onready var _gear: Control = %GearView
@onready var _more: Control = %MorePage
@onready var _seed: Control = %Seed
@onready var _seed_number: Label = %SeedNumber
@onready var _level_number: Label = %LevelNumber
@onready var _experience: Label = %ExperienceCount
@onready var _pips: Control = %Pips
@onready var _skill_bar: SkillBarView = %SkillBarView
@onready var _page: SkillPage = %SkillPage


# Before the card's Standee is ready, as it sizes its card from its frames: it wears the fox's own
# prints, which a change of Appearance draws into, so it never needs them handed again.
func _enter_tree() -> void:
	(%Standee as Standee).frames = player.appearance.frames


func _ready() -> void:
	_pause.pressed.connect(open)
	_resume.pressed.connect(close)
	(%GearTag as Button).pressed.connect(_show.bind(View.GEAR))
	(%SkillBarTag as Button).pressed.connect(_show.bind(View.SKILL_BAR))
	(%MoreTag as Button).pressed.connect(_show.bind(View.MORE))
	(%GearBack as Button).pressed.connect(back)
	(%MoreBack as Button).pressed.connect(back)
	player.appearance.printed.connect(_show_appearance)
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
	_page.show_device(device)


## Shows `seed` on the More page: the Seed of the Level the game is in.
func show_seed(seed: int) -> void:
	_seed_number.text = str(seed)
	_seed.show()


## Hides the Seed, for a Level that has no Seed: one that isn't a Dungeon.
func hide_seed() -> void:
	_seed.hide()


## Steps out one level: the Skill page's list for a Socket, the page (back to the Skill bar view),
## then the view, the Gear screen or the More page, then the pause menu (Q31).
func back() -> void:
	if _view == View.SKILL_PAGE:
		if not _page.back():
			_show(View.SKILL_BAR)
	elif _view in [View.SKILL_BAR, View.GEAR, View.MORE]:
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
	var from := _view
	_view = view
	_menu.visible = view == View.MENU
	_gear.visible = view == View.GEAR
	_more.visible = view == View.MORE
	_skill_bar.visible = view == View.SKILL_BAR
	_page.visible = view == View.SKILL_PAGE
	_show_for_device()
	hud.z_index = 0 if view == View.PLAY else -1 # under every Menu screen's ground
	if view == View.MENU:
		_show_character()
		_show_appearance()
		_show_points()
		_resume.grab_focus(_by_pointer)
		if from == View.PLAY:
			for index in _tags.size():
				_tags[index].settle(index * SETTLE_STEP)
	elif view == View.GEAR:
		(%GearBack as Button).grab_focus(_by_pointer)
	elif view == View.MORE:
		(%MoreBack as Button).grab_focus(_by_pointer)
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


# The Character card's Level badge and Experience with its pips (as the HUD's Experience bar fills
# them).
func _show_character() -> void:
	var level := player.character_level
	_level_number.text = str(level.current)
	_experience.text = "%d / %d" % [level.experience, level.needed()]
	var full := StatusHud.full_pips(level)
	for pip in _pips.get_child_count():
		(_pips.get_child(pip) as Control).theme_type_variation = &"ExperiencePipFull" if pip < full else &"ExperiencePip"


# What follows the fox's Appearance while the menu shows: the Gear tag's count of Spares, and the
# card's picture, drawn once now and again after each change, never while the menu is shut.
func _show_appearance() -> void:
	_gear_count.text = "%d / %d" % [player.appearance.spare_count(), Appearance.SPARE_ROOM]
	if _view == View.MENU:
		_view_3d.render_target_update_mode = SubViewport.UPDATE_ONCE


# The Skill bar tag's Points badge counts the points left of every slotted Skill, once for a Skill
# in several slots (edge case 7 of .scratch/skill-tree-nodes/spec.md).
func _show_points() -> void:
	var counted: Array[Skill] = []
	var points := 0
	for slot in SkillBar.SLOTS:
		var skill := player.skill_bar.skill_in(slot)
		if skill and skill not in counted:
			counted.append(skill)
			points += skill.points
	_skill_bar_points.show_points(points)


## Opens `skill`'s Skill page, from the Skill bar view.
func _open_page(skill: Skill) -> void:
	_show(View.SKILL_PAGE)
	_page.show_skill(skill)


# The card runs from the screen's left edge to the binding and down to the safe area's bottom
# margin; the Postal tags and Resume fill the safe area right of the binding.
func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	var binding := inside.position.x + CARD_WIDTH
	_card.size = Vector2(binding, inside.end.y + get_theme_constant(&"safe_margin", &"Sticker"))
	_board.position = Vector2(binding, inside.position.y)
	_board.size = Vector2(inside.end.x - binding, inside.size.y)
	for content: Control in [$GearView/Content, $MorePage/Content]:
		content.position = inside.position
		content.size = inside.size
	# The picture is drawn at the screen's resolution, not at base size and scaled up: sharp on a
	# phone. shortcut: no more than PICTURE_SCALE, as the card's Standee fades out once drawn larger
	# than its print; lift the cap when the Standee holds up magnified.
	var picture := $Menu/Card/Picture as Control
	var scale_up := minf(get_viewport().get_final_transform().get_scale().y, PICTURE_SCALE)
	_view_3d.size = Vector2i((picture.size * scale_up).round())
	_pause.position = inside.position
	_start_hint.position = inside.position
	_show_appearance() # the card's picture again, at its new size
