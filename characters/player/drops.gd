class_name Drops
extends Node
## Which Drops (see GLOSSARY.md) the player's kills leave: one roll per kill. The rule is a
## placeholder (.scratch/skill-earning/spec.md).

const DropScene := preload("res://props/drop.tscn")

## Placeholder: how likely one kill leaves a Drop, from 0 (never) to 1 (always).
@export_range(0.0, 1.0) var chance := 0.25

## Where its rolls come from: a generator randomized as it is made, as Game.seeds is. A test seeds
## it to pin what drops.
var rolls := RandomNumberGenerator.new()


## The Support one kill leaves, or null for none. Placeholder: with `chance`, any of the proof
## Modifiers, each as likely.
func roll() -> Modifier:
	if rolls.randf() >= chance:
		return null
	var supports := Player.PROOF_MODIFIERS.values()
	return supports[rolls.randi_range(0, supports.size() - 1)] as Modifier


## Rolls for `killed` and leaves the Drop, if any, where it stands, beside it in its Level. Added at
## the end of the physics step: the killing Hit may land while the physics engine is reporting,
## when an Area can't enter the tree.
func leave(killed: Character) -> void:
	var support := roll()
	if support != null:
		_put.call_deferred(support, weakref(killed.get_parent()), killed.position)


## Puts a Drop of `support` at `at` in `level`'s space, unless its Level was freed first.
func _put(support: Modifier, level: WeakRef, at: Vector3) -> void:
	var parent := level.get_ref() as Node
	if parent == null:
		return # nothing made, so nothing is left out of the tree
	var drop: Drop = DropScene.instantiate()
	drop.support = support
	drop.position = at
	parent.add_child(drop)
