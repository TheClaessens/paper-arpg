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
## The Pick-up button shows between the main slot and the small ones while a Drop is near (PickUpButton).
## Sizes are in viewport units: on an iPhone 17 Pro, 1 pt is about 1.6 of them.

const SkillPictureScene := preload("res://ui/skill_picture.tscn")
## How long a Skill just learned flies to its slot, in seconds, and how large it starts.
const WELCOME_SECONDS := 0.5
const WELCOME_SCALE := 1.5

@export var player: Player
## Diameter of the main slot's touch area and of the small slots.
@export var main_size := 136.0
@export var small_size := 88.0
## The main slot's diamond: a square this wide, turned 45°, inside its round touch area (Q29).
@export var main_face_size := 108.0
## How far the small slots sit from the main slot's centre.
@export var fan_radius := 190.0
## The angle the four small slots spread over, centred on up-and-left.
@export_range(60.0, 130.0, 5.0, "suffix:°") var fan_spread := 110.0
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
var _was_paused := false # the tree was paused last frame

## Where the Pick-up button sits: this far from the main slot's centre, up and left, and this wide.
@export var pick_up_radius := 118.0
@export var pick_up_size := 68.0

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
	var paused := get_tree().paused
	if _was_paused and not paused:
		for slot in SkillBar.SLOTS:
			if _holding[slot]:
				_steer(slot, _thumb[slot])
	_was_paused = paused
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
	for slot in SkillBar.SLOTS:
		if not get_tree().paused or slot == _aiming_slot:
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
	flying.size = Vector2.ONE * small_size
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
	if not _aimed or (not _left_slot and drag.is_zero_approx()):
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
		player.hide_aim()
		return
	var skill := player.skill_bar.skill_in(slot)
	var aim := player.aim_from_drag(skill, drag, drag_full_range)
	player.skill_bar.set_held(slot, true, aim)
	player.show_aim(skill, aim, false)


## Whether a thumb at `at`, dragging `slot`, would cancel: back on the slot after leaving it.
## A short aim that never left the slot still counts.
func _over_cancel(slot: int, at: Vector2) -> bool:
	return _left_slot and _buttons[slot].covers(at)


func _layout() -> void:
	# Each small slot's centre from the main slot's: 0° is straight left of it, 90° straight up.
	var fan: Array[Vector2] = []
	var start := 45.0 - fan_spread / 2.0
	for i in range(1, SkillBar.SLOTS):
		var angle := deg_to_rad(start + (i - 1) * fan_spread / 3.0)
		fan.append(-fan_radius * Vector2(cos(angle), sin(angle)))
	# How far the bar's Stickers reach right of and below the main slot's centre, base and edges
	# included: they reach past the round touch areas, so they, not those, touch the margin.
	var reach := _buttons[0].drawn_reach(main_face_size)
	for i in fan.size():
		reach = reach.max(fan[i] + _buttons[i + 1].drawn_reach(small_size))
	var centre := SafeArea.within_margin(self).end - reach
	_buttons[0].place(centre, main_size, main_face_size)
	_place_badge(0, centre + Vector2(0.0, main_size / 2.0)) # centred under the diamond
	for i in fan.size():
		_buttons[i + 1].place(centre + fan[i], small_size)
		_place_badge(i + 1, centre + fan[i] + Vector2.ONE * small_size / 2.0 * sqrt(0.5)) # on the rim, lower right

	var pick_up_at := centre - Vector2.ONE * sqrt(0.5) * pick_up_radius
	pick_up.place(pick_up_at, pick_up_size)
	_put_badge(_pick_up_badge, pick_up_at + Vector2(-1.0, 1.0) * pick_up_size / 2.0 * sqrt(0.5))

	# Its lower right on the bottom margin, clear of the fan's leftmost slot.
	var left := centre.x + fan[0].x - small_size / 2.0
	_cancel_hint.position = Vector2(left - small_size / 4.0, SafeArea.within_margin(self).end.y) - _cancel_hint.size


func _place_badge(slot: int, at: Vector2) -> void:
	_put_badge(_badges[slot], at)


func _put_badge(badge: ButtonBadge, at: Vector2) -> void:
	badge.size = badge.get_combined_minimum_size()
	badge.position = at - badge.size / 2.0
