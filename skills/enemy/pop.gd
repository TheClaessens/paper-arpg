@tool
class_name Pop
extends Skill
## The popper's end: when its fuse, the Wind-up, has run out it bursts on everyone near it, other Enemies
## too, and is gone. Killed before that it bursts on the other Enemies only.

## How much more Damage it does to other Enemies.
@export var damage_to_others := 3.0

var _popped := false


func _ready() -> void:
	if not Engine.is_editor_hint():
		_watch.call_deferred() # its Character is set once that is ready


func _watch() -> void:
	if character:
		character.health.died.connect(_on_died)


func _activate(made: Snapshot, aim: Vector3) -> void:
	Burst.land(_hit(made, false), character, character.global_position, aim.normalized())
	_pop(made)
	var enemy := character as Enemy
	var quarry := enemy.quarry() if enemy else null
	character.health.damage(character.health.current)
	if quarry:
		quarry.killed.emit(character)


# Deferred: the Hit that killed it is still landing.
func _on_died() -> void:
	if not _popped:
		_pop.call_deferred(snapshot(character.activation_modifiers()))


func _pop(made: Snapshot) -> void:
	_popped = true
	if not character.is_inside_tree(): # its Level went in the same step
		return
	Sounds.play(sound)
	Burst.land(Crossfire.hit(character, made, damage_to_others), character, character.global_position, Vector3.BACK,
			[character.hurtbox])
