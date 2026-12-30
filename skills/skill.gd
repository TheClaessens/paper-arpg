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
## How much of the Health its target has left a Hit takes besides its Damage, in percent. 0 for every Skill
## on its own.
const HEALTH_SHARE := &"Health share"
## Whether what it sends out comes back once: 1 with the Gear for it (see Snapshot.echo()), else 0.
const COMES_BACK := &"Comes back"
## How likely a Hit is critical, in percent, for each Character it lands on, and what its Damage is then, in
## percent of what it was. Only the player's Gear gives a chance (see Stat).
const CRITICAL_CHANCE := &"Critical chance"
const CRITICAL_DAMAGE := &"Critical damage"

## The shortest a Cooldown runs, in seconds, however short Modifiers make it: a held Skill
## activates at most 10 times a second.
const SHORTEST_COOLDOWN := 0.1

## The Skill's Skill tags, as set in its scene: what kind of Skill it is. Implied tags are
## left out here; the tag pass works them out (see TagPass.with_implied()).
@export var tags: Array[StringName] = []
## The Skill's name, as the player sees it.
@export var title := ""
## What it does, in one line on its card on the Learn screen, and the film above it (see Preview). Only the
## Skills of the Checkpoints need them.
@export_multiline var description := ""
@export var preview: VideoStream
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
## How soon before its Cooldown ends the Skill bar may take a press. It still waits to activate.
@export_range(0.0, 0.5, 0.01, "suffix:s") var early_press := 0.0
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
## What a Super carrot changes on this Skill (see GLOSSARY.md), or null for a Skill that uses none.
## Once a point in its Nodes lets it (see can_spend_super_carrots()) and while its Character holds one,
## this joins the next activation, which spends it.
@export var super_carrot: Modifier
## How the Hit of an activation that spent a Super carrot shows, or null for as any other Hit.
@export var super_feedback: HitFeedback
## The Sound of its activation, or null for none, and the one of an activation that spent a Super carrot,
## or null for the same.
@export var sound: AudioStream
@export var super_sound: AudioStream
## Its Skill tree (see GLOSSARY.md), a file of its own. None unless its scene sets one, so a Skill
## only an Enemy has takes no points and no Supports.
@export var tree: SkillTree

## The Character that has the Skill, set by that Character when it is ready and by
## Character.add_skill(). The Skill hits only Hurtboxes hostile to the Character's Faction, as it
## is at each activation. The Skill's own _ready() can run before it is set (a node's children are
## ready before it), so a Skill script doesn't read it there. A Skill without one can't be activated.
## Its Hits name it as their dealer (see _hit()).
var character: Character

## Seconds until the Skill can be activated again. The Skill runs this clock itself.
var cooldown_left := 0.0

## How many points each Node of its tree holds, its Rank; a Node not in it holds none (see rank()).
## Changed only through invest() and take_back(); the player's through the Build.
var ranks: Dictionary[TreeNode, int] = {}
## The Support each Socket Node holds; an empty Socket is not in it. Changed only through socket()
## and unsocket(), and by take_back(); the player's through the Build.
var socketed: Dictionary[TreeNode, Modifier] = {}

var _cooldown_length := 0.0 # how long the running cooldown is in all


func is_ready() -> bool:
	return cooldown_left <= 0.0


## Starts a Cooldown `seconds` long, an activation's Snapshot's, but never shorter than
## SHORTEST_COOLDOWN.
func start_cooldown(seconds: float) -> void:
	cooldown_left = maxf(seconds, SHORTEST_COOLDOWN)
	_cooldown_length = cooldown_left


## Makes it ready again now, whatever Cooldown its last activation started.
func make_ready() -> void:
	start_cooldown(0.0)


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
	return {COOLDOWN: cooldown, RANGE: range, DAMAGE: damage, KNOCKBACK: knockback, STAGGER: stagger, BURST_RADIUS: burst_radius, HEALTH_COST: health_cost,
			HEALTH_SHARE: 0.0, COMES_BACK: 0.0, CRITICAL_CHANCE: 0.0, CRITICAL_DAMAGE: 0.0}


## Whether the Skill can be activated now: its Cooldown has run out and its Character can pay the
## Health cost of the Snapshot it would make now with the Character's own list (see
## Character.activation_modifiers()), and is not underground. It asks nothing of the aim. A Skill
## without a Character fails an assertion.
func can_activate() -> bool:
	return _available_within(0.0)


## Whether a press or an aim can start now, including a press just before the Cooldown ends.
func can_press() -> bool:
	return _available_within(early_press)


func _available_within(seconds: float) -> bool:
	assert(character != null, "%s has no Character: give it to one with Character.add_skill()." % name)
	# Subtracting 81 physics steps from 1.5 s leaves a fraction over 0.15. Allow that rounding
	# for a press, but an activation itself must wait for zero.
	if cooldown_left > seconds and (seconds == 0.0 or not is_equal_approx(cooldown_left, seconds)):
		return false
	return not character.is_underground and _can_pay(activation_snapshot(character.activation_modifiers()).number(HEALTH_COST))


## Whether its Character can pay a Health cost of `cost`: it is paid only from Health above it, so a
## cost never kills. A cost of 0 is always paid and never reads the Character's Health.
func _can_pay(cost: float) -> bool:
	return cost <= 0.0 or character.health.current > cost


## Activates the Skill aimed at `aim` with the Character's `modifiers`: makes the activation's
## Snapshot, pays its Health cost from the Character's Health, spends a Super carrot if it uses one
## and there is one (see uses_super_carrot()), starts its Cooldown (the
## Snapshot's, never shorter than SHORTEST_COOLDOWN), then does what the Skill does. Whether it
## activated. A Skill still cooling down doesn't, nor does one of a Character underground, nor one
## whose Health cost is not below the Character's Health, so a cost never kills, nor one aimed with
## no direction on the ground, which also prints an error. A Skill without a Character fails an
## assertion. Once it has activated, its Character is given what its activation Triggers give (see
## Trigger.give_all()).
func try_activate(aim: Vector3, modifiers: Array[Modifier]) -> bool:
	assert(character != null, "%s has no Character: give it to one with Character.add_skill()." % name)
	if not is_ready() or character.is_underground:
		return false
	if Vector3(aim.x, 0.0, aim.z).is_zero_approx(): # every Skill goes where aim.normalized() points
		push_error("%s: an Aim needs a direction on the ground." % name)
		return false
	var made := activation_snapshot(modifiers)
	var cost := made.number(HEALTH_COST)
	if not _can_pay(cost):
		return false
	if cost > 0.0: # a cost of 0 pays nothing, so a Character without Health is never asked
		character.health.damage(cost) # plain Health loss, not a Hit: nothing staggers or bursts
	if uses_super_carrot():
		character.super_carrots.spend()
	start_cooldown(made.number(COOLDOWN))
	Sounds.play(super_sound if super_sound and super_carrot in made.applied else sound)
	_activate(made, aim)
	Trigger.give_all(made.triggers(Trigger.When.ACTIVATION), character)
	return true


## Whether its next activation spends a Super carrot: it can, and its Character holds one.
func uses_super_carrot() -> bool:
	if character == null or character.super_carrots == null or character.super_carrots.held == 0:
		return false
	return can_spend_super_carrots()


## Whether it can spend Super carrots at all: a point in its Nodes switches that on.
func can_spend_super_carrots() -> bool:
	return super_carrot != null and held_effects(false).any(
			func(effect: Modifier) -> bool: return effect.switches_on_super_carrot)


## The Snapshot an activation with `modifiers` would make now: snapshot()'s, with what a Super carrot
## changes while the next one spends it.
func activation_snapshot(modifiers: Array[Modifier]) -> Snapshot:
	var all: Array[Modifier] = []
	all.append_array(modifiers)
	if uses_super_carrot():
		all.append(super_carrot)
	return snapshot(all)


## The Skill as one activation sees it, a Super carrot left out: a Snapshot of its tags and numbers
## with every one of `modifiers` that applies, then each Support in its Sockets, in tree order, then
## the Modifier of each point its Nodes hold (see held_effects()): one list, so a Support or a Node
## stacks and meets the tag pass as any Modifier does (see Snapshot.of()).
func snapshot(modifiers: Array[Modifier]) -> Snapshot:
	var entries: Array[Modifier] = []
	entries.append_array(modifiers)
	for node in tree_nodes():
		if node in socketed:
			entries.append(socketed[node])
	entries.append_array(held_effects(false))
	return Snapshot.of(tags, numbers(), entries)


## The tags of `support`'s filter that the Skill lacks, as it stands on its own: its own tags, the
## tags they imply and the tag changes of the points its Nodes hold, never the Character's
## Modifiers, Synergies or its other Supports. Empty: it fits.
func fits(support: Modifier) -> Array[StringName]:
	return support.missing(TagPass.new(tags, held_effects(false)).tags)


## What the points its Nodes hold add, in tree order and, within a Node, point order: their own
## Modifiers, or with `synergy` their Synergies. A point written with none adds nothing here.
func held_effects(synergy: bool) -> Array[Modifier]:
	return _effects_at(ranks, synergy)


func _effects_at(at: Dictionary[TreeNode, int], synergy: bool) -> Array[Modifier]:
	var found: Array[Modifier] = []
	for node in tree_nodes():
		var effects := node.synergies if synergy else node.modifiers
		for point in mini(at.get(node, 0) as int, effects.size()):
			if effects[point]:
				found.append(effects[point])
	return found


## The Synergies of the points its Nodes hold (see held_effects()). The Character adds them to its
## Modifiers while the Skill is slotted (see Player.activation_modifiers()).
func synergies() -> Array[Modifier]:
	return held_effects(true)


## The Nodes of its Skill tree, in its order, or none without a tree.
func tree_nodes() -> Array[TreeNode]:
	return tree.nodes if tree else ([] as Array[TreeNode])


## How many points `node` holds, its Rank: 0 for a Node it has none in.
func rank(node: TreeNode) -> int:
	return ranks.get(node, 0)


## How many points its Nodes hold together. The player's points left are the Build's, not a Skill's.
func points_held() -> int:
	var held := 0
	for node in ranks:
		held += ranks[node]
	return held


## How many points its Skill tree takes in all: every Node at its highest Rank. 0 without a Node.
func most_points() -> int:
	var most := 0
	for node in tree_nodes():
		most += node.highest_rank
	return most


## Whether `connection` is met: it comes from the Skill itself, or its Node holds the points it asks.
func is_met(connection: Connection, at: Dictionary[TreeNode, int] = ranks) -> bool:
	return connection.from == null or (at.get(connection.from, 0) as int) >= connection.points


## Whether `node` is open: any one Connection into it is met.
func is_open(node: TreeNode, at: Dictionary[TreeNode, int] = ranks) -> bool:
	for connection in node.connections:
		if is_met(connection, at):
			return true
	return false


## Puts one more point in `node`. Whether it did: refused, changing nothing, for a Node not in its
## tree, one that is not open, or one at its highest Rank. Where the point comes from is the caller's
## to settle: the player's come from the Build's points left.
func invest(node: TreeNode) -> bool:
	if node not in tree_nodes() or not is_open(node) or rank(node) >= node.highest_rank:
		return false
	ranks[node] = rank(node) + 1
	return true


## What one Take back would return. A preview owns a copy of the ranks and
## never moves a Support or changes the live Build.
class Refund:
	var remaining: Dictionary[TreeNode, int]
	var points := 0
	var cleared: Array[TreeNode] = []
	var sockets: Array[TreeNode] = []


func refund(node: TreeNode) -> Refund:
	var result := Refund.new()
	result.remaining = ranks.duplicate()
	if rank(node) == 0:
		return result
	result.points = 1
	result.remaining[node] -= 1
	if result.remaining[node] == 0:
		result.remaining.erase(node)
	# Repeat in case a child came before its last parent in the tree file.
	var losing := true
	while losing:
		losing = false
		for other in tree_nodes():
			if result.remaining.has(other) and not is_open(other, result.remaining):
				result.points += result.remaining[other]
				result.remaining.erase(other)
				result.cleared.append(other)
				losing = true
	if not socketed.is_empty():
		var after := TagPass.new(tags, _effects_at(result.remaining, false))
		for socket in tree_nodes():
			if not socketed.has(socket):
				continue
			if not result.remaining.has(socket) or not socketed[socket].missing(after.tags).is_empty():
				result.sockets.append(socket)
	return result


## Recalculate at press time so the preview cannot commit outdated ranks.
func take_back(node: TreeNode, cleared: Array[TreeNode] = []) -> Array[Modifier]:
	var result := refund(node)
	var out: Array[Modifier] = []
	if result.points > 0:
		ranks.assign(result.remaining)
		cleared.append_array(result.cleared)
		for socket in result.sockets:
			out.append(unsocket(socket))
	return out


## Puts `support` in Socket `node`. A Support already in another of its Sockets moves, leaving that
## one empty: a Skill holds one copy. What is left over: what the Socket held (null if empty), or
## `support` itself when refused, for a Node that is not one of its Sockets, a Socket without its
## point, or a Support that doesn't fit (see fits()).
func socket(node: TreeNode, support: Modifier) -> Modifier:
	if node not in tree_nodes() or not node.is_socket or rank(node) < 1 or not fits(support).is_empty():
		return support
	var was_at: Variant = socketed.find_key(support)
	if was_at != null:
		socketed.erase(was_at)
	var out := unsocket(node) # after the move, so a Support put where it already is gives null
	socketed[node] = support
	return out


## Empties Socket `node`, leaving its point in. What came out, or null for an empty Socket or a Node
## that is not one.
func unsocket(node: TreeNode) -> Modifier:
	var out: Modifier = socketed.get(node)
	socketed.erase(node)
	return out


## The number called `name` as it stands now with `modifiers`, outside any activation.
func number(name: StringName, modifiers: Array[Modifier]) -> float:
	return snapshot(modifiers).number(name)


## The Skill's numbers as the Skill page shows them: as they stand with its Nodes and Supports, and
## `more`. A Skill with more than one Hit shows the numbers of each under a name of its own.
func shown_numbers(more: Array[Modifier] = []) -> Dictionary[StringName, float]:
	return snapshot(more).numbers


## What the Skill does when activated, as `snapshot` says, aimed at `aim`: an offset on the
## ground from the Character, with a direction. Its direction is where the Skill goes; for a Skill
## whose Aim mode holds a spot, its length is how far. What the Skill does happens in this call, at
## the moment it is activated; something it sets going, such as a ball, may go on by itself. A
## Skill reads its numbers from `snapshot`, not from itself.
## Each Skill overrides it; try_activate() calls it.
func _activate(_snapshot: Snapshot, _aim: Vector3) -> void:
	pass


## Goes on with an activation that moves its Enemy, such as a roll, for `delta` seconds, and says whether it
## still goes on. The Enemy that activated it calls it each physics frame from then on, instead of walking,
## until it says no. Most Skills are done once activated.
func go_on(_delta: float) -> bool:
	return false


## Ends at once what go_on() was doing: its Enemy died.
func cut_short() -> void:
	pass


## Shows on the ground, building up over `seconds`, what an activation along `aim` with `modifiers`
## would reach: an Enemy's Wind-up (see WindUp). Nothing for a Skill that doesn't show one. Kept out
## of _activate(), which is the moment of activation itself.
func show_wind_up(_aim: Vector3, _seconds: float, _modifiers: Array[Modifier]) -> void:
	pass


## Takes away at once what show_wind_up() showed: the Wind-up ended with nothing activated.
func hide_wind_up() -> void:
	pass


## The Skill's colour in the world, as its Skill slot shows it: the Theme's SkillColour named after
## its scene, or white for a Skill without one. For what a Skill draws in the world in its colour.
func colour() -> Color:
	var named := StringName(scene_file_path.get_file().get_basename())
	var theme := ThemeDB.get_project_theme()
	return theme.get_color(named, &"SkillColour") if theme.has_color(named, &"SkillColour") else Color.WHITE


## Where an activation aimed at `aim` acts, as an offset on the ground from its Character, for a
## Skill whose Aim mode holds a spot: the aim, no farther than `reach`. The aim marker shows it.
func spot_for(aim: Vector3, reach: float) -> Vector3:
	return Vector3(aim.x, 0.0, aim.z).limit_length(reach)


## Where an auto-aimed activation goes, given that Auto-aim points at `aim`: there, for most Skills.
func auto_aimed(aim: Vector3) -> Vector3:
	return aim


## What an activation aimed at `aim` would pick out, to ring it while aiming; null for most Skills.
func target_for(_aim: Vector3) -> Node3D:
	return null


## How far to each side of its way there an activation now would hit, for the aim marker to show; 0 for
## most Skills. Only for a Skill whose Aim mode holds a spot.
func path_width() -> float:
	return 0.0


## How far around the spot an activation now would act, for the aim marker's ring to show; 0 for most
## Skills, whose ring only marks the spot. Only for a Skill whose Aim mode holds a spot.
func spot_radius() -> float:
	return 0.0


## The layers of every Faction hostile to its Character's: where its Hits look.
func hostile_mask() -> int:
	return Faction.hostile_mask(character.faction)


## This activation's Hit: made as `snapshot` and dealt by the Skill's Character. A Skill that hits
## makes one per activation and lands that one on every Hurtbox it reaches (see Hit.land()), at
## once or, for a ball, as it flies. `freezes`: whether its impact freezes the world; a
## projectile's doesn't. One that spent a Super carrot shows as `super_feedback`, which always freezes
## it; any other as `feedback`, or null for the shared set. It carries hostile_mask(), for a Burst after
## the Skill is gone. For the Skills themselves.
func _hit(snapshot: Snapshot, freezes := true, feedback: HitFeedback = null) -> Hit:
	if super_carrot and super_carrot in snapshot.applied and super_feedback:
		return Hit.new(snapshot, character, true, hostile_mask(), super_feedback)
	return Hit.new(snapshot, character, freezes, hostile_mask(), feedback)


## Puts `node` in the world beside the Skill's Character, where it lives on by itself and outlives
## the Skill and the Character: a ball in flight. Everything a Skill leaves in the world goes
## through here. For the Skills themselves.
func _add_to_world(node: Node3D) -> void:
	character.add_sibling(node)
