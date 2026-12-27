class_name SkillBar
extends Node
## The Skill bar (see GLOSSARY.md): the player's five Skill slots, each bound to one of the
## Character's Skills or to nothing. Slot 0 is the main slot, 1 to 4 the small ones in fan order.
## The same Skill may sit in several slots. The bar only says which slot asks to activate its
## Skill, and when; the Character activates it, and the Skill runs its own Cooldown.
## A Skill accepts one press (see Skill.can_press()), worked through in press order on the next
## physics frame when ready. Carrot Throw can take its press just before the Cooldown ends.
## A press may carry its own aim (a drag on touch), otherwise the Character aims the Skill.
## While a slot is held, a Skill whose Aim mode repeats
## while held is asked for again whenever it can activate, aimed where the hold steers it.
## Pausing, or the app losing focus, lets go of every slot. Disabled (its player is dead), it drops
## every press and hold and takes no new ones. The Character connects `activation_requested`.
## While the player is within reach of a Villager (see main_slot_uses), a press of the main
## slot asks to use that instead (`use_requested`): even with its Skill on Cooldown or the slot empty,
## and it takes no new hold, so nothing swings once the Conversation closes.

## `slot` asks to activate its Skill, which can activate. `aim` is the press's own aim, or NO_AIM to
## let the Character aim it.
signal activation_requested(slot: int, aim: Vector3)
## The Skill in `slot` changed; `skill` is null when the slot was emptied.
signal changed(slot: int, skill: Skill)
## The main slot was pressed while it uses what is within reach.
signal use_requested
## An interruption also ends any Aim waiting for a lift.
signal presses_cleared

const SLOTS := 5
const NONE := -1
## A press without its own aim.
const NO_AIM := Vector3.INF

## The Skill in the main slot at the start.
@export var main_skill: Skill
## The Skills in the small slots at the start, in fan order: the first goes in Slot 2. Slots past
## the last start empty.
@export var small_skills: Array[Skill] = []

## Whether a press of the main slot uses what is within reach instead of activating its Skill: the
## Character sets it each physics frame, true while a Reachable is within reach.
var main_slot_uses := false

var _slots: Array[Skill] = []
var _pressed: Dictionary[int, Vector3] = {} # slots and their aims in press order
var _held: Dictionary[int, Vector3] = {} # held slots, each with its steered aim (or NO_AIM)


func _init() -> void:
	_slots.resize(SLOTS)


func _ready() -> void:
	if main_skill:
		set_skill(0, main_skill)
	for i in small_skills.size():
		set_skill(i + 1, small_skills[i])


## The Skill in `slot`, or null when it is empty.
func skill_in(slot: int) -> Skill:
	return _slots[slot]


## Puts `skill` in `slot`, or empties it with null. A Skill without an Aim mode fails an assertion.
func set_skill(slot: int, skill: Skill) -> void:
	if skill:
		assert(skill.aim_mode != null, "%s has no Aim mode: a Skill in a Skill slot needs one." % skill.name)
	_pressed.erase(slot)
	_slots[slot] = skill
	changed.emit(slot, skill)


## Presses `slot`: asks to activate its Skill, aimed at `aim` (an offset on the ground) or, by default,
## by the Character. An empty slot or a Skill that can't take a press does nothing.
## A slot that uses what is within reach (see uses()) asks for that at once
## instead, whatever its Skill.
func press(slot: int, aim := NO_AIM) -> void:
	if process_mode == PROCESS_MODE_DISABLED:
		return
	if uses(slot):
		use_requested.emit()
		return
	press_skill(slot, aim)


## Presses `slot` as press() does, but for its Skill even within reach of something to use: for a press
## that began before it did, such as a thumb or a controller's button held to aim.
func press_skill(slot: int, aim := NO_AIM) -> void:
	if process_mode == PROCESS_MODE_DISABLED:
		return
	var skill := _slots[slot]
	if not skill or not skill.can_press():
		return
	for pressed: int in _pressed:
		if _slots[pressed] == skill:
			return # the first press keeps its aim, even with the Skill in two slots
	_pressed[slot] = aim


## Holds `slot` down (or lets go), steering its repeats toward `aim` (an offset on the ground),
## or letting the Character aim them with NO_AIM. A slot that uses what is within reach takes no
## new hold: its press paused the game, and a hold that came after the pause let go of the holds would
## swing once the game runs again. A hold from before it still steers.
func set_held(slot: int, held: bool, aim := NO_AIM) -> void:
	if process_mode == PROCESS_MODE_DISABLED:
		return
	if held and uses(slot) and not _held.has(slot):
		return
	if held:
		_held[slot] = aim
	else:
		_held.erase(slot)


## Whether a press of `slot` uses what is within reach instead of activating its Skill: the main slot,
## while main_slot_uses.
func uses(slot: int) -> bool:
	return slot == 0 and main_slot_uses


func _notification(what: int) -> void:
	# A binding held through a pause or a focus loss may be let go of unheard: Controls is
	# paused, or the engine releases keys without an event when the app loses focus.
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_DISABLED]:
		clear_presses()


## A queued press belongs to the Level it was made in. Keep the Cooldown itself running.
func clear_presses() -> void:
	_pressed.clear()
	_held.clear()
	presses_cleared.emit()


func _physics_process(_delta: float) -> void:
	advance()


## Asks for the pressed slots in press order, then the held ones whose Skill repeats. Presses are
## handled here, in the physics step, so the Skill can query the physics world. The Character
## answers each request at once, so a Skill activated by an earlier one can no longer activate for
## a later one in the same frame.
func advance() -> void:
	for slot: int in _pressed.keys():
		if not _pressed.has(slot): # an earlier activation may have paused the game
			continue
		if _slots[slot].early_press > 0.0 and not _slots[slot].is_ready():
			continue
		var aim := _pressed[slot]
		_pressed.erase(slot)
		_request(slot, aim)
	for slot: int in _held:
		var skill := _slots[slot]
		if skill and skill.aim_mode.repeats_while_held:
			_request(slot, _held[slot])


## Asks to activate the Skill in `slot`, aimed at `aim`, unless the slot was emptied or the
## Skill can no longer activate since the press (on Cooldown after an activation from another slot
## or a second press, or its Health cost no longer paid for).
func _request(slot: int, aim: Vector3) -> void:
	var skill := _slots[slot]
	if skill and skill.can_activate():
		activation_requested.emit(slot, aim)
