@tool
class_name Sprout
extends Skill
## Sprout: its Character grows an Ally out of the ground, which fights along for a while (see Ally). One
## that spends a Super carrot grows a bigger one. A Character has one at a time, or two with the Node for it:
## growing again ends those there are. Its Damage, Knockback, Stagger and Burst radius are the Ally's
## attack's, fixed as it is activated, as its Health and Lifetime are. How fast the Ally walks and attacks
## is its scene's. With its Node for it, its Throw range is above 0 and the Ally throws carrots from that
## far, in place of its scene's attack. What the Modifiers do where a projectile ends, that throw does
## (see Ally.be_with()). With its last Node, each bursts as it dies, for a Damage of its own.
## With the Gear for it (Skill.COMES_BACK), each grows back once where it died, for half as long.

## The names of the Ally's Health, Lifetime and Draw radius (see GLOSSARY.md), and of how far it throws,
## among the Skill's numbers.
const ALLY_HEALTH := &"Ally Health"
const LIFETIME := &"Lifetime"
const DRAW_RADIUS := &"Draw radius"
const THROW_RANGE := &"Throw range"
## The names of how many it grows at once and of the Damage of an Ally that bursts as it dies.
const SPROUTS := &"Sprouts"
const LAST_DAMAGE := &"Last crunch Damage"
## How far apart two of them grow, in world units.
const APART := 1.4
## The Knockback and Stagger of an Ally that bursts as it dies.
const LAST_KNOCKBACK := 0.7
const LAST_STAGGER := 0.25

## Placeholder: how much Health the Ally has.
@export var ally_health := 120.0
## Placeholder: how long the Ally lives when nothing hits it, in seconds.
@export var lifetime := 10.0
## Its Draw radius, in world units: 0, as it draws no Enemy without the Node for it.
@export var draw_radius := 0.0
## How far the Ally throws, in world units: 0, as it throws nothing without the Node for it.
@export var throw_range := 0.0
## How many it grows at once.
@export var sprouts := 1.0
## The Damage of an Ally that bursts as it dies: 0, as none does without the Node for it.
@export var last_damage := 0.0
## Placeholder: how far from its Character it grows when nobody picked the spot, in world units.
@export var tap_distance := 1.6
## What it grows: a scene whose root is an Ally, and the one it grows for a Super carrot.
@export var ally: PackedScene
@export var super_ally: PackedScene
## What each of the two attacks with when it throws: a scene whose root is a Throw.
@export var sling: PackedScene
@export var super_sling: PackedScene
## The hole it comes out of.
@export var hole: PackedScene
## What an Ally that bursts as it dies shows, made for a Burst radius of 1 and scaled to the real one.
@export var burst_look: PackedScene
## The Sound of that burst.
@export var burst_sound: AudioStream

var _grown: Array[Ally] = [] # the last ones, each freed once it is dead


func numbers() -> Dictionary[StringName, float]:
	var all := super()
	all[ALLY_HEALTH] = ally_health
	all[LIFETIME] = lifetime
	all[DRAW_RADIUS] = draw_radius
	all[THROW_RANGE] = throw_range
	all[SPROUTS] = sprouts
	all[LAST_DAMAGE] = last_damage
	return all


func _activate(snapshot: Snapshot, aim: Vector3) -> void:
	var before := _grown.duplicate()
	_grown.clear() # first: only one that is still among them grows back
	for ally_there: Variant in before: # a freed one can't be read as an Ally
		if is_instance_valid(ally_there):
			(ally_there as Ally).wither()
	var middle := character.global_position + spot_for(aim, snapshot.number(RANGE))
	var count := snapshot.count(SPROUTS, 1)
	var aside := aim.normalized().cross(Vector3.UP) * APART
	for i in count:
		_grow(snapshot, _beside(middle, aside * (i - (count - 1) / 2.0)))


## The spot `aside` from `middle`, or as far that way as there is floor: never past a wall. Clear of Enemies.
func _beside(middle: Vector3, aside: Vector3) -> Vector3:
	if aside.is_zero_approx():
		return middle
	var world := character.get_world_3d()
	var spot := middle
	var end := middle + aside
	while spot != end:
		var next := spot.move_toward(end, LandingSpot.STEP)
		if not LandingSpot.on_floor(world, next) or LandingSpot.in_obstacle(world.direct_space_state, next):
			break
		spot = next
	return LandingSpot.find(middle, spot, world)


## Grows one at `spot`.
func _grow(snapshot: Snapshot, spot: Vector3) -> void:
	var is_super := super_carrot != null and super_carrot in snapshot.applied
	var earth: Node3D = hole.instantiate()
	_add_to_world(earth)
	earth.global_position = spot
	var grown: Ally = (super_ally if is_super else ally).instantiate()
	if snapshot.number(THROW_RANGE) > 0.0:
		grown.attack_with((super_sling if is_super else sling).instantiate() as Throw)
	grown.be_with(character, snapshot)
	_add_to_world(grown)
	grown.global_position = spot
	_grown.append(grown)
	if snapshot.number(LAST_DAMAGE) > 0.0:
		grown.health.died.connect(_burst_at.bind(grown, _last_hit(snapshot)))
	if snapshot.comes_back():
		grown.sunk.connect(_grow_back.bind(grown, snapshot))


## Grows one once more where `dead` has sunk, unless a newer one took its place or its Character is dead.
func _grow_back(dead: Ally, snapshot: Snapshot) -> void:
	if dead not in _grown or character.health.is_dead():
		return
	_grown.erase(dead)
	_grow(snapshot.echo([ALLY_HEALTH, LIFETIME, LAST_DAMAGE]), dead.global_position)


## The Hit of an Ally that bursts as it dies: its own Damage, so what changes its attack's doesn't change it.
func _last_hit(snapshot: Snapshot) -> Hit:
	var last: Dictionary[StringName, float] = {DAMAGE: snapshot.number(LAST_DAMAGE), KNOCKBACK: LAST_KNOCKBACK,
			STAGGER: LAST_STAGGER, BURST_RADIUS: snapshot.number(BURST_RADIUS)}
	return Hit.new(Snapshot.new(snapshot.tags, snapshot.with_luck(last), []), character, true, hostile_mask())


func _burst_at(dying: Ally, hit: Hit) -> void:
	Burst.land(hit, dying, dying.global_position, Vector3.RIGHT)
	Sounds.play(burst_sound)
	var shown: Node3D = burst_look.instantiate()
	shown.scale = Vector3.ONE * hit.snapshot.number(BURST_RADIUS)
	shown.position = dying.global_position # before it enters: it plays at once
	dying.add_sibling(shown)


## The Landing spot of `aim`, no farther than `reach`: where it grows.
func spot_for(aim: Vector3, reach: float) -> Vector3:
	var from := character.global_position
	return LandingSpot.find(from, from + super(aim, reach), character.get_world_3d()) - from


## Near its Character, on the way to what Auto-aim points at.
func auto_aimed(aim: Vector3) -> Vector3:
	return aim.normalized() * tap_distance
