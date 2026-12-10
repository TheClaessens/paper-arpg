class_name Player
extends Character
## The player's Character (see GLOSSARY.md), of the player's Faction. Its Controls tell it
## where to walk, relative to the camera (pushing up walks up the screen), and which Skill
## slots of its Skill bar the player presses. It activates one of its Skills (see Character) when
## its Skill bar asks: aimed at the mouse cursor, along the right stick while it is pushed, or
## else auto-aimed (see _aim_for()).
## At 0 Health it dies as every Character does (see Character._die()), and its Controls, Skills
## and Skill bar stop, but it stays: restoring its Health ends its death (see _restore()).

## A Skill in `slot` was activated (the HUD presses its button in).
signal skill_activated(slot: int)

## How far the card stretches when the player activates a Skill.
const ACTIVATE_STRETCH := -0.15
## How near the mouse cursor's spot a hostile Hurtbox must be to be highlighted.
const HOVER_REACH := 1.0
## How long the player keeps facing what a Skill was aimed at before the walk takes Facing back.
const FACE_AIM_TIME := 0.35
## Auto-aim takes a Hurtbox at most this far either side of Facing.
const AUTO_AIM_ANGLE := 60.0
## The proof Modifiers the `modifier` console command switches, and the `support` and `socket`
## commands take as Supports, by the name they take.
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
## What the Console says when a change to a Skill is refused inside a Dungeon.
const LOCKED := "Changes wait until you are outside a Dungeon"


## What lowering a Skill level took out (see lower_skill_level()).
class Lowered:
	## The Branches cleared from the Forks it closed, in Fork order.
	var branches: Array[Branch] = []
	## The Supports that stopped fitting and went back to the collection.
	var supports: Array[Modifier] = []


## The player's Facing (see GLOSSARY.md): a unit direction on the ground. It follows the right
## stick while that is pushed, the mouse cursor once the mouse moves, otherwise the movement.
var facing := Vector3.RIGHT

## The player's collection of Supports (see GLOSSARY.md): one entry per copy that sits in no
## Socket. A copy is here or in one Socket, never both, and never lost (see socket_support()).
var supports: Array[Modifier] = []
## The points it has left to buy Skill levels with: one per Character level gained (see
## _on_killed()), and any the `points` Console command grants.
var points := 0
## Whether its Skills' Sockets, Branches and Skill levels can change: false while the Level is a
## Dungeon, which the game scene says (see Game.change_level()).
var can_customise := true

## The player's Skill bar.
var skill_bar: SkillBar:
	get:
		return $SkillBar

var _face_aim_left := 0.0 # time left facing the last activation's aim
var _ally: Ally # the one the `ally` command put down, or null; freed with the Level it was in

@onready var _controls: Controls = $Controls
@onready var _movement: Movement = $Movement
@onready var _facing_arrow: Node3D = $FacingArrow
@onready var _aim_marker: AimMarker = $AimMarker
@onready var _hover_ring: Node3D = $HoverRing
## Its Character level and Experience.
@onready var character_level: CharacterLevel = $CharacterLevel
## Which Drops its kills leave.
@onready var drops: Drops = $Drops


# Registered while in the tree, so a reloaded scene's new Player takes the command over.
func _enter_tree() -> void:
	Console.register(&"tp", _cmd_tp, "tp <x> <z>: move the player to a spot on the ground.")
	Console.register(&"bar", _cmd_bar, "bar <1-5> <skill|empty>: put a Skill in a Skill slot (1 is the main slot), or empty it.")
	Console.register(&"activate", _cmd_activate, "activate <1-5> [<x> <z>]: press a Skill slot, auto-aimed or aimed at an offset on the ground.")
	Console.register(&"damage", _cmd_damage, "damage <amount>: take Damage off the player's Health.")
	Console.register(&"heal", _cmd_heal, "heal <amount>: heal the player's Health.")
	Console.register(&"immortal", _cmd_immortal, "immortal: toggle keeping the player's Health at 1 or above.")
	Console.register(&"modifier", _cmd_modifier, "modifier [<name> on|off]: switch a proof Modifier on the player, or list them, its Timed Modifiers, each Skill's Sockets, and why each applies to each Skill.")
	Console.register(&"support", _cmd_support, "support <name>: add a copy of a proof Modifier to the player's collection of Supports (debug: Drops add them in play).")
	Console.register(&"socket", _cmd_socket, "socket <skill> <1-n> <name|empty>: put a Support from the collection in a Skill's Socket, or empty it.")
	Console.register(&"points", _cmd_points, "points <n>: grant points to buy Skill levels with (debug: Character levels grant them in play).")
	Console.register(&"raise", _cmd_raise, "raise <skill>: spend a point to raise a Skill's Skill level by one.")
	Console.register(&"lower", _cmd_lower, "lower <skill>: lower a Skill's Skill level by one, getting its point back.")
	Console.register(&"ally", _cmd_ally, "ally [<x> <z>]: put down an Ally where the player stands, or at a spot, in place of the one before.")
	Console.register(&"branch", _cmd_branch, "branch <skill> <fork> <n|none>: choose a Branch in a Skill's Fork, or empty it.")


func _ready() -> void:
	super()
	facing = _controls.ground_axes()[0] # screen right
	skill_bar.activation_requested.connect(_on_activation_requested)
	_controls.slot_pressed.connect(skill_bar.press)
	_controls.slot_pressed.connect(skill_bar.set_held.bind(true))
	_controls.slot_released.connect(skill_bar.set_held.bind(false))
	killed.connect(_on_killed)


## Its Hit killed `victim`: it earns the kill's Experience, a point per Character level that raised,
## and a roll for a Drop where `victim` stands.
func _on_killed(victim: Character) -> void:
	points += character_level.earn_kill()
	drops.leave(victim)


func _physics_process(delta: float) -> void:
	var direction := _controls.move_direction()
	velocity = _movement.next_velocity(velocity, direction, delta)
	move_and_slide()
	var aim := _controls.aim_direction()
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


## Activates the Skill in `slot`, aimed at `given_aim` or, with NO_AIM, by the player.
func _on_activation_requested(slot: int, given_aim: Vector3) -> void:
	var skill := skill_bar.skill_in(slot)
	var aim := given_aim if given_aim.is_finite() else _aim_for(skill)
	# One list for both: the activation may give a Timed Modifier, which its own Snapshot doesn't have.
	var made_with := activation_modifiers()
	if not skill.try_activate(aim, made_with):
		return
	facing = aim.normalized() # turn to what it was aimed at, for a moment
	_face_aim_left = FACE_AIM_TIME
	# A movement Skill shows its own pop-up instead. The tags are the activation's Snapshot's, after
	# Modifiers: the same Modifiers make the same Snapshot.
	if SkillTag.MOVEMENT not in skill.snapshot(made_with).tags:
		_standee.squash(ACTIVATE_STRETCH)
	skill_activated.emit(slot)


## Dies as every Character does, stops its Controls, Skills and Skill bar, and hides what follows
## its Facing and the mouse cursor.
func _die() -> void:
	super()
	_stop(true)
	_facing_arrow.hide()
	_hover_ring.hide()
	_aim_marker.hide()


## Restored as every Character is: its Controls, Skills and Skill bar start again, and it shows
## its Facing.
func _restore() -> void:
	super()
	_stop(false)
	_facing_arrow.show()


## Stops its Controls (no input), its Skills (their Cooldowns hold) and its Skill bar (it drops
## and refuses presses and holds), or starts them again.
func _stop(stopped: bool) -> void:
	for node: Node in [_controls, $Skills, skill_bar]:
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


func hide_aim() -> void:
	_aim_marker.hide()


## Where `skill` goes, as an offset on the ground: exactly at the mouse cursor, along a pushed
## right stick, or else auto-aimed. A Skill activated around the player ignores it.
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
	if not _controls.aim_direction().is_zero_approx():
		return facing * reach
	return _auto_aim(reach)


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
## aimed at as far as the reach.
func _auto_aim(reach: float) -> Vector3:
	var offsets: Array[Vector3] = []
	for hostile in Hurtbox.around(get_world_3d(), global_position, reach, Faction.hostile_mask(faction)):
		offsets.append(hostile.global_position - global_position)
	return auto_aim(facing, reach, offsets)


## `skill`'s Range as it stands now, with the list its activations are made with: aiming isn't an
## activation, so it follows Modifiers that come and go.
func _range_of(skill: Skill) -> float:
	return skill.number(Skill.RANGE, activation_modifiers())


## The list every activation of its Skills is made with: its Modifiers, then its Timed Modifiers,
## then the Synergies of each Skill in its Skill bar, once for a Skill in several slots. Worked out
## when asked, so emptying a slot or a Timed Modifier wearing off takes it away from the next
## activation.
func activation_modifiers() -> Array[Modifier]:
	var all: Array[Modifier] = []
	all.append_array(modifiers)
	for modifier in timed:
		all.append(modifier)
	var slotted: Array[Skill] = []
	for slot in SkillBar.SLOTS:
		var skill := skill_bar.skill_in(slot)
		if skill and skill not in slotted:
			slotted.append(skill)
			all.append_array(skill.synergies())
	return all


## Puts a copy of `support` in `skill`'s Socket `index`: from the collection, or moved from the
## Skill's other Socket, where it already sits (see Skill.socket()). Whatever the Socket held goes
## back to the collection. Whether it went in: not while can_customise is false, nor without a copy
## in the collection or on the Skill, nor when the Skill refuses it.
func socket_support(skill: Skill, index: int, support: Modifier) -> bool:
	var moving := support in skill.socketed
	if not can_customise or not (moving or support in supports):
		return false
	var left_over := skill.socket(index, support)
	if left_over == support:
		return false
	if not moving:
		supports.erase(support) # one copy
	if left_over:
		supports.append(left_over)
	return true


## The copies of Supports socketed on the player's Skills other than `skill`: each Skill that
## holds any, with its Supports in Socket order. Found by walking the Sockets; nothing is stored.
func socketed_elsewhere(skill: Skill) -> Dictionary[Skill, Array]:
	var found: Dictionary[Skill, Array] = {}
	for other in skills:
		if other == skill:
			continue
		for support in other.socketed:
			if support:
				if other not in found:
					found[other] = []
				found[other].append(support)
	return found


## Empties `skill`'s Socket `index`, putting what it held back in the collection. Whether it was
## allowed: not while can_customise is false.
func unsocket_support(skill: Skill, index: int) -> bool:
	if not can_customise:
		return false
	var out := skill.unsocket(index)
	if out:
		supports.append(out)
	return true


## Spends a point to raise `skill`'s Skill level by one, on any of its Skills, slotted or not.
## Whether it was raised: not while can_customise is false, nor without a point, nor at the Skill's
## highest Skill level (see Skill.highest_skill_level()), so no point buys a Skill level that opens
## nothing (see why_not_raised()).
func raise_skill_level(skill: Skill) -> bool:
	if not can_customise or points < 1 or skill.skill_level >= skill.highest_skill_level():
		return false
	points -= 1
	skill.skill_level += 1
	return true


## Lowers `skill`'s Skill level by one and gives its point back. The Forks that open at the Skill
## level it leaves close: their Branches are cleared, with their Synergies, and Supports that stop
## fitting go back to the collection. What it took out, or null when refused: while can_customise
## is false, or at Skill level 1.
func lower_skill_level(skill: Skill) -> Lowered:
	if not can_customise or skill.skill_level <= 1:
		return null
	var lowered := Lowered.new()
	for fork in skill.forks.size():
		var branch := skill.chosen[fork]
		# Only a Fork that opens at the level it leaves can hold a Branch, as those above are closed.
		if branch and skill.forks[fork].skill_level >= skill.skill_level:
			lowered.branches.append(branch)
			lowered.supports.append_array(skill.choose(fork, null)) # while the Fork is still open
	skill.skill_level -= 1
	supports.append_array(lowered.supports)
	points += 1
	return lowered


## Chooses `branch` in `skill`'s Fork `fork`, or empties the Fork with null (see Skill.choose()).
## Supports that stop fitting go back to the collection: they are what it returns. Refused,
## changing nothing and returning none, while can_customise is false or when the Skill refuses.
func choose_branch(skill: Skill, fork: int, branch: Branch) -> Array[Modifier]:
	if not can_customise:
		return []
	var out := skill.choose(fork, branch)
	supports.append_array(out)
	return out


func _cmd_tp(args: PackedStringArray) -> String:
	if args.size() != 2 or not args[0].is_valid_float() or not args[1].is_valid_float():
		return "Usage: tp <x> <z>"
	global_position = Vector3(args[0].to_float(), 0.0, args[1].to_float())
	velocity = Vector3.ZERO
	return "tp %s %s" % [args[0], args[1]]


# shortcut: a fixed Hit (Raise's numbers) until Raise puts the Ally down with its own Snapshot's Hit.
func _cmd_ally(args: PackedStringArray) -> String:
	var at_spot := args.size() == 2
	if not (args.is_empty() or at_spot and args[0].is_valid_float() and args[1].is_valid_float()):
		return "Usage: ally [<x> <z>]"
	if is_instance_valid(_ally):
		_ally.sink()
	var tags: Array[StringName] = []
	var numbers: Dictionary[StringName, float] = {Skill.DAMAGE: 8.0, Skill.KNOCKBACK: 0.2, Skill.STAGGER: 0.05}
	_ally = preload("res://characters/ally/ally.tscn").instantiate()
	_ally.hit = Hit.new(Snapshot.new(tags, numbers, []), self, false, Faction.hostile_mask(faction))
	add_sibling(_ally)
	_ally.global_position = Vector3(args[0].to_float(), 0.0, args[1].to_float()) if at_spot else global_position
	return "ally at %.1f %.1f" % [_ally.global_position.x, _ally.global_position.z]


func _cmd_bar(args: PackedStringArray) -> String:
	if args.size() != 2 or not args[0].is_valid_int() or args[0].to_int() not in range(1, SkillBar.SLOTS + 1):
		return "Usage: bar <1-5> <skill|empty>"
	var slot := args[0].to_int() - 1
	if args[1].to_lower() == "empty":
		skill_bar.set_skill(slot, null)
		return "bar %d empty" % (slot + 1)
	var skill := _skill_named(args[1])
	if skill == null:
		return _unknown_skill(args[1])
	skill_bar.set_skill(slot, skill)
	return "bar %d %s" % [slot + 1, skill.title]


## The player's Skill whose node name is `name`, in any case, or null.
func _skill_named(name: String) -> Skill:
	for skill in skills:
		if String(skill.name).to_lower() == name.to_lower():
			return skill
	return null


func _unknown_skill(name: String) -> String:
	return "Unknown Skill '%s'. The player has: %s" % [name, ", ".join(skills.map(func(skill: Skill) -> String: return skill.name))]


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
		for skill in skills: # what its Sockets hold, and why each Modifier applies to it or not
			for index in skill.sockets:
				var support := skill.socketed[index]
				lines.append("%s › Socket %d: %s" % [skill.title, index + 1, support.title if support else "empty"])
			for line in skill.snapshot(activation_modifiers()).why:
				lines.append("%s › %s" % [skill.title, line])
		return "\n".join(lines)
	if args.size() != 2 or args[0] not in PROOF_MODIFIERS or args[1] not in ["on", "off"]:
		return "Usage: modifier [<%s> on|off]" % "|".join(PROOF_MODIFIERS.keys())
	var modifier := PROOF_MODIFIERS[args[0]]
	modifiers.erase(modifier)
	if args[1] == "on":
		modifiers.append(modifier)
	return "modifier %s %s" % [args[0], args[1]]


func _cmd_support(args: PackedStringArray) -> String:
	if args.size() != 1 or args[0] not in PROOF_MODIFIERS:
		return "Usage: support <%s>" % "|".join(PROOF_MODIFIERS.keys())
	supports.append(PROOF_MODIFIERS[args[0]])
	return "support %s" % args[0]


func _cmd_socket(args: PackedStringArray) -> String:
	if args.size() != 3 or not args[1].is_valid_int() or not (args[2] in PROOF_MODIFIERS or args[2] == "empty"):
		return "Usage: socket <skill> <1-n> <%s|empty>" % "|".join(PROOF_MODIFIERS.keys())
	var skill := _skill_named(args[0])
	if skill == null:
		return _unknown_skill(args[0])
	var index := args[1].to_int() - 1
	if index not in range(skill.sockets):
		return "%s has %d Sockets" % [skill.title, skill.sockets]
	if not can_customise:
		return LOCKED
	if args[2] == "empty":
		unsocket_support(skill, index)
	else:
		var support := PROOF_MODIFIERS[args[2]]
		var lacking := skill.fits(support)
		if not lacking.is_empty():
			return "%s doesn't fit %s: not %s" % [support.title, skill.title, ", ".join(lacking)]
		if not socket_support(skill, index, support):
			return "No %s in the collection: add one with `support %s`" % [args[2], args[2]]
	return "socket %s %d %s" % [skill.title, index + 1, args[2]]


func _cmd_points(args: PackedStringArray) -> String:
	if args.size() != 1 or not args[0].is_valid_int() or args[0].to_int() < 1:
		return "Usage: points <n>"
	points += args[0].to_int()
	return "Points: %d" % points


func _cmd_raise(args: PackedStringArray) -> String:
	if args.size() != 1:
		return "Usage: raise <skill>"
	var skill := _skill_named(args[0])
	if skill == null:
		return _unknown_skill(args[0])
	if not raise_skill_level(skill):
		return why_not_raised(skill)
	return "%s: Skill level %d. Points: %d" % [skill.title, skill.skill_level, points]


## Why raise_skill_level() refuses `skill` now, as the Console and the Skill page say it, or empty
## when it wouldn't.
func why_not_raised(skill: Skill) -> String:
	if not can_customise:
		return LOCKED
	if skill.skill_level >= skill.highest_skill_level():
		return "%s is at its highest Skill level, %d" % [skill.title, skill.skill_level]
	if points < 1:
		return "No points left: each Character level gives one, or grant some with `points <n>`"
	return ""


func _cmd_lower(args: PackedStringArray) -> String:
	if args.size() != 1:
		return "Usage: lower <skill>"
	var skill := _skill_named(args[0])
	if skill == null:
		return _unknown_skill(args[0])
	if not can_customise:
		return LOCKED
	var lowered := lower_skill_level(skill)
	if lowered == null:
		return "%s is at Skill level 1, the lowest" % skill.title
	return _and_took_out("%s: Skill level %d. Points: %d" % [skill.title, skill.skill_level, points], lowered.branches, lowered.supports)


func _cmd_branch(args: PackedStringArray) -> String:
	var usage := "Usage: branch <skill> <fork> <n|none>"
	if args.size() != 3 or not args[1].is_valid_int() or not (args[2].is_valid_int() or args[2] == "none"):
		return usage
	var skill := _skill_named(args[0])
	if skill == null:
		return _unknown_skill(args[0])
	var fork := args[1].to_int() - 1
	if fork not in range(skill.forks.size()):
		return "%s has %d Forks" % [skill.title, skill.forks.size()]
	var offered := skill.forks[fork].branches
	var branch: Branch = null
	if args[2] != "none":
		var index := args[2].to_int() - 1
		if index not in range(offered.size()):
			return "Fork %d of %s has %d Branches" % [fork + 1, skill.title, offered.size()]
		branch = offered[index]
	if not can_customise:
		return LOCKED
	if not skill.is_open(fork):
		return "Fork %d of %s opens at Skill level %d" % [fork + 1, skill.title, skill.forks[fork].skill_level]
	var out := choose_branch(skill, fork, branch)
	return _and_took_out("branch %s %d: %s" % [skill.title, fork + 1, branch.title if branch else "none"], [], out)


## What a change took out, as the Console and the Skill page say it: the Branches it cleared and
## the Supports that went back to the collection. Empty when it took nothing out.
static func took_out(branches: Array[Branch], out: Array[Modifier]) -> String:
	var parts: PackedStringArray = []
	if not branches.is_empty():
		parts.append("Cleared %s" % _titles(branches))
	if not out.is_empty():
		parts.append("Back in the collection: %s" % _titles(out))
	return ". ".join(parts)


## `said`, then what the change took out, if anything (see took_out()).
static func _and_took_out(said: String, branches: Array[Branch], out: Array[Modifier]) -> String:
	var report := took_out(branches, out)
	return said if report.is_empty() else "%s. %s" % [said, report]


## The titles of `items`, Branches or Modifiers, joined with commas.
static func _titles(items: Array) -> String:
	var titles: PackedStringArray = []
	for item: Resource in items:
		titles.append(str(item.get(&"title")))
	return ", ".join(titles)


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
