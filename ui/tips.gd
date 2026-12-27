class_name Tips
extends Control
## The Tips (see GLOSSARY.md): the next thing to try, in one line on a paper plate at the top of the
## screen while the game runs, and as arrows on what to press once the pause menu is open. A Tip never
## stops the game: it waits until its thing was done, and a tap on its plate skips it. One shows at a time,
## the first in the order of Tip that is wanted now. Which were done is kept in the Save. The `tips`
## Setting, on the More page, takes them all away.

# The first five are done in play, the others in the pause menu (see PauseMenu.targets()).
enum Tip { WALK, THROW, LEARN, BURROW, PICK_UP, SPEND_POINT, WEAR_GEAR, STICK_STAMP, SKILL_BAR }

## How far the player walks before the first Tip is done, in metres.
const WALKED_ENOUGH := 2.0
## How long the plate waits between two Tips, in seconds, so each reads as a new one.
const PAUSE := 0.8
## How far down the plate is, in HUD units: under the Status HUD, which a long line would cover.
const UNDER_STATUS := 96.0
## An arrow: how wide and how high, how far over what it points at, and how far and how often it bounces.
const ARROW := Vector2(54.0, 44.0)
const ARROW_GAP := 2.0
const BOUNCE := 12.0
const BOUNCES_A_SECOND := 1.3

@export var player: Player
@export var pause_menu: PauseMenu
@export var learn_button: LearnButton
@export var input_device: InputDevice
## A Tip waits until it is over: it takes the same place at the top.
@export var level_up: LevelUp
## The Sounds of a Tip appearing and of one done.
@export var appear_sound: AudioStream
@export var done_sound: AudioStream

## The Tips done or skipped, by their names in Tip.
var done: Array[String] = []
## Whether there is anything to teach in the Level the game is in. Set by the game scene as it starts one.
var teaches := false:
	set(value):
		teaches = value
		_starts = true

var _shown := -1 # the Tip on the plate, or -1
var _starts := true # the Level just started: what shows now comes without a Sound
var _wait := 0.0 # until the next one may show
var _walked := 0.0
var _was_at := Vector3.INF
var _age := 0.0
var _targets: Array[Control] = [] # what the arrows point at
var _guiding_slot := false # only on the visit that completed the Skill bar Tip
var _satchel_changed := true # since _look_in_satchel(), which finds the four below
var _has_found_gear := false
var _wears_found_gear := false
var _has_empty_socket := false
var _has_stuck_stamp := false

@onready var _plate: Button = $Plate
@onready var _words: Label = %Words


# Runs while paused (process_mode ALWAYS): the arrows show over the pause menu.
func _ready() -> void:
	player.skill_activated.connect(_on_skill_activated)
	player.skill_bar.changed.connect(func(_slot: int, _skill: Skill) -> void: _guiding_slot = false)
	player.pick_up.took.connect(finish.bind(Tip.PICK_UP))
	player.satchel.changed.connect(func() -> void: _satchel_changed = true)
	_plate.pressed.connect(_skip)
	_plate.hide()


## Marks `tip` done: it doesn't show again.
func finish(tip: Tip) -> void:
	var word: String = Tip.keys()[tip]
	if word not in done:
		done.append(word)


func is_done(tip: Tip) -> bool:
	return Tip.keys()[tip] in done


## The Tip that is wanted now, or -1.
func wanted() -> int:
	if not teaches or not Settings.get_value(&"tips"):
		return -1
	for tip: Tip in Tip.values():
		if not is_done(tip) and _is_wanted(tip):
			return tip
	return -1


func _process(delta: float) -> void:
	_age += delta
	_notice(delta)
	var tip := wanted()
	var in_play := not get_tree().paused
	_wait = PAUSE if level_up.is_showing() else maxf(0.0, _wait - delta)
	if tip != _shown and _plate.visible:
		_wait = PAUSE
		if is_done(_shown as Tip) and in_play:
			Sounds.play(done_sound)
	var shows := tip >= 0 and in_play and _wait <= 0.0 and not player.health.is_dead()
	if shows and tip != _shown and not _starts:
		Sounds.play(appear_sound)
	_starts = false
	_plate.visible = shows
	if shows:
		_shown = tip
		_say(_line(tip))
	var had_arrows := not _targets.is_empty()
	_targets.clear()
	if shows or tip >= 0 and not in_play:
		_targets = learn_button.targets() if tip == Tip.LEARN else pause_menu.targets(tip as Tip)
	elif _guiding_slot and not Console.is_open():
		_targets = pause_menu.targets(Tip.SKILL_BAR)
	if had_arrows or not _targets.is_empty(): # they bounce
		queue_redraw()


# What the player did by themselves is done too, so a Tip never asks for it.
func _notice(delta: float) -> void:
	if not get_tree().paused:
		var here := player.global_position
		if _was_at != Vector3.INF:
			_walked += minf(here.distance_to(_was_at), 20.0 * delta) # a Level change is no walk
		_was_at = here
		if _walked >= WALKED_ENOUGH:
			finish(Tip.WALK)
	if player.learning.has_learned():
		finish(Tip.LEARN)
	if player.skills.any(func(skill: Skill) -> bool: return skill.points_held() > 0):
		finish(Tip.SPEND_POINT)
	_look_in_satchel()
	if _wears_found_gear:
		finish(Tip.WEAR_GEAR)
	if _has_stuck_stamp:
		finish(Tip.STICK_STAMP)
	if not pause_menu.shows_skill_bar() or not teaches or not Settings.get_value(&"tips"):
		_guiding_slot = false
	elif not is_done(Tip.SKILL_BAR) and _is_wanted(Tip.SKILL_BAR):
		# Opening Skills completes the saved Tip. Keep helping on this visit until a slot changes.
		_guiding_slot = wanted() == Tip.SKILL_BAR
		finish(Tip.SKILL_BAR)


func _is_wanted(tip: Tip) -> bool:
	match tip:
		Tip.WALK, Tip.THROW:
			return true
		Tip.LEARN:
			return player.learning.waiting() > 0
		Tip.BURROW:
			return _burrow_slot() != SkillBar.NONE
		Tip.PICK_UP:
			return not get_tree().get_nodes_in_group(Drop.GROUP).is_empty()
		Tip.SPEND_POINT:
			return player.build.points > 0
		Tip.WEAR_GEAR:
			_look_in_satchel()
			return _has_found_gear
		Tip.STICK_STAMP:
			_look_in_satchel()
			return _has_empty_socket and not player.satchel.stamps.is_empty()
		_: # SKILL_BAR: enough Skills to choose from
			return player.skills.size() > 2


# Not what the fox starts out wearing.
func _is_found(gear: Gear) -> bool:
	return gear.piece.word != player.appearance.launch[gear.piece.area]


# Looks through the Gear for what the two Gear Tips ask. Nothing limits how many pieces a player has, so only
# once after the Satchel changed, never every frame, and not at all with both Tips done.
func _look_in_satchel() -> void:
	if not _satchel_changed or is_done(Tip.WEAR_GEAR) and is_done(Tip.STICK_STAMP):
		return
	_satchel_changed = false
	_has_found_gear = false
	_wears_found_gear = false
	_has_empty_socket = false
	_has_stuck_stamp = false
	for gear in player.satchel.gear:
		if _is_found(gear):
			_has_found_gear = true
			if player.satchel.is_worn(gear):
				_wears_found_gear = true
		var empty := gear.stamps.count(null)
		if empty > 0:
			_has_empty_socket = true
		if empty < gear.stamps.size():
			_has_stuck_stamp = true


func _line(tip: int) -> String:
	match tip:
		Tip.WALK:
			return _for_device("Slide your left thumb to walk", "Walk with the left stick", "Walk with WASD")
		Tip.THROW:
			return "%s to throw a carrot" % _press(0)
		Tip.LEARN:
			return _for_device("Tap Learn at the top left to pick a skill", "Press %s to pick a skill" % ButtonBadge.button_name(&"learn"), "Press L to pick a skill")
		Tip.BURROW:
			return "%s to dig under walls, water and enemies" % _press(_burrow_slot())
		Tip.PICK_UP:
			if player.pick_up.nearest() == null:
				return "Walk over to the loot"
			return _for_device("Tap the paw to pick it up", "Press %s to pick it up" % ButtonBadge.button_name(&"pick_up"), "Press F to pick it up")
		Tip.SPEND_POINT:
			return _pause_to("spend your skill point")
		Tip.WEAR_GEAR:
			return _pause_to("wear your new gear")
		Tip.STICK_STAMP:
			return _pause_to("stick a stamp in your gear")
		_:
			return _pause_to("put any skill on any button")


# How to open the pause menu on the device in use, and what for.
func _pause_to(do: String) -> String:
	return "%s to %s" % [_for_device("Tap pause", "Press START", "Press Esc"), do]


# How to press Skill slot `slot` on the device in use.
func _press(slot: int) -> String:
	var skill := player.skill_bar.skill_in(slot)
	var key := ""
	for event in InputMap.action_get_events(Controls.SLOT_ACTIONS[slot]):
		if event is InputEventMouseButton:
			key = "Click" if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT else "Right-click"
		elif event is InputEventKey and key.is_empty():
			key = "Press " + OS.get_keycode_string((event as InputEventKey).physical_keycode)
	return _for_device("Tap %s" % (skill.title if skill else "the button"),
			"Press " + ButtonBadge.button_name(Controls.SLOT_ACTIONS[slot]), key)


# Keyboard and mouse count as touch (see InputDevice), so a screen that can't be touched tells them apart.
func _for_device(touch: String, controller: String, keys: String) -> String:
	if input_device.device == InputDevice.Device.CONTROLLER:
		return controller
	return touch if DisplayServer.is_touchscreen_available() else keys


func _burrow_slot() -> int:
	for slot in SkillBar.SLOTS:
		if player.skill_bar.skill_in(slot) is Burrow:
			return slot
	return SkillBar.NONE


func _on_skill_activated(slot: int) -> void:
	finish(Tip.BURROW if slot == _burrow_slot() else Tip.THROW)


func _skip() -> void:
	if _shown >= 0:
		finish(_shown as Tip)


func _say(words: String) -> void:
	if _words.text != words:
		_words.text = words
		_plate.reset_size()
	var inside := SafeArea.within_margin(self)
	_plate.size = (%Margin as Control).get_combined_minimum_size()
	_plate.position = Vector2(inside.get_center().x - _plate.size.x / 2.0, inside.position.y + UNDER_STATUS)


# An arrow over the top edge of each thing to press, or under it where there is no room above.
func _draw() -> void:
	for target in _targets:
		var rect := get_global_transform().affine_inverse() * target.get_global_rect()
		var away := absf(sin(_age * PI * BOUNCES_A_SECOND)) * BOUNCE + ARROW_GAP
		var up := rect.position.y < ARROW.y + BOUNCE + ARROW_GAP
		var side := -1.0 if up else 1.0
		var point := Vector2(rect.get_center().x, (rect.end.y if up else rect.position.y) - side * away)
		var back := point.y - side * ARROW.y
		var shape: PackedVector2Array = [point, Vector2(point.x - ARROW.x / 2.0, back), Vector2(point.x + ARROW.x / 2.0, back)]
		draw_colored_polygon(shape, get_theme_color(&"red", &"Sticker"))
		draw_polyline(shape + PackedVector2Array([point]), get_theme_color(&"cut_edge", &"Sticker"), 8.0, true)
		draw_polyline(shape + PackedVector2Array([point]), get_theme_color(&"ink", &"Sticker"), 3.0, true)
