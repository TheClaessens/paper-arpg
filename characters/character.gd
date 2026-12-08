class_name Character
extends CharacterBody3D
## A Character (see GLOSSARY.md): the player's hero or an Enemy. It holds its Faction, its
## Modifiers and its Skills, and wires its components: its Health shows on its Health bar, and
## a Hit on its Hurtbox lowers its Health, starts its Stagger and flashes and squashes its
## Standee. At 0 Health it dies (see _die()); restored, it stands up again (see _restore()). A
## killing Hit with Burst on kill bursts where it stood (see Burst), unless a Burst landed it.
## Wiring and identity only: Player and Enemy decide where it walks, what it activates and what
## follows its death, and the script driving the body (the Enemy) slides with the Stagger.
## Without a Hurtbox it can't be hit; without a Stagger it is never staggered. It puts its Hurtbox
## on its Faction's layer and hands itself to its Skills; its body's collision layers and its Aggro
## are its scene's.
## A script that extends it and has _ready() calls super() first: a subclass's _ready()
## replaces this one.

## It died, and its Standee has sunk through the floor.
signal sunk

## Its Faction: its Hurtbox goes on that Faction's layer, and its Skills hit only Hurtboxes
## hostile to it. The Enemies' unless its scene says otherwise, as the player's scene does.
@export var faction := Faction.Id.ENEMIES
## Its Modifiers: every activation of its Skills is made with them.
@export var modifiers: Array[Modifier] = []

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
## Shows its Health while it is below the maximum.
@onready var health_bar: HealthBar = $HealthBar
## The part of it that Skills hit, or null: then it can't be hit.
@onready var hurtbox: Hurtbox = get_node_or_null(^"Hurtbox")
@onready var _stagger: Stagger = get_node_or_null(^"Stagger") # null: never staggered
@onready var _standee: Standee = $Standee
@onready var _body_layer := collision_layer # the body's collision layers while alive: the scene's


func _ready() -> void:
	health.changed.connect(health_bar.show_health)
	health.died.connect(_die)
	health.restored.connect(_restore)
	_standee.sunk.connect(sunk.emit)
	if hurtbox:
		hurtbox.collision_layer = Faction.layer(faction)
		hurtbox.hit_taken.connect(_on_hit_taken)
	for skill in skills:
		skill.character = self


## Gives it `skill`: puts it under its Skills node, which stands where it stands and comes before
## whatever activates its Skills, and becomes its Character (Skill.character). Before or after it
## enters the tree.
func add_skill(skill: Skill) -> void:
	$Skills.add_child(skill)
	skill.character = self


## At 0 Health: stops (its _physics_process no longer runs), leaves every collision layer so
## nothing can hit, aim at, ring or bump into it, hides its Health bar, and sinks through the
## floor where it stood. A script that extends it adds what else stops, and what follows the sink.
func _die() -> void:
	set_physics_process(false) # and no sliding, so the killing Hit doesn't knock it back
	_standee.play(&"idle") # no walk wobble on top of the sink's
	collision_layer = 0
	if hurtbox:
		hurtbox.collision_layer = 0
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
	if health.is_dead() and SkillTag.BURST_ON_KILL in snapshot.tags and not Burst.is_landing():
		Burst.land(hit, self, global_position, direction)
	if _stagger:
		_stagger.start(direction * snapshot.number(Skill.KNOCKBACK), snapshot.number(Skill.STAGGER))
	var feedback := HitFeedback.shared()
	_standee.flash(feedback.flash)
	_standee.squash(feedback.squash)
