class_name SkillBarHud
extends Control
## The Skill bar on screen (see GLOSSARY.md): the main slot in the bottom right and the four
## small slots fanned around it, inside the safe-area margin. It follows the player's Skill bar,
## which the Skill bar view changes. Each slot shows its Skill's state (SkillSlotButton). While a
## controller is the device in use, each slot carries its Button badge.
##
## On touch, tapping a slot activates it (auto-aimed). Holding a Skill that repeats while held
## (the Attack) keeps activating it, even when the thumb lands during its Cooldown, and dragging
## steers it. A Skill whose Aim mode waits for the lift can instead be dragged off its slot: the
## Player shows where it would go, and lifting the thumb activates it there. Dragging back onto the
## slot and lifting there cancels it. A thumb taken away without lifting (the app losing focus, or
## the system cancelling the touch) ends its hold and its aim, and activates nothing. So does a
## change of the slot's Skill under the thumb.
## Within reach of a Villager, a thumb landing on the main slot starts its Conversation instead,
## whatever the slot's Aim mode, and that thumb is spent: it holds, aims and steers nothing, and
## its lift does nothing, before or after the Conversation.
## While a Skill is aimed by holding its button on a controller, the hint that says how to cancel shows
## left of the bar.
## The Pick-up button shows to the upper right of the main slot while a Drop is near (PickUpButton).
## Sizes are in viewport units: on an iPhone 17 Pro, 1 pt is about 1.6 of them.

const SkillPictureScene := preload("res://ui/skill_picture.tscn")
## How long a Skill just learned flies to its slot, in seconds, and how large it starts.
const WELCOME_SECONDS := 0.5
const WELCOME_SCALE := 1.5

@export var player: Player
## How far a thumb may wander from where it landed and still be a tap; past it, the drag aims.
## Kept just above a thumb's wobble: the spot follows the drag from the player outward, so a
## larger one would leave the ground right around the player out of reach.
@export var drag_deadzone := 8.0
## How far a thumb drags to aim a spot Skill its whole Range.
@export var drag_full_range := 177.0

var _buttons: Array[SkillSlotButton] = []
var _badges: Array[ButtonBadge] = [] # per slot, its Button badge; its action is the slot's
var _aiming_slot := SkillBar.NONE # the slot whose Skill is being dragged
var _aimed := false # the drag has left the deadzone, so lifting is no longer a tap
var _left_slot := false # the thumb has been off the slot, so coming back onto it cancels
var _holding: Array[bool] = [] # per slot: its thumb holds it down to repeat its Skill
var _landed: Array[Vector2] = [] # where each slot's thumb landed; its drags are measured from here
var _thumb: Array[Vector2] = [] # where each slot's thumb is now
var _resume_holds := false # an interruption cleared the Skill bar while the tree was paused

var _on_controller := false

@onready var pick_up: PickUpButton = $PickUpButton
@onready var _pick_up_badge: ButtonBadge = $PickUpBadge
@onready var _cancel_hint: Control = $CancelHint


func _enter_tree() -> void:
	# A finger lands on the slot, moves by the offset and lifts (a tap without one).
	Console.register(&"touch", _cmd_touch, &"Touch", "<1-5> [<dx> <dy>]", "A finger taps or drags a Skill slot.")


func _ready() -> void:
	_landed.resize(SkillBar.SLOTS)
	_thumb.resize(SkillBar.SLOTS)
	_holding.resize(SkillBar.SLOTS)
	for slot in SkillBar.SLOTS:
		var button := get_node("Slot%d" % slot) as SkillSlotButton
		button.touch_started.connect(_on_touch_started.bind(slot))
		button.touch_moved.connect(_on_touch_moved.bind(slot))
		button.touch_ended.connect(_on_touch_ended.bind(slot))
		button.touch_lost.connect(_let_go.bind(slot))
		button.show_skill(player.skill_bar.skill_in(slot))
		_buttons.append(button)
		_badges.append(get_node("Badge%d" % slot) as ButtonBadge)
	pick_up.player = player
	player.skill_bar.changed.connect(_on_slot_changed)
	player.skill_bar.presses_cleared.connect(_end_presses)
	player.skill_activated.connect(func(slot: int) -> void: _buttons[slot].show_held())
	get_viewport().size_changed.connect(_layout)
	_cancel_hint.resized.connect(_layout) # its size is known only once it is laid out
	_layout()


# Runs while paused too (process_mode ALWAYS). A pause lets go of every slot the Skill bar holds,
# since a key let go while paused goes unheard, but a thumb this HUD follows through the pause is
# still down: once play resumes, its slot is held again, steered as before.
func _process(_delta: float) -> void:
	if _resume_holds and not get_tree().paused:
		_resume_holds = false
		for slot in SkillBar.SLOTS:
			if _holding[slot]:
				_steer(slot, _thumb[slot])
	_cancel_hint.visible = player.aims_on_controller()
	_pick_up_badge.visible = _on_controller and pick_up.visible
	for slot in _buttons.size():
		_buttons[slot].button_held = Input.is_action_pressed(_badges[slot].action)
		var skill := player.skill_bar.skill_in(slot)
		_buttons[slot].ringed = skill != null and skill.uses_super_carrot()


## Shows each slot's Button badge while a controller is the device in use, none on touch (the
## start). Handed by the game scene.
func show_device(device: InputDevice.Device) -> void:
	_on_controller = device == InputDevice.Device.CONTROLLER
	for badge in _badges:
		badge.visible = _on_controller


func _on_slot_changed(slot: int, skill: Skill) -> void:
	_buttons[slot].show_skill(skill)
	_let_go(slot)


func _end_presses() -> void:
	_resume_holds = get_tree().paused
	for slot in SkillBar.SLOTS:
		if not _resume_holds or slot == _aiming_slot:
			_let_go(slot)
	player.hide_aim()


## A Level transition ends the old touches even while the Console has paused the tree.
func cancel_touches() -> void:
	pick_up.cancel_touch()
	for slot in SkillBar.SLOTS:
		_buttons[slot].cancel_touch()
		_let_go(slot)


## A Skill was just learned into `slot`: its picture flies there from `from`, and the slot lights up. Where
## the device asks for less motion it only lights up.
func welcome(slot: int, from: Vector2) -> void:
	var button := _buttons[slot]
	# accessibility_should_reduce_animation() says 1 for yes, 0 for no, -1 when it can't tell.
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		button.light_up()
		return
	var flying := SkillPictureScene.instantiate() as SkillPicture
	flying.texture = player.skill_bar.skill_in(slot).icon
	add_child(flying)
	flying.size = Vector2.ONE * SkillFan.diameter(slot)
	flying.pivot_offset = flying.size / 2.0
	flying.scale = Vector2.ONE * WELCOME_SCALE
	flying.position = from - flying.size / 2.0
	button.modulate.a = 0.0 # it isn't there yet
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(flying, ^"position", button.centre() - flying.size / 2.0, WELCOME_SECONDS)
	tween.parallel().tween_property(flying, ^"scale", Vector2.ONE, WELCOME_SECONDS)
	tween.tween_callback(func() -> void:
		flying.queue_free()
		button.modulate.a = 1.0
		button.light_up())


func _cmd_touch(args: PackedStringArray) -> String:
	var dragged := args.size() == 3 and args[1].is_valid_float() and args[2].is_valid_float()
	if not (args.size() == 1 or dragged) or not args[0].is_valid_int() or args[0].to_int() not in range(1, SkillBar.SLOTS + 1):
		return "Usage: touch <1-5> [<dx> <dy>]"
	var slot := args[0].to_int() - 1
	var at := _buttons[slot].centre()
	var to := at + (Vector2(args[1].to_float(), args[2].to_float()) if dragged else Vector2.ZERO)
	# The same signals a real finger sends.
	_buttons[slot].touch_started.emit(at)
	if dragged:
		_buttons[slot].touch_moved.emit(to)
	_buttons[slot].touch_ended.emit(to)
	return "touch %d by %s %s" % [slot + 1, args[1], args[2]] if dragged else "touch %d" % (slot + 1)


func _on_touch_started(at: Vector2, slot: int) -> void:
	_landed[slot] = at
	_thumb[slot] = at
	if player.skill_bar.uses(slot):
		# Never held nor aimed, so its drag, its lift and the end of the pause do nothing.
		player.skill_bar.press(slot)
		return
	var skill := player.skill_bar.skill_in(slot)
	if skill == null:
		return
	if skill.aim_mode.waits_for_lift:
		# One aim at a time, as soon as the Skill takes presses.
		if skill.can_press() and _aiming_slot == SkillBar.NONE:
			_aiming_slot = slot # activated when the thumb lifts
			_aimed = false
			_left_slot = false
	else:
		player.skill_bar.press(slot) # ignored while the Skill can't activate
		if skill.aim_mode.repeats_while_held:
			_holding[slot] = true
			player.skill_bar.set_held(slot, true) # activated the moment it can activate


func _on_touch_moved(at: Vector2, slot: int) -> void:
	_thumb[slot] = at
	if get_tree().paused:
		return
	if _holding[slot]:
		_steer(slot, at)
	if slot != _aiming_slot:
		return
	var drag := at - _landed[slot]
	_aimed = _aimed or drag.length() > drag_deadzone
	_left_slot = _left_slot or not _buttons[slot].covers(at)
	if not _aimed:
		return
	var cancelling := _over_cancel(slot, at)
	var skill := player.skill_bar.skill_in(slot)
	player.show_aim(skill, player.aim_from_drag(skill, drag, drag_full_range), cancelling)


## The thumb on `slot` is gone without lifting, or its Skill changed under it: its hold and its
## aim end, and nothing is activated. A lift runs it first, then activates the aim it ended.
func _let_go(slot: int) -> void:
	if _holding[slot]:
		_holding[slot] = false
		player.skill_bar.set_held(slot, false)
		if _aiming_slot == SkillBar.NONE:
			player.hide_aim()
	if slot == _aiming_slot:
		_aiming_slot = SkillBar.NONE
		player.hide_aim()


func _on_touch_ended(at: Vector2, slot: int) -> void:
	var aiming := slot == _aiming_slot
	_let_go(slot)
	var skill := player.skill_bar.skill_in(slot)
	if not aiming or get_tree().paused or skill == null:
		return
	var drag := at - _landed[slot]
	if (not _aimed and drag.length() <= drag_deadzone) or (not _left_slot and drag.is_zero_approx()):
		# A tap, or a drag that never left the slot and came back to where it began: auto-aimed.
		# The thumb landed for the Skill, so the lift is its press even within reach of a Reachable by now.
		player.skill_bar.press_skill(slot)
	elif not _over_cancel(slot, at):
		player.skill_bar.press_skill(slot, player.aim_from_drag(skill, drag, drag_full_range))


## Steers a held slot's repeats along the drag, showing where they go; inside the deadzone
## they are auto-aimed again.
func _steer(slot: int, at: Vector2) -> void:
	var drag := at - _landed[slot]
	if drag.length() <= drag_deadzone:
		player.skill_bar.set_held(slot, true)
		if _aiming_slot == SkillBar.NONE:
			player.hide_aim()
		return
	var skill := player.skill_bar.skill_in(slot)
	var aim := player.aim_from_drag(skill, drag, drag_full_range)
	player.skill_bar.set_held(slot, true, aim)
	if _aiming_slot == SkillBar.NONE:
		player.show_aim(skill, aim, false)


## Whether a thumb at `at`, dragging `slot`, would cancel: back on the slot after leaving it.
## A short aim that never left the slot still counts.
func _over_cancel(slot: int, at: Vector2) -> bool:
	return _left_slot and _buttons[slot].covers(at)


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	var fan := SkillFan.centers(inside)
	for slot in SkillBar.SLOTS:
		var diameter := SkillFan.diameter(slot)
		_buttons[slot].place(fan[slot], diameter)
		var badge_offset := Vector2(0.0, 55.0) if slot == 0 else Vector2(27.0, 29.0)
		_put_badge(_badges[slot], fan[slot] + badge_offset)

	var pick_up_at := SkillFan.pick_up_center(inside)
	pick_up.place(pick_up_at, SkillFan.PICK_UP_DIAMETER)
	_put_badge(_pick_up_badge, pick_up_at + Vector2(25.0, 25.0))

	var left := fan[1].x - SkillFan.diameter(1) / 2.0
	_cancel_hint.position = Vector2(left - 24.0, inside.end.y) - _cancel_hint.size


func _put_badge(badge: ButtonBadge, at: Vector2) -> void:
	badge.size = badge.get_combined_minimum_size()
	badge.position = at - badge.size / 2.0
