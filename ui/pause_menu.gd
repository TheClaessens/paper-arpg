class_name PauseMenu
extends Control
## The courtyard and its child pages share a single pause. Each page keeps its
## selection on return. Only the courtyard can resume play.

## The menu was opened: the game stands still, and the menu hides all of it.
signal opened
## The menu was closed: the game runs again.
signal closed
## The leave button was pressed: the game runs again, and the game scene leads out of the Level.
signal leave_chosen

enum View { PLAY, MENU, SKILL_BAR, SKILL_PAGE, GEAR, MORE }

const NO_FINGER := -1
const TAP_SLOP := 16.0
const TOUCH_TINT := Color(0.88, 0.88, 0.88)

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
var _finger := NO_FINGER
var _pressed_button: Button
var _rest_tint := Color.WHITE
var _touch_origin := Vector2.ZERO
var _swiped := false

@onready var _pause: Button = %Pause
@onready var _start_hint: Control = %StartHint
@onready var _menu: Control = %Menu
@onready var _card: CharacterCard = %Card
@onready var _board: Control = %Board
@onready var _resume: PostalTag = %Resume
@onready var _chest: PostalTag = %GearTag
@onready var _dummy: PostalTag = %SkillBarTag
@onready var _settings: Button = %MoreTag
@onready var _more_back: Button = %MoreBack
@onready var _ground: Control = $MorePage/Ground
@onready var _gear_count: Label = %GearCount
@onready var _gear_count_plate: Control = %GearCount/Plate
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
@onready var _skill_bar: SkillBarView = %SkillBarView
@onready var _page: SkillPage = %SkillPage


# Before the Standees are ready, as they size their cards from the fox's prints.
func _enter_tree() -> void:
	(%GearScreen as GearScreen).show_fox(player.appearance)


func _ready() -> void:
	_card.appearance = player.appearance
	_card.level = player.character_level
	player.appearance.chosen.connect(_card.queue_redraw)
	player.character_level.changed.connect(_card.queue_redraw)
	player.satchel.changed.connect(_show_gear_count)
	player.build.points_left_changed.connect(_show_points)
	player.health.died.connect(cancel_touch)
	Console.closed.connect(cancel_touch)
	_ground.draw.connect(_draw_more)
	PostPaper.title($MorePage/Content/Title as Label, 43, &"post_cream")
	PostPaper.title($MorePage/Content/Volumes/SoundVolumeWord as Label, 31)
	PostPaper.title($MorePage/Content/Volumes/MusicVolumeWord as Label, 31)
	PostPaper.title(_leave_word, 27, &"post_cream")
	PostPaper.title(_tips_word, 27, &"post_cream")
	PostPaper.action(_leave, true)
	PostPaper.action(_tips)
	PostPaper.back(%MoreBack as Button)
	PostPaper.title(_gear_count, 22, &"post_cream")
	_gear_count_plate.draw.connect(_draw_count)
	_gear_count_plate.resized.connect(_gear_count_plate.queue_redraw)
	for tag: PostalTag in [_chest, _resume, _dummy]:
		tag.focus_entered.connect(_remember.bind(tag))
	_pause.draw.connect(_draw_pause)
	_pause.pressed.connect(open)
	_resume.pressed.connect(close)
	_chest.pressed.connect(_open_child.bind(View.GEAR))
	_dummy.pressed.connect(_open_child.bind(View.SKILL_BAR))
	_settings.pressed.connect(_open_child.bind(View.MORE))
	_gear.player = player
	_gear.back_pressed.connect(back)
	(%MoreBack as Button).pressed.connect(back)
	_leave.pressed.connect(_on_leave)
	_tips.pressed.connect(_switch_tips)
	Settings.changed.connect(_show_tips_setting)
	_show_tips_setting(&"tips", Settings.get_value(&"tips"))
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
			if _view == View.SKILL_BAR:
				return _skill_bar.ways_to_slot()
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
	if Console.is_open():
		return
	if _view == View.SKILL_PAGE:
		Sounds.play(back_sound)
		if not _page.back():
			_show(View.SKILL_BAR)
	elif (_view == View.GEAR and _gear.back()) or (_view == View.SKILL_BAR and _skill_bar.back()):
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
	if Console.is_open():
		cancel_touch()
		return
	# The raw touch below owns these buttons. Mouse emulation must not also
	# complete a click before that touch can check for cancellation.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		var mouse := event as InputEventMouseButton
		if mouse and mouse.button_index == MOUSE_BUTTON_LEFT and _touch_button_at(mouse.position):
			get_viewport().set_input_as_handled()
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if touch.pressed:
			var button := _touch_button_at(touch.position)
			if button and not touch.canceled:
				get_viewport().set_input_as_handled()
				if _finger == NO_FINGER:
					_finger = touch.index
					_pressed_button = button
					_rest_tint = button.self_modulate
					button.self_modulate *= TOUCH_TINT
					_touch_origin = touch.position
					_swiped = false
		elif touch.index == _finger:
			get_viewport().set_input_as_handled()
			var button := _pressed_button
			cancel_touch()
			if not touch.canceled and not _swiped and _touch_origin.distance_to(touch.position) <= TAP_SLOP \
					and _touch_button_at(touch.position) == button:
				if button.focus_mode != Control.FOCUS_NONE:
					button.grab_focus(true)
				button.pressed.emit()
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger:
		if not _swiped and _touch_origin.distance_to(drag.position) > TAP_SLOP:
			_swiped = true
			_pressed_button.self_modulate = _rest_tint
		get_viewport().set_input_as_handled()


func _touch_button_at(at: Vector2) -> Button:
	if Console.covers(at):
		return null
	var buttons: Array[Button] = []
	match _view:
		View.PLAY:
			if not get_tree().paused:
				buttons = [_pause]
		View.MENU:
			buttons = [_settings, _dummy, _resume, _chest]
		View.MORE:
			buttons = [_more_back, _tips, _leave]
	for button in buttons:
		var local := button.get_global_transform_with_canvas().affine_inverse() * at
		var tag := button as PostalTag
		var inside := tag._has_point(local) if tag else Rect2(Vector2.ZERO, button.size).has_point(local)
		if inside and button.is_visible_in_tree() and not button.disabled:
			return button
	return null


## Invalidates a touch begun before a screen or Level changed.
func cancel_touch() -> void:
	if is_instance_valid(_pressed_button):
		_pressed_button.self_modulate = _rest_tint
	_finger = NO_FINGER
	_pressed_button = null


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		cancel_touch()


# Runs while paused (process_mode ALWAYS).
func _unhandled_input(event: InputEvent) -> void:
	if Console.is_open():
		return
	if _view == View.PLAY:
		if event.is_action_pressed(&"pause"):
			get_viewport().set_input_as_handled()
			open()
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


func _open_child(view: View) -> void:
	if _view == View.MENU and not Console.is_open():
		_show(view)


func _show(view: View) -> void:
	cancel_touch()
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
		_card.queue_redraw()
		_show_gear_count()
		_show_points()
		match from:
			View.GEAR: _chest.grab_focus(_by_pointer)
			View.SKILL_BAR: _dummy.grab_focus(_by_pointer)
			View.MORE: _settings.grab_focus(_by_pointer)
			_: _resume.grab_focus(_by_pointer)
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


func _remember(tag: PostalTag) -> void:
	_settings.focus_neighbor_bottom = _settings.get_path_to(tag)


func _draw_pause() -> void:
	var center := _pause.size / 2.0
	var cream := _pause.get_theme_color(&"post_cream", &"Sticker")
	for x: int in [-10, 10]:
		_pause.draw_rect(Rect2(center + Vector2(x - 5, -16), Vector2(10, 32)), cream)


func _draw_more() -> void:
	var top := SafeArea.within_margin(self).position.y + 84
	var width := _ground.size.x
	var height := _ground.size.y - top
	PostPaper.garden(_ground, Rect2(0, top, width, height))
	var paper := Rect2(width * 0.5 - 414, top, 828, height)
	PostPaper.sheet(_ground, paper)
	var ink := _ground.get_theme_color(&"post_ink", &"Sticker")
	for i in range(12, int(height), 24):
		_ground.draw_circle(Vector2(paper.end.x, top + i), 4.5, ink, true, -1, true)
	var middle := _ground.size * 0.5 + Vector2.UP * 8
	var rule := Color(_ground.get_theme_color(&"post_brown", &"Sticker"), 0.4)
	_ground.draw_dashed_line(middle + Vector2.LEFT * 310, middle + Vector2.RIGHT * 310, rule, 2, 8)
	PostPaper.header(_ground, top)


func _draw_count() -> void:
	PostPaper.ticket(_gear_count_plate, Rect2(Vector2.ZERO, _gear_count_plate.size),
			_gear_count_plate.get_theme_color(&"post_navy", &"Sticker"),
			_gear_count_plate.get_theme_color(&"post_gold", &"Sticker"))


func _show_gear_count() -> void:
	_gear_count.text = "%d new" % player.satchel.unseen.size() if player.satchel.unseen else ""
	_gear_count.visible = not _gear_count.text.is_empty()


# The Skill bar tag's Points badge counts the player's points left.
func _show_points() -> void:
	_skill_bar_points.show_points(player.build.points)


func _open_page(skill: Skill) -> void:
	_show(View.SKILL_PAGE)
	_page.show_skill(skill)


# Subject bounds are in the print's pixels. Captions share a baseline clear
# of the controller hints. On wide devices crop the top and bottom together.
func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_board.position = inside.position
	_board.size = inside.size
	var y := minf(inside.size.y - 96, inside.size.y * 0.84)
	_place(_chest, Rect2(147, 352, 411, 320), 210, y)
	_place(_resume, Rect2(571, 183, 496, 492), 238, y)
	_place(_dummy, Rect2(1152, 234, 352, 436), 210, y)
	_settings.size = Vector2(130, 72)
	_settings.position = Vector2(inside.size.x - _settings.size.x, 0)
	var more := $MorePage/Content as Control
	more.position = inside.position
	more.size = inside.size
	_pause.position = inside.position
	_start_hint.position = inside.position
	_ground.queue_redraw()


func _place(tag: PostalTag, bounds: Rect2, width: float, y: float) -> void:
	var picture := _card.picture()
	var factor := picture.size.x / CharacterCard.ART_SIZE.x
	var at := picture.position + bounds.position * factor - _board.position
	tag.subject = Rect2(at, bounds.size * factor).intersection(Rect2(Vector2.ZERO, _board.size))
	tag.size = Vector2(minf(width, _board.size.x * 0.265), 74)
	tag.position = Vector2(tag.subject.get_center().x, y) - tag.size * 0.5
