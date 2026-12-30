class_name LearnScreen
extends Control
## The Learn screen (see GLOSSARY.md): a Menu screen that the Learn button opens over the game, which stands
## still. First a card for each Skill of the Checkpoints; then, for the chosen one, the five Skill slots. Only
## putting it in a slot learns it: then the screen closes, with what else waits left for later. Back, Esc and
## the controller's B go one step back, and from the cards back to the game.

## The game stands still, and the screen hides all of it.
signal opened
## The game runs again.
signal closed
## The player learned a Skill, now in `slot`, whose picture was at `from` on the screen. After `closed`.
signal learned(slot: int, from: Vector2)

const CardScene := preload("res://ui/learn_card.tscn")
const TAP_SLOP := 8.0

## The player's Character. Handed by the game scene.
@export var player: Player
## The Sounds of it opening, of one step back or out, and of a Skill learned.
@export var open_sound: AudioStream
@export var back_sound: AudioStream
@export var learn_sound: AudioStream

var _chosen: LearnCard
var _tap := MenuTap.new()
var _by_pointer := false # the last press was a tap or a click, not a key or a controller button

@onready var _content: Control = %Content
@onready var _pick: Control = %Pick
@onready var _place: Control = %Place
@onready var _scroll: ScrollContainer = %Scroll
@onready var _cards: Container = %Cards
@onready var _learn: Button = %Learn
@onready var _ask: Label = %Ask
@onready var _hints: ControllerHints = %Hints


# Runs while paused (process_mode ALWAYS).
func _ready() -> void:
	Console.closed.connect(_tap.cancel)
	(%Back as Button).pressed.connect(back)
	_learn.pressed.connect(_show_slots)
	for slot in SkillBar.SLOTS:
		var cell := _cell(slot)
		cell.pressed.connect(_put_in.bind(slot))
		(cell.get_node("Tag/Margin/Name") as Label).text = SkillBarView.slot_name(slot).trim_suffix(" slot").to_upper()
		var button := _slot_button(slot)
		var at := Vector2(cell.size.x / 2.0, SkillBarView.SLOT_Y)
		if button.diamond:
			button.place(at, SkillBarView.MAIN_AREA, SkillBarView.MAIN_DIAMOND)
		else:
			button.place(at, SkillBarView.SMALL)
	get_viewport().size_changed.connect(_layout)
	_layout()
	hide()


## Stops the game and shows the cards, the first open one chosen. Not while the Console is open (as
## PauseMenu.open()), nor with nothing to learn.
func open() -> void:
	if Console.is_open() or visible or player.learning.waiting() == 0:
		return
	get_tree().paused = true
	Sounds.play(open_sound)
	_deal()
	show()
	_show_cards()
	opened.emit()


## One step back: from the slots to the cards, from the cards to the game.
func back() -> void:
	if Console.is_open():
		return
	Sounds.play(back_sound)
	if _place.visible:
		_show_cards()
	else:
		_close()


## Shows the Controller hints while a controller is the device in use. Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER


func _input(event: InputEvent) -> void:
	if visible:
		_tap.track(event, TAP_SLOP)
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_by_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_by_pointer = false


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_tap.cancel()


# Before the pause menu, which stands earlier in the HUD and would open on the same press.
func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		back()


# A card for each Skill of the Checkpoints, in their order.
func _deal() -> void:
	_chosen = null
	for old in _cards.get_children():
		_cards.remove_child(old)
		old.queue_free()
	var learning := player.learning
	var open_now := learning.open()
	for checkpoint in learning.checkpoints:
		for scene in checkpoint.skills:
			var card := CardScene.instantiate() as LearnCard
			_cards.add_child(card)
			var why_not := _why_closed(scene, checkpoint, open_now)
			card.show_skill(scene, why_not)
			card.choose(false)
			card.focus_entered.connect(_choose.bind(card))
			card.pressed.connect(_press.bind(card))
			if _chosen == null and why_not == "":
				_choose(card)


# What the tag on the card of `scene`, a Skill of `checkpoint`, says: why it can't be learned now, or nothing
# if it can.
func _why_closed(scene: PackedScene, checkpoint: Checkpoint, open_now: Array[PackedScene]) -> String:
	if player.knows(scene):
		return "LEARNED"
	if checkpoint.level > player.character_level.current:
		return "LEVEL %d" % checkpoint.level
	if scene not in open_now:
		return "AFTER %s" % (_cards.get_child(0) as LearnCard).title.to_upper()
	return ""


func _choose(card: LearnCard) -> void:
	if _chosen:
		_chosen.choose(false)
	_chosen = card
	card.choose(true)
	_learn.focus_neighbor_top = _learn.get_path_to(card)


# A tap only chooses, so a card can be looked at first. A key or the controller chose it by moving there.
func _press(card: LearnCard) -> void:
	_choose(card)
	if not _by_pointer:
		_show_slots()


func _show_cards() -> void:
	_pick.show()
	_place.hide()
	_chosen.grab_focus(_by_pointer)
	_scroll.ensure_control_visible.call_deferred(_chosen) # once the cards are laid out


func _show_slots() -> void:
	_pick.hide()
	_place.show()
	_ask.text = "Tap a button for %s" % _chosen.title
	var first := -1
	for slot in SkillBar.SLOTS:
		var cell := _cell(slot)
		var skill := player.skill_bar.skill_in(slot)
		_slot_button(slot).show_skill(skill)
		var title := cell.get_node("Title") as Label
		title.text = skill.title if skill else "Empty"
		title.theme_type_variation = &"TrayTitleInk" if skill else &"TrayTitleEmpty"
		if skill == null and first < 0:
			first = slot
	_cell(maxi(first, 0)).grab_focus(_by_pointer)


func _put_in(slot: int) -> void:
	if not _tap.allows():
		return
	player.learning.learn(_chosen.scene, slot)
	Sounds.play(learn_sound)
	_close()
	learned.emit(slot, _slot_button(slot).centre())


func _close() -> void:
	hide()
	get_tree().paused = false
	closed.emit()


func _cell(slot: int) -> Button:
	return get_node("%%Place/Tray/Cell%d" % slot) as Button


func _slot_button(slot: int) -> SkillSlotButton:
	return _cell(slot).get_node("Slot") as SkillSlotButton


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_content.position = inside.position
	_content.size = inside.size
