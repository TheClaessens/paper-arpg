class_name Snapshot
extends RefCounted
## A Snapshot (see GLOSSARY.md): a Skill with every Modifier that applied when it was
## activated. of() makes one; Skill.try_activate() asks for one per activation, and everything
## the activation causes reads its numbers from it.
## Its fields can't be replaced and its lists are read-only, so it never changes after it is made.

## How hard what comes back hits, against the first time.
const ECHO_STRENGTH := 0.5

## The Skill's tags, implied ones included.
var tags: Array[StringName]:
	get:
		return _tags
	set(_value):
		assert(false, "A Snapshot never changes")
## Each of the Skill's numbers (see Skill.numbers()), with the Modifiers applied. of() makes none
## of them below 0.
var numbers: Dictionary[StringName, float]:
	get:
		return _numbers
	set(_value):
		assert(false, "A Snapshot never changes")
## One line per Modifier it was made with, the Character's and then the Skill's Supports: whether
## it applied, and why not when it missed.
var why: Array[String]:
	get:
		return _why
	set(_value):
		assert(false, "A Snapshot never changes")
## The Modifiers it was made with that applied, in list order: their Triggers fire (see triggers()).
var applied: Array[Modifier]:
	get:
		return _applied
	set(_value):
		assert(false, "A Snapshot never changes")

var _tags: Array[StringName]
var _numbers: Dictionary[StringName, float]
var _why: Array[String]
var _applied: Array[Modifier]


func _init(snapshot_tags: Array[StringName], snapshot_numbers: Dictionary[StringName, float], snapshot_why: Array[String], snapshot_applied: Array[Modifier] = []) -> void:
	_tags = snapshot_tags
	_numbers = snapshot_numbers
	_why = snapshot_why
	_applied = snapshot_applied
	_tags.make_read_only()
	_numbers.make_read_only()
	_why.make_read_only()
	_applied.make_read_only()


## The Snapshot of a Skill whose own tags are `own_tags` and own numbers `own_numbers`, with the
## Character's `modifiers`. The tag pass (see TagPass) settles the tags and which Modifiers
## apply; then the number changes of every Modifier that applies stack together, one stack per
## number, whether or not it changes tags (see docs/adr/0002). Each entry of `modifiers` counts:
## the same Modifier listed twice applies twice (see docs/adr/0003).
static func of(own_tags: Array[StringName], own_numbers: Dictionary[StringName, float], modifiers: Array[Modifier]) -> Snapshot:
	var tag_pass := TagPass.new(own_tags, modifiers)
	var changes: Array[NumberChange] = []
	var why: Array[String] = []
	var applied: Array[Modifier] = []
	for modifier in modifiers:
		# ponytail: every Snapshot writes a why line per Modifier, even one made only to aim;
		# write them only when read, if a profile on the phone points here.
		why.append(tag_pass.explain(modifier))
		if tag_pass.applies(modifier):
			applied.append(modifier)
			changes.append_array(modifier.number_changes)
	var result: Dictionary[StringName, float] = {}
	for name in own_numbers:
		result[name] = _stack(own_numbers[name], name, changes)
	return Snapshot.new(tag_pass.tags, result, why, applied)


## The number called `name`, `value` at first, with each of `changes` to it: flat additions
## first, then the sum of every Increased percentage, then each More percentage on its own.
## No number comes out below 0: after its flat additions it is at least 0, Increased stops at
## -100%, and so does each More.
static func _stack(value: float, name: StringName, changes: Array[NumberChange]) -> float:
	var increased := 0.0
	var more := 1.0
	for change in changes:
		if change.number != name:
			continue
		match change.kind:
			NumberChange.Kind.FLAT:
				value += change.amount
			NumberChange.Kind.INCREASED:
				increased += change.amount
			NumberChange.Kind.MORE:
				more *= maxf(0.0, 1.0 + change.amount / 100.0)
	return maxf(0.0, value) * maxf(0.0, 1.0 + increased / 100.0) * more


## Whether what it sends out comes back once (see Skill.COMES_BACK).
func comes_back() -> bool:
	return numbers.get(Skill.COMES_BACK, 0.0) >= 1.0


## The Snapshot of what comes back of this activation: the same, but it doesn't come back again, and its
## Damage, its share of Health and each number in `weaker` are half of what they were.
func echo(weaker: Array[StringName] = []) -> Snapshot:
	var halved := numbers.duplicate()
	for name: StringName in [Skill.DAMAGE] + weaker:
		halved[name] = number(name) * ECHO_STRENGTH
	halved[Skill.HEALTH_SHARE] = numbers.get(Skill.HEALTH_SHARE, 0.0) * ECHO_STRENGTH
	halved[Skill.COMES_BACK] = 0.0
	return Snapshot.new(tags.duplicate(), halved, why.duplicate(), applied.duplicate())


## `other`, the numbers of a Hit of its own that this activation makes, such as a last crunch, with this
## one's chance to be critical.
func with_luck(other: Dictionary[StringName, float]) -> Dictionary[StringName, float]:
	for name: StringName in [Skill.CRITICAL_CHANCE, Skill.CRITICAL_DAMAGE]:
		other[name] = numbers.get(name, 0.0)
	return other


## The Snapshot of a critical Hit of this activation: its Damage as much more as it says. What that Hit sets
## off is not rolled again.
func critical() -> Snapshot:
	var harder := numbers.duplicate()
	harder[Skill.DAMAGE] = number(Skill.DAMAGE) * number(Skill.CRITICAL_DAMAGE) / 100.0
	harder[Skill.CRITICAL_CHANCE] = 0.0
	return Snapshot.new(tags.duplicate(), harder, why.duplicate(), applied.duplicate())


## The number called `name`, such as Cooldown or Range. Asking for one the Skill doesn't have
## is a bug in that Skill.
func number(name: StringName) -> float:
	assert(numbers.has(name), "The Snapshot has no number '%s'. It has: %s" % [name, numbers.keys()])
	return numbers[name]


## The number called `name` read as a count of something, such as balls: rounded down, and never
## below `least` (see GLOSSARY.md, Projectile count).
func count(name: StringName, least: int) -> int:
	return maxi(least, floori(number(name)))


## The Triggers for `when` of the Modifiers that applied, in list order.
func triggers(when: Trigger.When) -> Array[Trigger]:
	var found: Array[Trigger] = []
	for modifier in applied:
		for trigger in modifier.triggers:
			if trigger.when == when:
				found.append(trigger)
	return found
