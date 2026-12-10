@tool
class_name Skill
extends Node3D
## A Skill (see GLOSSARY.md): something a Character activates, the player from a Skill slot.
## Each Skill is a node under its Character's Skills node and knows that Character (see
## `character`), so it acts from where the Character stands and hits what is hostile to the
## Character's Faction. try_activate() is the one way to set it off. The Skill runs its own
## Cooldown, and a Skill script's own _physics_process() can't stop it. Subclasses do their work in
## _activate(). Each Skill script is a @tool, as this one is, so the editor shows its configuration
## warnings.

## Its Cooldown has run out: it can be activated again.
signal ready_again

## The names of the Skill's numbers (see numbers()), as Modifiers and Snapshots know them.
const COOLDOWN := &"Cooldown"
const RANGE := &"Range"
const DAMAGE := &"Damage"
const KNOCKBACK := &"Knockback"
const STAGGER := &"Stagger"
const BURST_RADIUS := &"Burst radius"
const HEALTH_COST := &"Health cost"

## The shortest a Cooldown runs, in seconds, however short Modifiers make it: a held Skill
## activates at most 10 times a second.
const SHORTEST_COOLDOWN := 0.1

## The Skill's Skill tags, as set in its scene: what kind of Skill it is. Implied tags are
## left out here; the tag pass works them out (see TagPass.with_implied()).
@export var tags: Array[StringName] = []
## The Skill's name, as the player sees it.
@export var title := ""
## The Skill's picture on its Skill slot's button and in the Skill drawer.
@export var icon: Texture2D
## The Skill's Aim mode (see GLOSSARY.md): how the player aims it. A Skill in a Skill slot
## needs one (see SkillBar.set_skill()); a Skill only an Enemy has needs none.
@export var aim_mode: AimMode
## The Skill's Cooldown: how long after an activation starts before it can be activated again,
## from any slot. The one limit on how often it is activated that every Skill has (a Health cost
## is another), so every Skill needs one above 0. Modifiers can change it: the Cooldown that runs
## is the activation's Snapshot's, never shorter than SHORTEST_COOLDOWN.
@export var cooldown := 0.0:
	set(value):
		cooldown = value
		update_configuration_warnings()
## The Skill's Range: how far it reaches from the Character's centre, in world units.
@export var range := 1.0
## How much Health a Hit takes away (its Damage).
@export var damage := 0.0
## How far a Hit pushes an Enemy, in world units.
@export var knockback := 0.0
## How long a hit Enemy slides without chasing (its Stagger), in seconds.
@export var stagger := 0.0
## How far its Burst reaches from its point (see Burst), in world units. Every Skill has it.
@export var burst_radius := 2.0
## How much Health one activation takes from its Character (its Health cost). An activation
## whose Health cost is not below the Health left is refused (see try_activate()).
@export var health_cost := 0.0
## How many Sockets it has (see GLOSSARY.md). None unless its scene sets some, so a Skill only an
## Enemy has takes no Supports.
@export var sockets := 0:
	set(value):
		sockets = value
		socketed.resize(value)
## Its Forks (see GLOSSARY.md), in order. None unless its scene sets some.
@export var forks: Array[Fork] = []:
	set(value):
		forks = value
		chosen.resize(value.size())

## The Character that has the Skill, set by that Character when it is ready and by
## Character.add_skill(). The Skill hits only Hurtboxes hostile to the Character's Faction, as it
## is at each activation. The Skill's own _ready() can run before it is set (a node's children are
## ready before it), so a Skill script doesn't read it there. A Skill without one can't be activated.
## Its Hits name it as their dealer (see _hit()).
var character: Character

## Seconds until the Skill can be activated again. The Skill runs this clock itself.
var cooldown_left := 0.0

## What each of its Sockets holds, in order: a Support, or null when empty. One entry per Socket.
## Changed only through socket() and unsocket(); the player's through Player.socket_support().
var socketed: Array[Modifier] = []
## The Branch chosen in each of its Forks, in order: null when none. One entry per Fork. Changed
## only through choose(); the player's through Player.choose_branch().
var chosen: Array[Branch] = []
## Its Skill level (see GLOSSARY.md), from 1 up to highest_skill_level(). It only opens Forks: no
## number changes with it. The player's changes through Player.raise_skill_level().
var skill_level := 1

var _cooldown_length := 0.0 # how long the running cooldown is in all


## Whether its cooldown has run out.
func is_ready() -> bool:
	return cooldown_left <= 0.0


## Starts a Cooldown `seconds` long, an activation's Snapshot's, but never shorter than
## SHORTEST_COOLDOWN.
func start_cooldown(seconds: float) -> void:
	cooldown_left = maxf(seconds, SHORTEST_COOLDOWN)
	_cooldown_length = cooldown_left


## Runs the cooldown on by `delta` seconds, emitting ready_again the moment it runs out.
func cool_down(delta: float) -> void:
	if is_ready():
		return
	cooldown_left = maxf(0.0, cooldown_left - delta)
	if is_ready():
		ready_again.emit()


# The Cooldown runs on internal physics processing: a Skill script's own _physics_process()
# replaces a parent script's, but _notification() is called for every script that defines it,
# so a Skill script's own _physics_process() can't stop the Cooldown, by accident or with
# set_physics_process(false).
func _notification(what: int) -> void:
	if what == NOTIFICATION_READY:
		set_physics_process_internal(not Engine.is_editor_hint())
	elif what == NOTIFICATION_INTERNAL_PHYSICS_PROCESS:
		cool_down(get_physics_process_delta_time())


## How much of the cooldown is left: 1 just activated, 0 ready.
func cooldown_fraction() -> float:
	return cooldown_left / _cooldown_length if _cooldown_length > 0.0 else 0.0


## Warns in the editor about a Skill without a Cooldown: nothing would limit its activations.
func _get_configuration_warnings() -> PackedStringArray:
	return ["Every Skill needs a Cooldown above 0."] if cooldown <= 0.0 else []


## The Skill's numbers by name, for Modifiers to change. A Skill with numbers of its own adds
## them to these.
func numbers() -> Dictionary[StringName, float]:
	return {COOLDOWN: cooldown, RANGE: range, DAMAGE: damage, KNOCKBACK: knockback, STAGGER: stagger, BURST_RADIUS: burst_radius, HEALTH_COST: health_cost}


## Whether the Skill can be activated now: its Cooldown has run out and its Character can pay the
## Health cost of the Snapshot it would make now with the Character's own list (see
## Character.activation_modifiers()). It asks nothing of the aim. A Skill without a Character fails
## an assertion.
func can_activate() -> bool:
	assert(character != null, "%s has no Character: give it to one with Character.add_skill()." % name)
	# The Cooldown first: a Skill on Cooldown makes no Snapshot.
	return is_ready() and _can_pay(snapshot(character.activation_modifiers()).number(HEALTH_COST))


## Whether its Character can pay a Health cost of `cost`: it is paid only from Health above it, so a
## cost never kills. A cost of 0 is always paid and never reads the Character's Health.
func _can_pay(cost: float) -> bool:
	return cost <= 0.0 or character.health.current > cost


## Activates the Skill aimed at `aim` with the Character's `modifiers`: makes the activation's
## Snapshot, pays its Health cost from the Character's Health, starts its Cooldown (the
## Snapshot's, never shorter than SHORTEST_COOLDOWN), then does what the Skill does. Whether it
## activated. A Skill still cooling down doesn't, nor does one whose Health cost is not below the
## Character's Health, so a cost never kills, nor one aimed with no direction on the ground, which
## also prints an error. A Skill without a Character fails an assertion. Once it has activated, its
## Character is given what its activation Triggers give (see Trigger.give_all()).
func try_activate(aim: Vector3, modifiers: Array[Modifier]) -> bool:
	assert(character != null, "%s has no Character: give it to one with Character.add_skill()." % name)
	if not is_ready():
		return false
	if Vector3(aim.x, 0.0, aim.z).is_zero_approx(): # every Skill goes where aim.normalized() points
		push_error("%s: an Aim needs a direction on the ground." % name)
		return false
	var made := snapshot(modifiers)
	var cost := made.number(HEALTH_COST)
	if not _can_pay(cost):
		return false
	if cost > 0.0: # a cost of 0 pays nothing, so a Character without Health is never asked
		character.health.damage(cost) # plain Health loss, not a Hit: nothing staggers or bursts
	start_cooldown(made.number(COOLDOWN))
	_activate(made, aim)
	Trigger.give_all(made.triggers(Trigger.When.ACTIVATION), character)
	return true


## The Skill as one activation sees it: a Snapshot of its tags and numbers with every one of
## `modifiers` that applies, then each Support in its Sockets, in Socket order, then the own
## Modifier of each chosen Branch, in Fork order: one list, so a Support or a Branch stacks and
## meets the tag pass as any Modifier does (see Snapshot.of()).
func snapshot(modifiers: Array[Modifier]) -> Snapshot:
	var entries: Array[Modifier] = []
	entries.append_array(modifiers)
	for support in socketed:
		if support:
			entries.append(support)
	entries.append_array(_branch_modifiers())
	return Snapshot.of(tags, numbers(), entries)


## The tags of `support`'s filter that the Skill lacks, as it stands on its own: its own tags, the
## tags they imply and its chosen Branches' tag changes, never the Character's Modifiers, Synergies
## or its other Supports. Empty: it fits.
func fits(support: Modifier) -> Array[StringName]:
	return support.missing(TagPass.new(tags, _branch_modifiers()).tags)


## The own Modifier of each chosen Branch that has one, in Fork order.
func _branch_modifiers() -> Array[Modifier]:
	var found: Array[Modifier] = []
	for branch in chosen:
		if branch and branch.modifier:
			found.append(branch.modifier)
	return found


## The Synergy of each chosen Branch that has one, in Fork order. The Character adds them to its
## Modifiers while the Skill is slotted (see Player.activation_modifiers()).
func synergies() -> Array[Modifier]:
	var found: Array[Modifier] = []
	for branch in chosen:
		if branch and branch.synergy:
			found.append(branch.synergy)
	return found


## Whether Fork `fork` is open: it is offered (see is_offered()) and the Skill level is at least
## the one it opens at.
func is_open(fork: int) -> bool:
	return is_offered(fork) and forks[fork].skill_level <= skill_level


## Whether Fork `fork` is offered on the path chosen so far: it is on the line, or the Branch it
## follows is chosen.
func is_offered(fork: int) -> bool:
	return forks[fork].after == null or forks[fork].after in chosen


## The highest its Skill level goes: the Skill level its highest Fork opens at, or 1 without Forks.
func highest_skill_level() -> int:
	var highest := 1
	for fork in forks:
		highest = maxi(highest, fork.skill_level)
	return highest


## Chooses `branch` in Fork `fork`, replacing the one chosen there, or empties the Fork with null,
## then lets go of the Branches chosen in every Fork that is no longer offered, all the way down,
## adding each to `let_go`, in Fork order. Refused, changing nothing, for a Fork it doesn't have,
## a closed Fork, or a Branch the Fork doesn't offer. Each Support that stops fitting comes out of
## its Socket, so every socketed Support fits: what came out, in Socket order.
func choose(fork: int, branch: Branch, let_go: Array[Branch] = []) -> Array[Modifier]:
	var out: Array[Modifier] = []
	if fork not in range(forks.size()) or not is_open(fork) or (branch and branch not in forks[fork].branches):
		return out
	chosen[fork] = branch
	# One pass reaches all the way down: a Fork follows a Branch of an earlier Fork (content rule).
	for later in range(fork + 1, forks.size()):
		if chosen[later] and not is_offered(later):
			let_go.append(chosen[later])
			chosen[later] = null
	for index in sockets:
		var support := socketed[index]
		if support and not fits(support).is_empty():
			out.append(unsocket(index))
	return out


## Puts `support` in Socket `index`. A Support already in another of its Sockets moves, leaving
## that one empty: a Skill holds one copy. What is left over: what the Socket held (null if
## empty), or `support` itself when refused, for an `index` it has no Socket for or a Support
## that doesn't fit (see fits()).
func socket(index: int, support: Modifier) -> Modifier:
	if index not in range(sockets) or not fits(support).is_empty():
		return support
	var was_at := socketed.find(support)
	if was_at != -1:
		socketed[was_at] = null
	var out := socketed[index] # read after the move, so a Support put where it already is gives null
	socketed[index] = support
	return out


## Empties Socket `index`. What came out, or null for an empty Socket or one it doesn't have.
func unsocket(index: int) -> Modifier:
	if index not in range(sockets):
		return null
	var out := socketed[index]
	socketed[index] = null
	return out


## The number called `name` as it stands now with `modifiers`, outside any activation: for
## aiming, which follows the Modifiers as they come and go.
func number(name: StringName, modifiers: Array[Modifier]) -> float:
	return snapshot(modifiers).number(name)


## What the Skill does when activated, as `snapshot` says, aimed at `aim`: an offset on the
## ground from the Character, with a direction. Its direction is where the Skill goes; for a Skill
## whose Aim mode holds a spot, its length is how far. What the Skill does happens in this call, at
## the moment it is activated; something it sets going, such as a ball, may go on by itself. A
## Skill reads its numbers from `snapshot`, not from itself.
## Each Skill overrides it; try_activate() calls it.
func _activate(_snapshot: Snapshot, _aim: Vector3) -> void:
	pass


## The Skill's colour in the world, as its Skill slot shows it: the Theme's SkillColour named after
## its scene, or white for a Skill without one. For what a Skill draws in the world in its colour.
func colour() -> Color:
	var named := StringName(scene_file_path.get_file().get_basename())
	var theme := ThemeDB.get_project_theme()
	return theme.get_color(named, &"SkillColour") if theme.has_color(named, &"SkillColour") else Color.WHITE


## Where an activation aimed at `aim` acts, as an offset on the ground from its Character, for a
## Skill whose Aim mode holds a spot: the aim, no farther than `reach`. A Skill that lands
## elsewhere, such as Leap on its Landing spot, says so. The aim marker shows it.
func spot_for(aim: Vector3, reach: float) -> Vector3:
	return Vector3(aim.x, 0.0, aim.z).limit_length(reach)


## How wide what it does at its spot is, for the aim marker to show, with `modifiers`; 0 for a
## Skill that does nothing there that has a size: the marker shows its plain spot ring.
func spot_radius(_modifiers: Array[Modifier]) -> float:
	return 0.0


## What an activation aimed at `aim` would pick out, to ring it while aiming; null for most Skills.
func target_for(_aim: Vector3) -> Node3D:
	return null


## The layers of every Faction hostile to its Character's: where its Hits look.
func hostile_mask() -> int:
	return Faction.hostile_mask(character.faction)


## This activation's Hit: made as `snapshot` and dealt by the Skill's Character. A Skill that hits
## makes one per activation and lands that one on every Hurtbox it reaches (see Hit.land()), at
## once or, for a ball, as it flies. `freezes`: whether its impact freezes the world; a
## projectile's doesn't. It carries hostile_mask(), for a Burst after the Skill is gone. For the
## Skills themselves.
func _hit(snapshot: Snapshot, freezes := true) -> Hit:
	return Hit.new(snapshot, character, freezes, hostile_mask())


## Puts `node` in the world beside the Skill's Character, where it lives on by itself and outlives
## the Skill and the Character: a ball in flight. Everything a Skill leaves in the world goes
## through here. For the Skills themselves.
func _add_to_world(node: Node3D) -> void:
	character.add_sibling(node)
