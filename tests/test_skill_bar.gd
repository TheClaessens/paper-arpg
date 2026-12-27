extends GutTest
## The Skill bar: five Skill slots, each Skill limited only by its own Cooldown. Presses on
## ready Skills ask for them in press order on the next physics frame, and an empty slot does
## nothing. Here a stand-in for the Character owns the Skills, and the test answers each request by
## activating the Skill.

var bar: SkillBar
var sword: Skill
var fire: Skill
var activated: Array[Skill] = []
var aims: Array[Vector3] = []


func before_each() -> void:
	var character: Character = autofree(Character.new()) # a stand-in, kept out of the tree
	sword = autofree(Skill.new())
	sword.character = character
	sword.cooldown = 0.4
	sword.aim_mode = AimMode.new()
	fire = autofree(Skill.new())
	fire.character = character
	fire.cooldown = 0.6
	fire.aim_mode = AimMode.new()
	bar = autofree(SkillBar.new())
	bar.set_skill(0, sword)
	bar.set_skill(1, fire)
	activated = []
	aims = []
	bar.activation_requested.connect(func(slot: int, aim: Vector3) -> void:
		var skill := bar.skill_in(slot)
		if skill.try_activate(aim, []):
			activated.append(skill)
			aims.append(aim))


## `seconds` pass: the Skills cool down (as each does in its own physics step), then the bar
## works through its presses and holds.
func _elapse(seconds: float) -> void:
	sword.cool_down(seconds)
	fire.cool_down(seconds)
	bar.advance()


func test_two_skills_pressed_in_one_frame_both_activate_in_press_order() -> void:
	bar.press(1)
	bar.press(0)
	_elapse(0.016)
	assert_eq(activated, [fire, sword] as Array[Skill])


func test_a_skill_pressed_twice_in_one_frame_activates_once() -> void:
	bar.set_skill(3, sword)
	bar.press(0)
	bar.press(3)
	_elapse(0.016)
	assert_eq(activated, [sword] as Array[Skill], "the second press finds it on Cooldown")


func test_an_empty_slot_does_nothing() -> void:
	assert_null(bar.skill_in(4))
	bar.press(4)
	_elapse(0.016)
	_elapse(1.0)
	assert_eq(activated, [] as Array[Skill])


func test_changing_a_slot_says_so() -> void:
	var changes: Array[int] = []
	bar.changed.connect(func(slot: int, _skill: Skill) -> void: changes.append(slot))
	bar.set_skill(2, sword)
	bar.set_skill(0, null)
	assert_eq(changes, [2, 0] as Array[int])
	assert_null(bar.skill_in(0), "emptied")


func test_a_skill_without_an_aim_mode_is_refused() -> void:
	var bare: Skill = autofree(Skill.new())
	bar.set_skill(2, bare)
	assert_engine_error("has no Aim mode")


# Cooldowns: a Skill's own clock, started by an activation. While it runs, the Skill can't be
# activated from any slot it sits in. Only a Skill with early_press accepts a press before then.

func test_a_cooling_skill_ignores_presses_in_every_slot() -> void:
	fire.cooldown = 4.0
	bar.set_skill(3, fire)
	bar.press(1)
	_elapse(0.016)
	_elapse(fire.cooldown - 0.05) # just before it is ready
	bar.press(3)
	_elapse(0.016)
	_elapse(1.0) # cooled down now, but the press was not kept
	assert_eq(activated, [fire] as Array[Skill])
	bar.press(3)
	_elapse(0.016)
	assert_eq(activated, [fire, fire] as Array[Skill])


func test_an_early_press_in_two_slots_waits_once_without_blocking_a_ready_skill() -> void:
	fire.early_press = 0.15
	bar.set_skill(3, fire)
	fire.start_cooldown(0.1)
	bar.press(1, Vector3.RIGHT)
	bar.press(3, Vector3.LEFT)
	bar.press(0)
	_elapse(0.016)
	assert_eq(activated, [sword] as Array[Skill])
	_elapse(0.1)
	_elapse(1.0)
	assert_eq(aims, [SkillBar.NO_AIM, Vector3.RIGHT] as Array[Vector3])


func test_interruptions_and_replacing_the_slot_drop_the_early_press() -> void:
	fire.early_press = 0.15
	for what: int in [Node.NOTIFICATION_PAUSED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_DISABLED]:
		fire.start_cooldown(0.1)
		bar.press(1)
		bar.notification(what)
		_elapse(0.2)
		assert_eq(activated.size(), 0)
	fire.start_cooldown(0.1)
	bar.press(1)
	bar.set_skill(1, sword)
	_elapse(0.2)
	assert_eq(activated.size(), 0)


# Drag to aim: a press can carry its own aim, which reaches the request as it was given.

func test_a_press_carries_its_aim_through() -> void:
	bar.press(1, Vector3(2.0, 0.0, 1.0))
	_elapse(0.016)
	assert_eq(aims, [Vector3(2.0, 0.0, 1.0)] as Array[Vector3])


# Holding: while a slot is held, a Skill that repeats while held is activated again the moment
# its Cooldown ends, aimed where the hold steers it.

func test_holding_repeats_a_repeating_skill() -> void:
	sword.aim_mode = preload("res://skills/aim_modes/steer.tres")
	bar.press(0)
	bar.set_held(0, true)
	_elapse(0.016)
	_elapse(0.4)
	_elapse(0.4)
	assert_eq(activated.size(), 3, "each time its Cooldown ends")
	bar.set_held(0, false)
	_elapse(1.0)
	assert_eq(activated.size(), 3, "letting go stops it")


func test_holding_does_not_repeat_other_skills() -> void:
	bar.press(1)
	bar.set_held(1, true)
	_elapse(0.016)
	_elapse(2.0)
	assert_eq(activated, [fire] as Array[Skill])


func test_a_hold_steers_the_next_activations() -> void:
	sword.aim_mode = preload("res://skills/aim_modes/steer.tres")
	bar.press(0)
	bar.set_held(0, true)
	_elapse(0.016)
	bar.set_held(0, true, Vector3(0.0, 0.0, 2.0))
	_elapse(0.4)
	assert_eq(aims, [SkillBar.NO_AIM, Vector3(0.0, 0.0, 2.0)] as Array[Vector3])


func test_pausing_lets_go() -> void:
	sword.aim_mode = preload("res://skills/aim_modes/steer.tres")
	bar.press(0)
	bar.set_held(0, true)
	_elapse(0.016)
	bar.propagate_notification(Node.NOTIFICATION_PAUSED) # the release may never arrive while paused
	_elapse(1.0)
	assert_eq(activated.size(), 1)


func test_losing_focus_lets_go() -> void:
	sword.aim_mode = preload("res://skills/aim_modes/steer.tres")
	bar.press(0)
	bar.set_held(0, true)
	_elapse(0.016)
	bar.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT) # the engine releases keys unheard
	_elapse(1.0)
	assert_eq(activated.size(), 1)


# A Skill its Character can't pay the Health cost of can't activate
# (.scratch/skill-can-activate/spec.md): the bar asks for it no more than for one on Cooldown.

## A Skill in slot 2 that costs 10 Health, of a zombie left with exactly 10; `requests` counts
## what the bar asks for.
func _unpaid(requests: Array[int]) -> Skill:
	var zombie: Enemy = add_child_autofree(preload("res://characters/enemy/zombie.tscn").instantiate())
	var costly := Skill.new()
	costly.cooldown = 0.4
	costly.health_cost = 10.0
	costly.aim_mode = preload("res://skills/aim_modes/steer.tres")
	zombie.add_skill(costly)
	zombie.health.damage(zombie.health.max_health - 10.0)
	bar.set_skill(2, costly)
	bar.activation_requested.connect(func(slot: int, _aim: Vector3) -> void: requests.append(slot))
	return costly


func test_a_press_on_a_skill_its_character_cant_pay_for_asks_for_nothing() -> void:
	var requests: Array[int] = []
	_unpaid(requests)
	bar.press(2)
	_elapse(0.016)
	assert_eq(requests, [] as Array[int])


func test_an_early_press_checks_payment_again_when_ready_and_never_waits_for_healing() -> void:
	var requests: Array[int] = []
	var costly := _unpaid(requests)
	costly.early_press = 0.15
	costly.character.health.heal(1.0)
	costly.start_cooldown(0.1)
	assert_true(costly.can_press())
	bar.press(2)
	costly.character.health.damage(1.0)
	costly.cool_down(0.1)
	bar.advance()
	costly.character.health.heal(1.0)
	bar.advance()
	assert_eq(requests.size(), 0)


func test_a_held_skill_that_cant_be_paid_for_asks_for_nothing_until_it_can() -> void:
	var requests: Array[int] = []
	var costly := _unpaid(requests)
	bar.set_held(2, true)
	_elapse(0.016)
	_elapse(0.4)
	assert_eq(requests, [] as Array[int])
	costly.character.health.heal(0.5)
	_elapse(0.016)
	assert_eq(requests, [2] as Array[int], "asked for once it can be paid")


# Rule 5 and edge case 4: within reach of a Villager the main slot talks instead of activating its
# Skill, even on Cooldown and even empty. Slots 2 to 5 work as always.

## Counts the bar's asks for a Conversation.
func _talks() -> Array[int]:
	var asked: Array[int] = []
	bar.use_requested.connect(func() -> void: asked.append(0))
	bar.main_slot_uses = true
	return asked


func test_a_press_of_the_main_slot_that_talks_asks_for_a_conversation_and_activates_nothing() -> void:
	var asked := _talks()
	bar.press(0)
	_elapse(0.016)
	assert_eq(asked.size(), 1, "one Conversation asked for")
	assert_eq(activated, [] as Array[Skill], "no swing")
	bar.press(1)
	_elapse(0.016)
	assert_eq(activated, [fire] as Array[Skill], "slot 2 works as always")
	assert_eq(asked.size(), 1, "and asks for no Conversation")


func test_the_main_slot_uses_even_on_cooldown_or_empty() -> void:
	bar.press(0)
	_elapse(0.016)
	assert_eq(activated, [sword] as Array[Skill], "on Cooldown now")
	var asked := _talks()
	bar.press(0)
	assert_eq(asked.size(), 1, "on Cooldown")
	bar.set_skill(0, null)
	bar.press(0)
	assert_eq(asked.size(), 2, "empty")


func test_a_dead_players_main_slot_doesnt_talk() -> void:
	var asked := _talks()
	bar.process_mode = Node.PROCESS_MODE_DISABLED # as the player's death sets it
	bar.press(0)
	assert_eq(asked.size(), 0)


# Edge case 2: the Controls hold a slot right after pressing it, and that hold would come after the
# Conversation's pause let go of every hold, so the Attack would swing once it ends. A slot that
# talks takes no new hold.
func test_the_main_slot_takes_no_new_hold_while_it_talks() -> void:
	sword.aim_mode = preload("res://skills/aim_modes/steer.tres") # repeats while held
	_talks()
	bar.press(0)
	bar.set_held(0, true)
	bar.main_slot_uses = false # the Conversation is over and the player walked away, still holding
	_elapse(0.016)
	_elapse(1.0)
	assert_eq(activated, [] as Array[Skill], "no hold, so no swing")


func test_a_hold_from_before_the_main_slot_talked_still_steers() -> void:
	sword.aim_mode = preload("res://skills/aim_modes/steer.tres")
	bar.set_held(0, true)
	_talks()
	bar.set_held(0, true, Vector3.LEFT)
	_elapse(0.016)
	assert_eq(aims, [Vector3.LEFT] as Array[Vector3], "steered while held")
