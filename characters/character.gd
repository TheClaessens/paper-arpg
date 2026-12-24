class_name Character
extends CharacterBody3D
## A Character (see GLOSSARY.md): the player's hero, an Ally or an Enemy. It holds its Faction, its
## Modifiers and its Skills, and wires its components: its Health shows on its Health bar, if it
## has one, and a Hit on its Hurtbox lowers its Health, starts its Stagger and flashes (if it has
## Damage) and rocks its Standee. At 0 Health it dies (see _die()); restored, it stands up
## again (see _restore()). A killing Hit fires its kill Triggers where it stood (see Trigger) and
## tells its dealer (killed).
## Wiring and identity only: Player, Ally and Enemy decide where it walks, what it activates and what
## follows its death, and the script driving the body (the Enemy) slides with the Stagger.
## Without a Hurtbox it can't be hit; without a Stagger it is never staggered. It puts its Hurtbox
## on its Faction's layer and hands itself to its Skills; its body's collision layers and its Aggro
## are its scene's.
## A script that extends it and has _ready() calls super() first: a subclass's _ready()
## replaces this one.

## See damage_of().
const MOST_SHARE := 2.0

## It died, and its Standee has sunk through the floor.
signal sunk
## Its Hit killed `victim`. Emitted by the Character killed, on the Hit's dealer (see _on_hit_taken()).
signal killed(victim: Character)
## It is no longer underground: it popped up, died or was put elsewhere (see come_up()).
signal came_up

## Its Faction: its Hurtbox goes on that Faction's layer, and its Skills hit only Hurtboxes
## hostile to it. The Enemies' unless its scene says otherwise, as the player's scene does.
@export var faction := Faction.Id.ENEMIES
## Its Modifiers: every activation of its Skills is made with them.
@export var modifiers: Array[Modifier] = []
## The Sound of a Hit that hurts it, and of its death; null for none. A Hit on an Enemy has its Hit
## feedback's Sound instead.
@export var hurt_sound: AudioStream
@export var death_sound: AudioStream

## Its Timed Modifiers (see GLOSSARY.md), each with the seconds it has left. Changed only through
## give() and wear_off(), and emptied when it dies.
var timed: Dictionary[Modifier, float] = {}

## Whether it is underground (see GLOSSARY.md). Changed only through go_underground() and come_up().
var is_underground := false

## Its Standee, for a movement Skill, which controls its pose while it moves it.
var standee: Standee:
	get:
		return _standee

## The Skills it has: every Skill under its Skills node.
var skills: Array[Skill]:
	get:
		var found: Array[Skill] = []
		for child in $Skills.get_children():
			if child is Skill:
				found.append(child as Skill)
		return found

## How much more Damage it can take.
@onready var health: Health = $Health
## Shows its Health while it is below the maximum, or null: the player's Health shows in the HUD.
@onready var health_bar: HealthBar = get_node_or_null(^"HealthBar")
## The part of it that Skills hit, or null: then it can't be hit.
@onready var hurtbox: Hurtbox = get_node_or_null(^"Hurtbox")
## Its Super carrots, or null: only the player's Character holds any.
@onready var super_carrots: SuperCarrots = get_node_or_null(^"SuperCarrots")
@onready var _stagger: Stagger = get_node_or_null(^"Stagger") # null: never staggered
@onready var _movement: Movement = get_node_or_null(^"Movement") # null: it doesn't walk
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
	add_to_group(Faction.group(faction))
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


## Runs its Timed Modifiers' time on by `delta` seconds, dropping each whose time is up.
func wear_off(delta: float) -> void:
	for modifier: Modifier in timed.keys():
		timed[modifier] -= delta
		if timed[modifier] <= 0.0:
			timed.erase(modifier)


## Takes `share` of its walking speed away until `source` says another share or lets go with 0: it is Slowed
## (see GLOSSARY.md). Of several sources only the largest share counts.
func slow(source: Object, share: float) -> void:
	if _movement:
		_movement.slow(source, share)


## Adds `share` of its walking speed for `seconds` (see Movement.hasten()).
func hasten(share: float, seconds: float) -> void:
	if _movement:
		_movement.hasten(share, seconds)


## Takes it underground: off every collision layer, so nothing can hit, aim at, notice or bump into it.
## It can't activate a Skill until it comes up, and a script that extends it doesn't walk it. The
## Skill that takes it down moves it, and brings it up with come_up().
func go_underground() -> void:
	is_underground = true
	velocity = Vector3.ZERO
	collision_layer = 0
	if hurtbox:
		hurtbox.collision_layer = 0


## Brings it up where it is, back on its layers, its Standee standing: at the end of the Skill that took
## it down, or cutting that short, as death and a Level change do. Nothing if it isn't underground.
func come_up() -> void:
	if not is_underground:
		return
	is_underground = false
	collision_layer = _body_layer
	if hurtbox:
		hurtbox.collision_layer = Faction.layer(faction)
	_standee.end_pose()
	came_up.emit()


## Gives it `skill`: puts it under its Skills node, which stands where it stands and comes before
## whatever activates its Skills, and becomes its Character (Skill.character). Before or after it
## enters the tree.
func add_skill(skill: Skill) -> void:
	$Skills.add_child(skill)
	skill.character = self


## At 0 Health: stops (its _physics_process no longer runs), leaves every collision layer so
## nothing can hit, aim at, ring or bump into it, hides any Health bar, and sinks through the
## floor where it stood, and loses its Timed Modifiers. A script that extends it adds what else
## stops, and what follows the sink.
func _die() -> void:
	come_up() # first, as it puts it back on its layers
	Sounds.play(death_sound)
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


## How much Health a Hit made as `snapshot` takes from it now: its Damage, and its share of the Health left,
## which is never more than MOST_SHARE times its Damage, so many small Hits can't melt a Boss.
func damage_of(snapshot: Snapshot) -> float:
	var damage := snapshot.number(Skill.DAMAGE)
	var share: float = snapshot.numbers.get(Skill.HEALTH_SHARE, 0.0)
	return damage + minf(health.current * share / 100.0, damage * MOST_SHARE)


# A Hit on its Hurtbox, pushing along `direction` (a unit vector on the ground): the one place a
# Hit lands on a Character, whoever it is. Damage first, then the Stagger, then the Standee. What
# it takes is worked out here and written nowhere on the Hit, which lands unchanged on the next
# Hurtbox. The world's part of Hit feedback, the freeze and the shake, is Hit.land()'s.
func _on_hit_taken(hit: Hit, direction: Vector3) -> void:
	var snapshot := hit.snapshot
	health.damage(damage_of(snapshot))
	# Only the Hit that killed it gets here dead: a Hit on a dead Hurtbox misses before this.
	if health.is_dead():
		Trigger.fire(Trigger.When.KILL, hit, self, global_position, direction)
		var dealer := hit.dealer
		if dealer:
			dealer.killed.emit(self)
	if _stagger:
		_stagger.start(direction * snapshot.number(Skill.KNOCKBACK), snapshot.number(Skill.STAGGER))
	var feedback := hit.feedback
	if snapshot.number(Skill.DAMAGE) > 0.0: # a Hit with no Damage only pushes: no flash of a wound
		Sounds.play(hurt_sound)
		_standee.flash(feedback.flash)
	_standee.recoil(feedback.recoil)
	if feedback.effect:
		var effect: Node3D = feedback.effect.instantiate()
		var at := position + Vector3.UP * Hurtbox.BODY_HEIGHT
		# Before it enters: it plays at once. Its -Z goes the way the Hit pushes.
		effect.transform = Transform3D(Basis.looking_at(direction) if direction else Basis.IDENTITY, at)
		add_sibling(effect) # in the world: it plays on after this Character is gone
