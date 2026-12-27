class_name Player
extends Character
## The player's Character (see GLOSSARY.md), of the player's Faction. Its Controls tell it
## where to walk, relative to the camera (pushing up walks up the screen), and which Skill
## slots of its Skill bar the player presses. It activates one of its Skills (see Character) when
## its Skill bar asks: aimed at the mouse cursor, along the right stick while it is pushed, or
## else auto-aimed (see _aim_for()). Holding a controller's button aims a Skill by hand first (see
## ControllerAim).
## At 0 Health it dies as every Character does (see Character._die()), and its Controls, Skills
## and Skill bar stop, but it stays: restoring its Health ends its death (see _restore()).
## Each physics frame it looks for something to use within reach, a Villager (see
## update_reach()): that one shows its hint, and the main slot uses it instead of activating its Skill
## (`use_requested`).

## A Skill in `slot` was activated (the HUD presses its button in).
signal skill_activated(slot: int)
## The main slot was pressed within reach of `thing`: the game scene starts a Villager's Conversation.
signal use_requested(thing: Reachable)

## How near the mouse cursor's spot a hostile Hurtbox must be to be highlighted.
const HOVER_REACH := 1.0
## How long the player keeps facing what a Skill was aimed at before the walk takes Facing back.
const FACE_AIM_TIME := 0.35
## Auto-aim takes a Hurtbox at most this far either side of Facing.
const AUTO_AIM_ANGLE := 60.0
## The proof Modifiers the `modifier` console command switches, and the Build's `support` and
## `socket` commands take as Supports, by the name they take.
const PROOF_MODIFIERS: Dictionary[String, Modifier] = {
	"spell-cooldown": preload("res://skills/modifiers/spell_cooldown.tres"),
	"pierce": preload("res://skills/modifiers/pierce.tres"),
	"spell-range": preload("res://skills/modifiers/placeholder_spell_range.tres"),
	"projectile-count": preload("res://skills/modifiers/placeholder_projectile_count.tres"),
	"chain": preload("res://skills/modifiers/placeholder_chain.tres"),
	"burst-at-end": preload("res://skills/modifiers/placeholder_burst_at_end.tres"),
	"burst-on-kill": preload("res://skills/modifiers/placeholder_burst_on_kill.tres"),
	"health-cost": preload("res://skills/modifiers/placeholder_health_cost.tres"),
	"after-kill": preload("res://skills/modifiers/placeholder_after_kill.tres"),
}

## The fox's Portrait, beside the ribbon on the left during a Conversation: its Appearance's.
var portrait: Portrait:
	get:
		return appearance.portrait

## The player's Facing (see GLOSSARY.md): a unit direction on the ground. It follows the right
## stick while that is pushed, the mouse cursor once the mouse moves, otherwise the movement.
var facing := Vector3.RIGHT

var skill_bar: SkillBar:
	get:
		return $SkillBar

var _face_aim_left := 0.0 # time left facing the last activation's aim
var _facing_throw := false # a quick Burrow can turn away from a throw at once
var _early_stick := Vector3.ZERO # the right stick can spring back before the button lifts
var _reached: Reachable # what it can use from where it stands; ask reached(), as it may be gone since

@onready var _controls: Controls = $Controls
@onready var _controller_aim: ControllerAim = $ControllerAim
@onready var _facing_arrow: Node3D = $FacingArrow
@onready var _aim_marker: AimMarker = $AimMarker
@onready var _hover_ring: Node3D = $HoverRing
@onready var _super_carrot_row: SuperCarrotRow = $SuperCarrotRow
## Its Character level and Experience.
@onready var character_level: CharacterLevel = $CharacterLevel
## Which Drops its kills leave.
@onready var drops: Drops = $Drops
## Its Build: the collection of Supports and the changes to its Skills' trees and Sockets.
@onready var build: Build = $Build
## The Gear and the Stamps it has found, and the Sockets they sit in.
@onready var satchel: Satchel = $Satchel
@onready var learning: Learning = $Learning
## The Drop it can pick up from where it stands.
@onready var pick_up: PickUp = $PickUp
## What the fox wears, which its Standee, its Portrait and the pause menu's Standee show. Found when
## asked, not when ready, so the pause menu's Standee can wear it before the Player is ready.
var appearance: Appearance:
	get:
		return $Appearance as Appearance


# Registered while in the tree, so a reloaded scene's new Player takes the command over.
func _enter_tree() -> void:
	# Before the Standee is ready, as it sizes its card from its frames.
	($Standee as Standee).frames = appearance.frames
	Console.register(&"tp", _cmd_tp, &"World", "<x> <z>", "Move the player to a spot on the ground.")
	Console.register(&"bar", _cmd_bar, &"Player", "<1-5> <skill|empty>", "Put a Skill in a slot (1 is the main slot).")
	Console.register(&"activate", _cmd_activate, &"Player", "<1-5> [<x> <z>]", "Press a Skill slot, auto-aimed or at an offset.")
	Console.register(&"damage", _cmd_damage, &"Player", "<amount>", "Take Damage off the player's Health.")
	Console.register(&"heal", _cmd_heal, &"Player", "<amount>", "Heal the player's Health.")
	Console.register(&"supercarrots", _cmd_supercarrots, &"Player", "<count>", "Gain Super carrots.")
	Console.register_toggle(&"immortal", _cmd_immortal, &"Player", "Keep the player's Health at 1 or above.", _is_immortal)
	# Lists them, its Timed Modifiers, each Skill's Sockets, and why each applies to each Skill.
	Console.register(&"modifier", _cmd_modifier, &"Player", "[<modifier> on|off]", "Switch a proof Modifier, or list them.")
	Console.register_values(&"skill", _skill_names)
	Console.register_values(&"modifier", _proof_modifier_names)


func _ready() -> void:
	super()
	facing = _controls.ground_axes()[0] # screen right
	skill_bar.activation_requested.connect(_on_activation_requested)
	skill_bar.use_requested.connect(_on_use_requested)
	_controls.slot_pressed.connect(_on_slot_pressed)
	_controls.slot_released.connect(_controller_aim.lift)
	_controls.slot_released.connect(skill_bar.set_held.bind(false))
	_controls.aim_cancelled.connect(_controller_aim.cancel)
	_controls.pick_up_pressed.connect(pick_up.take)
	_controller_aim.let_go.connect(_on_controller_aim_let_go)
	_controller_aim.hidden.connect(hide_aim)
	skill_bar.changed.connect(_on_slot_changed)
	skill_bar.presses_cleared.connect(_controller_aim.cancel)
	killed.connect(_on_killed)
	build.player = self
	drops.player = self
	pick_up.player = self
	satchel.start(self)
	learning.player = self
	build.points_changed.connect(_show_super_carrots)
	character_level.gained.connect(func() -> void: build.points += 1) # the only source of points in play
	super_carrots.changed.connect(_show_super_carrots)
	_show_super_carrots()


## Its Hit killed `victim`: it earns the kill's Experience, and it rolls for a Drop where `victim`
## stands. Each Character level gained gives a point.
func _on_killed(victim: Character) -> void:
	character_level.earn_kill()
	satchel.on_killed(victim)
	drops.leave(victim)


## Makes it `share` faster than it is by itself, such as 0.1 for 10%, until told another.
func quicken(share: float) -> void:
	_movement.quicker = share


## Armour reduces the Hit first. Headwear and a ready Shell then block a fixed amount.
func damage_of(snapshot: Snapshot) -> float:
	var after_armour := super(snapshot) * (1.0 - minf(satchel.stat(Stat.Id.ARMOUR), 100.0) / 100.0)
	return maxf(0.0, after_armour - satchel.blocked())


## Picks up a carrot that heals `heals`: it heals that much, at full Health for nothing, and gains a
## Super carrot if one of its Skills can spend it.
func pick_up_carrot(heals: float) -> void:
	health.heal(heals)
	if can_spend_super_carrots():
		super_carrots.gain(1)
	satchel.on_carrot_picked_up()


## Whether one of its Skills can spend Super carrots, slotted or not, as they belong to the Class: then
## picking up a carrot gives one.
func can_spend_super_carrots() -> bool:
	return skills.any(func(skill: Skill) -> bool: return skill.can_spend_super_carrots())


## Leaves it with only the Skills of `scenes`, in the slots in order: how an Act starts it.
func start_with(scenes: Array[PackedScene]) -> void:
	for slot in SkillBar.SLOTS:
		skill_bar.set_skill(slot, null)
	for skill in skills:
		$Skills.remove_child(skill) # now, so none of them counts as known
		skill.queue_free()
	for scene in scenes:
		learn(scene)


## Gives it the Skill of `scene`, in the first empty Skill slot, or in none when all are full. Nothing if
## it knows that Skill.
func learn(scene: PackedScene) -> void:
	if knows(scene):
		return
	var skill := scene.instantiate() as Skill
	add_skill(skill)
	for slot in SkillBar.SLOTS:
		if skill_bar.skill_in(slot) == null:
			skill_bar.set_skill(slot, skill)
			return


## Whether it has the Skill of `scene`, slotted or not.
func knows(scene: PackedScene) -> bool:
	for skill in skills:
		if skill.scene_file_path == scene.resource_path:
			return true
	return false


## The row over its Standee shows once one of its Skills can spend Super carrots, or while it holds any.
func _show_super_carrots() -> void:
	_super_carrot_row.show_held(super_carrots.held, super_carrots.most)
	_super_carrot_row.visible = not health.is_dead() and not is_underground and (super_carrots.held > 0 or can_spend_super_carrots())


# Moves by its velocity. A big Enemy that comes to stand on it in a corner pushes it out of its own body,
# into the wall, where it would stay stuck: then it moves from where it stood, and that Enemy doesn't
# block it.
func _slide() -> void:
	var stood := global_position
	var going := velocity
	move_and_slide()
	var space := get_world_3d().direct_space_state
	if not LandingSpot.in_obstacle(space, global_position) or LandingSpot.in_obstacle(space, stood):
		return
	global_position = stood
	velocity = going
	var blocked_by := collision_mask
	collision_mask &= ~LandingSpot.ENEMIES
	move_and_slide()
	collision_mask = blocked_by


func _physics_process(delta: float) -> void:
	if is_underground: # Burrow moves it
		_hover_ring.hide()
		update_reach()
		return
	_controller_aim.advance(delta, _controls.aim_push())
	var aiming := _controller_aim.showing # stands still, turned to where either stick points
	var direction := Vector3.ZERO if aiming else _controls.move_direction()
	velocity = _movement.next_velocity(velocity, direction, delta)
	_slide()
	var aim := _controls.aim_direction()
	if aiming:
		_early_stick = Vector3.ZERO # the visible Aim now keeps its own history
	elif _controller_aim.slot != SkillBar.NONE and not aim.is_zero_approx():
		if not skill_bar.skill_in(_controller_aim.slot).is_ready():
			_early_stick = aim
	if aiming and aim.is_zero_approx():
		aim = _controls.move_direction()
	_face_aim_left = maxf(0.0, _face_aim_left - delta)
	if not aim.is_zero_approx():
		facing = aim
	elif _face_aim_left > 0.0:
		pass # still facing the last activation's aim
	elif _controls.leads_with_mouse():
		facing = _facing_toward_cursor()
	elif not direction.is_zero_approx():
		facing = direction
	_highlight_hovered()
	_facing_arrow.basis = Basis.looking_at(facing)
	_standee.face(facing)
	_standee.play(&"idle" if velocity.is_zero_approx() else &"walk")
	if aiming:
		_show_controller_aim()
	_aim_marker.refresh()
	update_reach()


## Finds what it can use from where it stands (Reachable.nearest()). When that changes, the one it left
## hides its hint and the one it reached shows it, and the Skill bar learns whether the main slot uses
## it. A player dead or underground reaches none.
func update_reach() -> void:
	var things: Array[Reachable] = []
	if not health.is_dead() and not is_underground:
		things.assign(get_tree().get_nodes_in_group(Reachable.GROUP))
	var found := Reachable.nearest(things, global_position)
	var left := reached()
	_reached = found
	skill_bar.main_slot_uses = found != null
	if found != left:
		if left:
			left.show_hint(false)
		if found:
			found.show_hint(true)


## What it can use from where it stood last physics frame, or null. One gone with its Level isn't.
func reached() -> Reachable:
	return _reached if _still_here(_reached) else null


## The main slot was pressed to use what is within reach: asks for that, unless it left the tree since (a
## Level change before this physics frame looked again).
func _on_use_requested() -> void:
	if reached():
		use_requested.emit(_reached)


## Whether `thing` is still in the game: not null, not freed, not taken out with its Level.
## A Variant: a freed Reachable can't be passed as any Object, as the engine checks its class.
static func _still_here(thing: Variant) -> bool:
	return is_instance_valid(thing) and (thing as Node).is_inside_tree()


## Turns to face `spot` on the ground at once, its Standee too: at a Conversation's start, toward
## the Villager. Its Facing stays there, so play doesn't turn it back until it moves or aims.
func face_toward(spot: Vector3) -> void:
	facing = facing_toward(global_position, spot, facing)
	_facing_arrow.basis = Basis.looking_at(facing)
	_standee.face(facing)


## The player pressed `slot`: on a controller, a Skill that waits for the lift on touch waits for the
## button to be let go of too, if it can take a press. Anything else is pressed and held at once. Either
## way a Skill that goes ahead lets go of the one still being aimed.
func _on_slot_pressed(slot: int, on_controller: bool) -> void:
	var skill := skill_bar.skill_in(slot)
	if on_controller and skill and not skill_bar.uses(slot):
		if skill.can_press():
			_controller_aim.lift(_controller_aim.slot)
			if skill.aim_mode.waits_for_lift:
				_controller_aim.start(slot)
				_early_stick = Vector3.ZERO if skill.is_ready() else _controls.aim_direction()
		if skill.aim_mode.waits_for_lift:
			return
	skill_bar.press(slot)
	skill_bar.set_held(slot, true)


## The button held to aim `slot` was let go of: its Skill goes where `push` aims it, or as a quick press
## sends it. The press began it, so it never talks to a Villager reached since.
func _on_controller_aim_let_go(slot: int, push: Vector2) -> void:
	var skill := skill_bar.skill_in(slot)
	var aim := _aim_from_push(skill, push)
	if not aim.is_finite() and (not skill.is_ready() or not _early_stick.is_zero_approx()):
		var stick := _controls.aim_direction()
		if stick.is_zero_approx():
			stick = _early_stick
		if not stick.is_zero_approx():
			aim = stick * _range_of(skill)
	skill_bar.press_skill(slot, aim)


## The Skill in `slot` changed under the button held to aim it.
func _on_slot_changed(slot: int, _skill: Skill) -> void:
	if slot == _controller_aim.slot:
		_controller_aim.cancel()


## Where a stick's `push` aims `skill`, or NO_AIM for a stick at rest.
func _aim_from_push(skill: Skill, push: Vector2) -> Vector3:
	return SkillBar.NO_AIM if push.is_zero_approx() else aim_from_drag(skill, push, 1.0)


## Shows where the Skill whose button is held would go: with the sticks at rest, where a quick press
## sends it.
func _show_controller_aim() -> void:
	var skill := skill_bar.skill_in(_controller_aim.slot)
	var aim := _aim_from_push(skill, _controls.aim_push())
	show_aim(skill, aim if aim.is_finite() else _aim_for(skill), false)


## Whether the player aims a Skill by holding its button on a controller: the HUD shows how to cancel.
func aims_on_controller() -> bool:
	return _controller_aim.showing


## Activates the Skill in `slot`, aimed at `given_aim` or, with NO_AIM, by the player.
func _on_activation_requested(slot: int, given_aim: Vector3) -> void:
	var skill := skill_bar.skill_in(slot)
	var aim := given_aim if given_aim.is_finite() else _aim_for(skill)
	# One list for both: the activation may give a Timed Modifier, which its own Snapshot doesn't have.
	var made_with := activation_modifiers()
	var goes := aim
	if skill.aim_mode.holds == AimMode.Holds.SPOT:
		goes = skill.spot_for(aim, skill.number(Skill.RANGE, made_with)) # Burrow's can lie another way
	var applied := skill.snapshot(made_with).applied
	if not skill.try_activate(aim, made_with):
		return
	_use_up(applied)
	facing = (aim if goes.is_zero_approx() else goes).normalized() # turn to where it acts, for a moment
	_standee.face(facing) # now: underground, the next physics frames don't
	_face_aim_left = FACE_AIM_TIME
	_facing_throw = skill is Throw
	# A movement Skill shows its own animation instead. The tags are the activation's Snapshot's, after
	# Modifiers: the same Modifiers make the same Snapshot, but for the Super carrot it has just spent.
	if SkillTag.MOVEMENT not in skill.snapshot(made_with).tags:
		_standee.release(&"swing" if skill is Attack else &"release")
	skill_activated.emit(slot)


## Ends each of its Timed Modifiers that lasts for one activation, as one it `applied` to went ahead.
func _use_up(applied: Array[Modifier]) -> void:
	for modifier in applied:
		if modifier.once:
			timed.erase(modifier)


## Goes underground as every Character does, and hides what follows it above the ground.
func go_underground() -> void:
	super()
	_facing_arrow.hide()
	_show_super_carrots()


## Comes up as every Character does, and shows again what follows it.
func come_up() -> void:
	super()
	_facing_arrow.visible = not health.is_dead()
	_show_super_carrots()


## Dies as every Character does, stops its Controls, Skills and Skill bar, and hides what follows
## its Facing and the mouse cursor.
func _die() -> void:
	super()
	_stop(true)
	_hover_ring.hide()
	hide_aim()
	super_carrots.lose_all()
	_show_super_carrots()
	update_reach() # its _physics_process no longer runs, so it lets go of the Villager now


## Restored as every Character is: its Controls, Skills and Skill bar start again, and it shows
## its Facing.
func _restore() -> void:
	super()
	_stop(false)
	_facing_arrow.show()
	_show_super_carrots()


## Stops its Controls (no input) and the aim a button holds, its Skills (their Cooldowns hold) and its
## Skill bar (it drops and refuses presses and holds), or starts them again.
func _stop(stopped: bool) -> void:
	for node: Node in [_controls, _controller_aim, $Skills, skill_bar]:
		node.process_mode = PROCESS_MODE_DISABLED if stopped else PROCESS_MODE_INHERIT


## The aim on the ground for a thumb `drag` on screen, as `skill`'s Aim mode makes it (see
## AimMode.aim_from_drag()).
func aim_from_drag(skill: Skill, drag: Vector2, full_drag: float) -> Vector3:
	var axes := _controls.ground_axes()
	return skill.aim_mode.aim_from_drag(drag, axes[0], axes[1], _range_of(skill), full_drag)


## Shows where `skill` would go if activated now with `aim`, greyed out while `cancelling`. A dead
## player shows none.
func show_aim(skill: Skill, aim: Vector3, cancelling: bool) -> void:
	if health.is_dead():
		return
	_aim_marker.show_aim(skill, aim, _range_of(skill), cancelling)
	# The line and the turned print show the drag, with the gathered pose for a Throw that
	# gathers. The gold arrow still shows the actual Facing.
	var throw := skill as Throw
	var turning := throw != null and not cancelling and not aim.is_zero_approx()
	_standee.gather(aim if turning else Vector3.ZERO, throw != null and throw.gathers)


func hide_aim() -> void:
	_aim_marker.hide()
	_standee.gather(Vector3.ZERO)


## Where `skill` goes, as an offset on the ground: exactly at the mouse cursor, along a pushed
## right stick, or else auto-aimed. Burrow follows Facing or the direction the player walks while
## still turned toward a throw. A Skill activated around the player ignores it.
func _aim_for(skill: Skill) -> Vector3:
	var reach := _range_of(skill)
	if skill.aim_mode.holds == AimMode.Holds.NOTHING:
		return facing * reach
	if _controls.leads_with_mouse():
		var point: Variant = _controls.cursor_on_ground(global_position.y)
		if point != null:
			var offset := (point as Vector3) - global_position
			offset.y = 0.0
			if offset.length() > 0.05:
				return offset
	var stick := _controls.aim_direction()
	if not stick.is_zero_approx():
		return stick * reach
	if SkillTag.MOVEMENT in skill.tags:
		if _facing_throw and _face_aim_left > 0.0:
			var moving := _controls.move_direction()
			if not moving.is_zero_approx():
				return moving * reach
		return facing * reach
	return skill.auto_aimed(_auto_aim(reach, skill is Throw))


## Where Auto-aim points, as an offset on the ground from the Character: the nearest of
## `target_offsets` within AUTO_AIM_ANGLE of `facing`, or else along `facing`. Never farther
## than `skill_range`. Which Hurtboxes are within Range is the caller's to ask (see _auto_aim()).
static func auto_aim(facing: Vector3, skill_range: float, target_offsets: Array[Vector3]) -> Vector3:
	var best := facing * skill_range
	var best_distance := INF
	for offset in target_offsets:
		var flat := Vector3(offset.x, 0.0, offset.z)
		var distance := flat.length()
		if distance < best_distance and rad_to_deg(flat.angle_to(facing)) <= AUTO_AIM_ANGLE:
			best = flat.limit_length(skill_range)
			best_distance = distance
	return best


## Auto-aim from where the player stands along its Facing (see auto_aim()), as far as `reach`:
## a Skill's Range as it stands now. A hostile Hurtbox within reach whose centre is past it is
## aimed at as far as the reach. Throws skip enemies behind walls.
func _auto_aim(reach: float, needs_sight: bool) -> Vector3:
	var offsets: Array[Vector3] = []
	var world := get_world_3d()
	var mask := Faction.hostile_mask(faction)
	var targets := Hurtbox.in_sight(world, global_position, reach, mask) if needs_sight else Hurtbox.around(world, global_position, reach, mask)
	for hostile in targets:
		offsets.append(hostile.global_position - global_position)
	return auto_aim(facing, reach, offsets)


## `skill`'s Range as it stands now, with the list its activations are made with: aiming isn't an
## activation, so it follows Modifiers that come and go, and a Super carrot's.
func _range_of(skill: Skill) -> float:
	return skill.activation_snapshot(activation_modifiers()).number(Skill.RANGE)


## Its Modifiers and Timed Modifiers (see Character.activation_modifiers()), then the Synergies of
## each Skill in its Skill bar, once for a Skill in several slots: emptying a slot takes its
## Synergies away from the next activation.
func activation_modifiers() -> Array[Modifier]:
	var all := super()
	for skill in slotted_skills():
		all.append_array(skill.synergies())
	all.append_array(satchel.modifiers())
	return all


## The Skills in its Skill bar, in slot order, once for a Skill in several slots.
func slotted_skills() -> Array[Skill]:
	var slotted: Array[Skill] = []
	for slot in SkillBar.SLOTS:
		var skill := skill_bar.skill_in(slot)
		if skill and skill not in slotted:
			slotted.append(skill)
	return slotted


func _cmd_tp(args: PackedStringArray) -> String:
	if args.size() != 2 or not args[0].is_valid_float() or not args[1].is_valid_float():
		return "Usage: tp <x> <z>"
	come_up() # or Burrow would move it on
	global_position = Vector3(args[0].to_float(), 0.0, args[1].to_float())
	velocity = Vector3.ZERO
	return "tp %s %s" % [args[0], args[1]]


func _cmd_bar(args: PackedStringArray) -> String:
	if args.size() != 2 or not args[0].is_valid_int() or args[0].to_int() not in range(1, SkillBar.SLOTS + 1):
		return "Usage: bar <1-5> <skill|empty>"
	var slot := args[0].to_int() - 1
	if args[1].to_lower() == "empty":
		skill_bar.set_skill(slot, null)
		return "bar %d empty" % (slot + 1)
	var skill := skill_named(args[1])
	if skill == null:
		return unknown_skill(args[1])
	skill_bar.set_skill(slot, skill)
	return "bar %d %s" % [slot + 1, skill.title]


## The player's Skill whose node name is `name`, in any case, or null. For the Console commands
## that name a Skill: the player's and its Build's.
func skill_named(name: String) -> Skill:
	for skill in skills:
		if String(skill.name).to_lower() == name.to_lower():
			return skill
	return null


## What a Console command says when the player has no Skill named `name`.
func unknown_skill(name: String) -> String:
	return "Unknown Skill '%s'. The player has: %s" % [name, ", ".join(_skill_names())]


func _cmd_activate(args: PackedStringArray) -> String:
	var aimed := args.size() == 3 and args[1].is_valid_float() and args[2].is_valid_float()
	if not (args.size() == 1 or aimed) or not args[0].is_valid_int() or args[0].to_int() not in range(1, SkillBar.SLOTS + 1):
		return "Usage: activate <1-5> [<x> <z>]"
	var slot := args[0].to_int() - 1
	if aimed:
		skill_bar.press(slot, Vector3(args[1].to_float(), 0.0, args[2].to_float()))
		return "activate %d at %s %s" % [slot + 1, args[1], args[2]]
	skill_bar.press(slot)
	return "activate %d" % (slot + 1)


func _cmd_damage(args: PackedStringArray) -> String:
	return _change_health(args, "damage", health.damage)


func _cmd_heal(args: PackedStringArray) -> String:
	return _change_health(args, "heal", health.heal)


## Runs the `command` console command: `change` the player's Health by the amount in `args`, then
## says what it is now, rounded.
func _change_health(args: PackedStringArray, command: String, change: Callable) -> String:
	if args.size() != 1 or not args[0].is_valid_float() or args[0].to_float() < 0.0:
		return "Usage: %s <amount>" % command
	change.call(args[0].to_float())
	return "Health %d" % roundi(health.current)


func _cmd_supercarrots(args: PackedStringArray) -> String:
	if args.size() != 1 or not args[0].is_valid_int() or args[0].to_int() < 1:
		return "Usage: supercarrots <count>"
	super_carrots.gain(args[0].to_int())
	return "Super carrots %d" % super_carrots.held


func _is_immortal() -> bool:
	return health.immortal


## The player's Skills' names, as the Console's commands take them.
func _skill_names() -> PackedStringArray:
	var names := PackedStringArray()
	for skill in skills:
		names.append(skill.name)
	return names


func _proof_modifier_names() -> PackedStringArray:
	return PackedStringArray(PROOF_MODIFIERS.keys())


func _cmd_immortal(args: PackedStringArray) -> String:
	if not args.is_empty():
		return "Usage: immortal"
	health.immortal = not health.immortal
	return "immortal %s" % ("on" if health.immortal else "off")


func _cmd_modifier(args: PackedStringArray) -> String:
	if args.is_empty():
		var lines: Array[String] = []
		for name in PROOF_MODIFIERS:
			var modifier := PROOF_MODIFIERS[name]
			lines.append("%s: %s (%s)" % [name, "on" if modifier in modifiers else "off", modifier.title])
		for modifier in timed:
			lines.append("Timed: %s, %.1f s left" % [modifier.title, timed[modifier]])
		for skill in skills: # what its invested Sockets hold, and why each Modifier applies to it or not
			for node in skill.tree_nodes():
				if node.is_socket and skill.rank(node) > 0:
					var support := skill.socketed.get(node) as Modifier
					lines.append("%s › Node %d: %s" % [skill.title, skill.tree_nodes().find(node) + 1, support.title if support else "empty"])
			for line in skill.activation_snapshot(activation_modifiers()).why:
				lines.append("%s › %s" % [skill.title, line])
		return "\n".join(lines)
	if args.size() != 2 or args[0] not in PROOF_MODIFIERS or args[1] not in ["on", "off"]:
		return "Usage: modifier [<%s> on|off]" % "|".join(PROOF_MODIFIERS.keys())
	var modifier := PROOF_MODIFIERS[args[0]]
	modifiers.erase(modifier)
	if args[1] == "on":
		modifiers.append(modifier)
	return "modifier %s %s" % [args[0], args[1]]


## The Facing from `from` toward `to`, flattened onto the ground. A point right under `from`
## gives no direction, so `current` is kept.
static func facing_toward(from: Vector3, to: Vector3, current: Vector3) -> Vector3:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	return current if flat.length() < 0.05 else flat.normalized()


## Facing toward the ground under the mouse cursor, at the player's feet height.
func _facing_toward_cursor() -> Vector3:
	var point: Variant = _controls.cursor_on_ground(global_position.y)
	return facing if point == null else facing_toward(global_position, point as Vector3, facing)


## Rings the hostile Hurtbox nearest the spot under the mouse cursor, while the mouse aims: on
## PC, the one a Skill that lands on a spot would pick.
func _highlight_hovered() -> void:
	var point: Variant = _controls.cursor_on_ground(global_position.y) if _controls.leads_with_mouse() else null
	var hovered: Hurtbox = null
	if point != null:
		hovered = Hurtbox.nearest(get_world_3d(), point as Vector3, HOVER_REACH, Faction.hostile_mask(faction))
	_hover_ring.visible = hovered != null
	if hovered:
		_hover_ring.global_position = hovered.global_position + Vector3.UP * 0.05
