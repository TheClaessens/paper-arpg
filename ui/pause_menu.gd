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
## The Gear tag opens the Gear screen (see GearScreen), which changes what the fox wears; the More tag
## the More page, which has the two volumes, the Level's Seed (see show_seed()) and a way out of the Level;
## the Skill bar tag, which carries the Points badge of the slotted Skills, the Skill bar view (see
## SkillBarView), which changes what is in each slot, and whose page button opens the Skill page (see
## SkillPage).
## Back, Esc, Start and the controller's B step out one level: an open Socket, the page's list for one, the
## page (back to the Skill bar view), then the view, the Gear screen or the More page, then the
## menu.
## Focus shows only after a controller or key press: when a tap or a click opens a screen, the
## item it focuses keeps its focus hidden until the next press.

## The menu was opened: the game stands still, and the menu hides all of it.
signal opened
## The menu was closed: the game runs again.
signal closed
## The leave button was pressed: the game runs again, and the game scene leads out of the Level.
signal leave_chosen

enum View { PLAY, MENU, SKILL_BAR, SKILL_PAGE, GEAR, MORE }

## How far right of the safe area's margin the Character card reaches: where the binding runs.
const CARD_WIDTH := 448.0
## How long after the one above it each Postal tag settles as the menu opens.
const SETTLE_STEP := 0.08

@export var player: Player
## The HUD's Skill bar, kept under the Menu screens' ground.
@export var hud: SkillBarHud
## The Sounds of the menu opening, of it closing, and of one step back.
@export var open_sound: AudioStream
@export var close_sound: AudioStream
@export var back_sound: AudioStream

var _view := View.PLAY
var _by_pointer := false # the last press was a tap or a click, not a key or a controller button
var _device := InputDevice.Device.TOUCH

@onready var _pause: Button = %Pause
@onready var _start_hint: Control = %StartHint
@onready var _menu: Control = %Menu
@onready var _card: Control = %Card
@onready var _board: Control = %Board
@onready var _resume: Button = %Resume
@onready var _tags: Array[PostalTag] = [%GearTag as PostalTag, %SkillBarTag as PostalTag, %MoreTag as PostalTag]
@onready var _gear_count: Label = %GearCount
@onready var _skill_bar_points: PointsBadge = %SkillBarPoints
@onready var _hints: Control = %Hints
@onready var _gear: GearScreen = %GearScreen
@onready var _more: Control = %MorePage
@onready var _leave: Button = %Leave
@onready var _leave_word: Label = %LeaveWord
@onready var _tips: Button = %TipsSwitch
@onready var _tips_word: Label = %TipsWord
@onready var _seed: Control = %Seed
@onready var _seed_number: Label = %SeedNumber
@onready var _level_number: Label = %LevelNumber
@onready var _experience: Label = %ExperienceCount
@onready var _pips: Control = %Pips
@onready var _skill_bar: SkillBarView = %SkillBarView
@onready var _page: SkillPage = %SkillPage


# Before the Standees are ready, as they size their cards from the fox's prints.
func _enter_tree() -> void:
	(%Card/Picture as StandeePicture).show_fox(player.appearance)
	(%GearScreen as GearScreen).show_fox(player.appearance)


func _ready() -> void:
	_pause.pressed.connect(open)
	_resume.pressed.connect(close)
	(%GearTag as Button).pressed.connect(_show.bind(View.GEAR))
	(%SkillBarTag as Button).pressed.connect(_show.bind(View.SKILL_BAR))
	(%MoreTag as Button).pressed.connect(_show.bind(View.MORE))
	_gear.player = player
	_gear.back_pressed.connect(back)
	(%MoreBack as Button).pressed.connect(back)
	_leave.pressed.connect(_on_leave)
	_tips.pressed.connect(_switch_tips)
	Settings.changed.connect(_show_tips_setting)
	_show_tips_setting(&"tips", Settings.get_value(&"tips"))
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
	Sounds.play(open_sound)
	_show(View.MENU)
	opened.emit()


## Lets the game run again.
func close() -> void:
	if Console.is_open():
		return
	get_tree().paused = false
	Sounds.play(close_sound)
	_show(View.PLAY)
	closed.emit()


## Shows the Pause button while touch is the device in use, or the "START Pause" hint on a
## controller, and the menu's Controller hints on a controller. Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_device = device
	_show_for_device()
	_skill_bar.show_device(device)
	_gear.show_device(device)
	_page.show_device(device)


## Shows `seed` on the More page: the Seed of the Level the game is in.
func show_seed(seed: int) -> void:
	_seed_number.text = str(seed)
	_seed.show()


## Hides the Seed, for a Level that has no Seed: one that isn't a Dungeon.
func hide_seed() -> void:
	_seed.hide()


## What the leave button reads: where it leads. The game scene says so with each Level.
func show_leave(words: String) -> void:
	_leave_word.text = words


## Whether the Skill bar view is open.
func shows_skill_bar() -> bool:
	return _view == View.SKILL_BAR


## What to press now to do what `tip` says, for its arrows: the Pause button while the game runs, then one
## thing on each screen on the way there, and every Node a point can go in on a Skill page. Nothing on a
## screen that doesn't lead there, or for a Tip that is done in play.
func targets(tip: Tips.Tip) -> Array[Control]:
	if tip == Tips.Tip.PICK_UP and _view == View.PLAY and hud.pick_up.visible:
		return [hud.pick_up]
	if tip < Tips.Tip.SPEND_POINT:
		return []
	if _view == View.PLAY:
		var way_in: Array[Control] = []
		if _pause.visible: # hidden with a controller, which has a button for it
			way_in.append(_pause)
		return way_in
	match tip:
		Tips.Tip.SPEND_POINT:
			match _view:
				View.MENU:
					return [%SkillBarTag as Control]
				View.SKILL_BAR:
					return _skill_bar.ways_to_page()
				View.SKILL_PAGE:
					return _page.places_for_a_point()
		Tips.Tip.WEAR_GEAR, Tips.Tip.STICK_STAMP:
			if _view == View.MENU:
				return [%GearTag as Control]
			if _view == View.GEAR:
				return _gear.ways_to_wear() if tip == Tips.Tip.WEAR_GEAR else _gear.ways_to_stick()
		Tips.Tip.SKILL_BAR:
			if _view == View.MENU:
				return [%SkillBarTag as Control]
	return []


func _switch_tips() -> void:
	if Console.is_open():
		return
	Settings.set_value(&"tips", not Settings.get_value(&"tips"))
	Settings.save(&"tips")


func _show_tips_setting(key: StringName, now: Variant) -> void:
	if key == &"tips":
		_tips_word.text = "Tips: on" if now else "Tips: off"


func _on_leave() -> void:
	if Console.is_open():
		return
	close()
	leave_chosen.emit()


## Steps out one level: the Skill page's list for a Socket, the page (back to the Skill bar view),
## then the view, the Gear screen or the More page, then the pause menu (Q31).
func back() -> void:
	if _view == View.SKILL_PAGE:
		Sounds.play(back_sound)
		if not _page.back():
			_show(View.SKILL_BAR)
	elif _view == View.GEAR and _gear.back():
		Sounds.play(back_sound) # it closed a Socket
	elif _view in [View.SKILL_BAR, View.GEAR, View.MORE]:
		Sounds.play(back_sound)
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
		_gear.open(_by_pointer)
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


# How many things the player gained and hasn't looked at yet, on the Gear tag. The card's picture keeps up
# with the fox's Appearance by itself.
func _show_appearance() -> void:
	_gear_count.text = "%d new" % player.satchel.unseen.size() if player.satchel.unseen else ""


# The Skill bar tag's Points badge counts the player's points left.
func _show_points() -> void:
	_skill_bar_points.show_points(player.build.points)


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
	var more := $MorePage/Content as Control
	more.position = inside.position
	more.size = inside.size
	_pause.position = inside.position
	_start_hint.position = inside.position
