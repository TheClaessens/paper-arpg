class_name Character
extends CharacterBody3D
## A Character (see GLOSSARY.md): the player's hero, an Enemy or an Ally. It holds its Faction, its
## Modifiers and its Skills, and wires its components: its Health shows on its Health bar, if it
## has one, and a Hit on its Hurtbox lowers its Health, starts its Stagger and flashes (if it has
## Damage) and squashes its Standee. At 0 Health it dies (see _die()); restored, it stands up
## again (see _restore()). A killing Hit fires its kill Triggers where it stood (see Trigger) and
## tells its dealer (killed).
## Wiring and identity only: Player, Enemy and Ally decide where it walks, what it activates and what
## follows its death, and the script driving the body (the Enemy) slides with the Stagger.
## Without a Hurtbox it can't be hit; without a Stagger it is never staggered. It puts its Hurtbox
## on its Faction's layer and hands itself to its Skills; its body's collision layers and its Aggro
## are its scene's.
## A script that extends it and has _ready() calls super() first: a subclass's _ready()
## replaces this one.

## It died, and its Standee has sunk through the floor.
signal sunk
## Its Hit killed `victim`. Emitted by the Character killed, on the Hit's dealer (see _on_hit_taken()).
signal killed(victim: Character)

## Its Faction: its Hurtbox goes on that Faction's layer, and its Skills hit only Hurtboxes
## hostile to it. The Enemies' unless its scene says otherwise, as the player's scene does.
@export var faction := Faction.Id.ENEMIES
## Its Modifiers: every activation of its Skills is made with them.
@export var modifiers: Array[Modifier] = []

## Its Timed Modifiers (see GLOSSARY.md), each with the seconds it has left. Changed only through
## give() and wear_off(), and emptied when it dies.
var timed: Dictionary[Modifier, float] = {}

## The Skills it has: every Skill under its Skills node.
var skills: Array[Skill]:
	get:
		var found: Array[Skill] = []
		for child in $Skills.get_children():
			if child is Skill:
				found.append(child as Skill)
		return found

## The Character's Standee, for a Skill that shows something on it: Teleport's pop-up.
var standee: Standee:
	get:
		return _standee

## How much more Damage it can take.
@onready var health: Health = $Health
## Shows its Health while it is below the maximum, or null: the player's Health shows in the HUD.
@onready var health_bar: HealthBar = get_node_or_null(^"HealthBar")
## The part of it that Skills hit, or null: then it can't be hit.
@onready var hurtbox: Hurtbox = get_node_or_null(^"Hurtbox")
@onready var _stagger: Stagger = get_node_or_null(^"Stagger") # null: never staggered
@onready var _standee: Standee = $Standee
@onready var _body_layer := collision_layer # the body's collision layers while alive: the scene's


func _ready() -> void:
	if health_bar:
		health.changed.connect(health_bar.show_health)
	health.died.connect(_die)
	health.restored.connect(_restore)
	_standee.sunk.connect(sunk.emit)
	if hurtbox:
		hurtbox.collision_layer = Faction.layer(faction)
		hurtbox.hit_taken.connect(_on_hit_taken)
	for skill in skills:
		skill.character = self
	set_physics_process_internal(true)


# Timed Modifiers wear off on internal physics processing, as a Skill's Cooldown runs: a script that
# extends this one has its own _physics_process(), which Player and Enemy stop when they die.
# _notification() runs for every script in the chain, so none calls super() in it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_INTERNAL_PHYSICS_PROCESS:
		wear_off(get_physics_process_delta_time())


## The list every activation of its Skills is made with: its Modifiers, then its Timed Modifiers.
## Worked out when asked, so a Timed Modifier wearing off is gone from the next activation.
func activation_modifiers() -> Array[Modifier]:
	var all: Array[Modifier] = []
	all.append_array(modifiers)
	for modifier in timed:
		all.append(modifier)
	return all


## Gives it `modifier` as a Timed Modifier for the modifier's `lasts` seconds. Given again while it
## lasts, its time starts over: held once, never stacked. A dead Character is given none.
func give(modifier: Modifier) -> void:
	if health and health.is_dead():
		return
	timed[modifier] = modifier.lasts


## How many seconds `modifier` has left as its Timed Modifier: 0 when it doesn't hold it.
func time_left(modifier: Modifier) -> float:
	return timed.get(modifier, 0.0)


## Runs its Timed Modifiers' time on by `delta` seconds, dropping each whose time is up.
func wear_off(delta: float) -> void:
	for modifier: Modifier in timed.keys():
		timed[modifier] -= delta
		if timed[modifier] <= 0.0:
			timed.erase(modifier)


## Gives it `skill`: puts it under its Skills node, which stands where it stands and comes before
## whatever activates its Skills, and becomes its Character (Skill.character). Before or after it
## enters the tree.
func add_skill(skill: Skill) -> void:
	$Skills.add_child(skill)
	skill.character = self


## Its Skill whose node name is `name`, in any case, or null. For the Console commands that name a
## Skill: the Player's and its Build's.
func skill_named(name: String) -> Skill:
	for skill in skills:
		if String(skill.name).to_lower() == name.to_lower():
			return skill
	return null


## What a Console command says when no Skill of its is named `name`.
func unknown_skill(name: String) -> String:
	return "Unknown Skill '%s'. The player has: %s" % [name, ", ".join(skills.map(func(skill: Skill) -> String: return skill.name))]


## At 0 Health: stops (its _physics_process no longer runs), leaves every collision layer so
## nothing can hit, aim at, ring or bump into it, hides any Health bar, and sinks through the
## floor where it stood, and loses its Timed Modifiers. A script that extends it adds what else
## stops, and what follows the sink.
func _die() -> void:
	set_physics_process(false) # and no sliding, so the killing Hit doesn't knock it back
	timed.clear() # death ends every Timed Modifier
	_standee.play(&"idle") # no walk wobble on top of the sink's
	collision_layer = 0
	if hurtbox:
		hurtbox.collision_layer = 0
	if health_bar:
		health_bar.hide()
	_standee.sink()


## Its Health was restored from 0: undoes _die(), even mid-sink, and stands it up where it is.
## Whoever restored it puts it where it should be. A script that extends _die() undoes its own
## part here.
func _restore() -> void:
	set_physics_process(true)
	collision_layer = _body_layer
	if hurtbox:
		hurtbox.collision_layer = Faction.layer(faction)
	_standee.stand_up()


# A Hit on its Hurtbox, pushing along `direction` (a unit vector on the ground): the one place a
# Hit lands on a Character, whoever it is. Damage first, then the Stagger, then the Standee. What
# it takes is worked out here and written nowhere on the Hit, which lands unchanged on the next
# Hurtbox. The world's part of Hit feedback, the freeze and the shake, is Hit.land()'s.
func _on_hit_taken(hit: Hit, direction: Vector3) -> void:
	var snapshot := hit.snapshot
	health.damage(snapshot.number(Skill.DAMAGE))
	# Only the Hit that killed it gets here dead: a Hit on a dead Hurtbox misses before this.
	if health.is_dead():
		Trigger.fire(Trigger.When.KILL, hit, self, global_position, direction)
		var dealer := hit.dealer
		if dealer:
			dealer.killed.emit(self)
	if _stagger:
		_stagger.start(direction * snapshot.number(Skill.KNOCKBACK), snapshot.number(Skill.STAGGER))
	var feedback := HitFeedback.shared()
	if snapshot.number(Skill.DAMAGE) > 0.0: # a Hit with no Damage only pushes: no flash of a wound
		_standee.flash(feedback.flash)
	_standee.squash(feedback.squash)
