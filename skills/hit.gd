class_name Hit
extends RefCounted
## A Hit (see GLOSSARY.md): what one activation of a Skill does to each Hurtbox it reaches. The
## Skill makes it with Skill._hit() and lands it with land(), the same Hit on every Hurtbox the
## activation reaches. So it never changes: its fields can't be replaced, and each Character hit
## works out from it what it does to them and writes nothing back.

## The activation's Snapshot: the Character hit reads Damage, Knockback and Stagger from it.
var snapshot: Snapshot:
	get:
		return _snapshot
	set(_value):
		assert(false, "A Hit never changes")
## The Character that dealt it, or null: none was given, or that Character has been freed since
## (an Enemy is, once it has sunk). Never a freed Character.
var dealer: Character:
	get:
		return _dealer.get_ref() as Character
	set(_value):
		assert(false, "A Hit never changes")
## How it shows when it lands: the game's one shared set, unless its Skill gave it its own.
var feedback: HitFeedback:
	get:
		return _feedback
	set(_value):
		assert(false, "A Hit never changes")
## Whether its impact freezes the world. A projectile's doesn't, unless it spent a Super carrot.
var freezes: bool:
	get:
		return _freezes
	set(_value):
		assert(false, "A Hit never changes")
## The layers of every Faction hostile to the Character that dealt it, as that Character was when
## its Skill made it: where a Burst of it looks (see Burst). 0 when none was given.
var mask: int:
	get:
		return _mask
	set(_value):
		assert(false, "A Hit never changes")

## Whether it is a critical Hit (see rolled()).
var is_critical := false

var _snapshot: Snapshot
# The dealer can be freed while a Hit naming it lives on (an Enemy dying before its ball lands). A
# plain reference would hold a freed object, an error to read through a typed property; this reads null.
var _dealer: WeakRef
var _freezes: bool
var _mask: int
var _feedback: HitFeedback


## A Hit made as `hit_snapshot`, dealt by `hit_dealer` (or null for none), whose impact freezes
## the world if `hit_freezes`, whose Bursts land on the layers of `hit_mask`, and which shows as
## `hit_feedback` (null: the shared set). Skills make theirs with Skill._hit().
func _init(hit_snapshot: Snapshot, hit_dealer: Character, hit_freezes: bool, hit_mask := 0, hit_feedback: HitFeedback = null) -> void:
	_snapshot = hit_snapshot
	_dealer = weakref(hit_dealer) # an empty WeakRef for null
	_freezes = hit_freezes
	_mask = hit_mask
	_feedback = hit_feedback if hit_feedback else HitFeedback.shared()


## The Hit of what comes back of this one's activation (see Snapshot.echo()).
func echo() -> Hit:
	return Hit.new(_snapshot.echo(), dealer, false, _mask, _feedback)


## This Hit as it lands on one Character: itself, or by its critical chance a critical one.
func rolled() -> Hit:
	var chance: float = _snapshot.numbers.get(Skill.CRITICAL_CHANCE, 0.0)
	if chance <= 0.0 or randf() * 100.0 >= chance:
		return self
	var critical := Hit.new(_snapshot.critical(), dealer, _freezes, _mask, _feedback)
	critical.is_critical = true
	return critical


## Lands it on each Hurtbox in `pushes`, pushing each along its direction (a unit vector on the
## ground), and says whether it landed on any: a Hurtbox off every layer (its Character has died)
## misses. If it landed on an Enemy, the impact plays once, however many it landed on: the screen
## shakes, and the world freezes if `freezes`. On any other Character it shows only on that
## Character (see Character._on_hit_taken()), and the game keeps running.
func land(pushes: Dictionary[Hurtbox, Vector3]) -> bool:
	var landed := false
	var impact_viewport: Viewport = null # the viewport of an Enemy's Hurtbox it landed on
	for hurtbox in pushes:
		# Asked before it lands: the killing Hit takes its Enemy's Hurtbox off every layer.
		var on_enemy := hurtbox.is_of(Faction.Id.ENEMIES)
		if hurtbox.take_hit(self, pushes[hurtbox]):
			landed = true
			if on_enemy:
				impact_viewport = hurtbox.get_viewport()
	if impact_viewport:
		feedback.play_impact(impact_viewport, freezes)
	return landed
