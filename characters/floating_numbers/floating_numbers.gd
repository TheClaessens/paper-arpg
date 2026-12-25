class_name FloatingNumbers
extends Node3D
## The floating numbers (see GLOSSARY.md) of one Character: how much Damage a Hit on it does, and how much
## Health healing gives it back. This node stands where they pop up. A Hit's number is the whole Hit, also
## when the Character had less Health left. Hits that follow each other quickly add up in one number, and
## so does healing. A Health cost is no Hit and shows none.

const NUMBER := preload("res://characters/floating_numbers/floating_number.tscn")
const HEALING := Color("a6e05c")
## The colour of a Hit whose Hit feedback makes it stand out, such as a Super carrot's, or that is
## critical, and its size.
const BIG := Color("ffc21c")
const BIG_SIZE := 1.4

@export var hurtbox: Hurtbox
@export var health: Health
## The colour of a Hit's number: the player's own is red, so it can't be taken for one it dealt.
@export var hit_color := Color("fff8dc")
## Whether a Hit can stand out here (see HitFeedback.big_number).
@export var big_ones := true

var _hits: FloatingNumber
var _healing: FloatingNumber


func _ready() -> void:
	hurtbox.hit_taken.connect(_on_hit_taken)
	health.healed.connect(_on_healed)


func _on_hit_taken(hit: Hit, _direction: Vector3) -> void:
	var damage := (owner as Character).damage_of(hit.snapshot) if owner is Character else hit.snapshot.number(Skill.DAMAGE)
	if damage <= 0.0: # it only pushes
		return
	if not (is_instance_valid(_hits) and _hits.fresh): # nothing to add to: it frees itself
		_hits = _make(hit_color)
	if big_ones and (hit.feedback.big_number or hit.is_critical):
		_hits.stand_out(BIG, BIG_SIZE)
	_hits.show_amount(damage, global_position)


func _on_healed(amount: float) -> void:
	if not (is_instance_valid(_healing) and _healing.fresh):
		_healing = _make(HEALING)
	_healing.show_amount(amount, global_position, "+")


# In the world beside the Character: it plays on after an Enemy is gone.
func _make(color: Color) -> FloatingNumber:
	var number: FloatingNumber = NUMBER.instantiate()
	number.modulate = color
	owner.add_sibling(number)
	return number
