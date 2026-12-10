class_name CryRing
extends Node3D
## What War cry shows: a ring in its Skill colour spreading from its Character as it cries, then a
## thin ring under the Character's feet for as long as the Character holds the Timed Modifier the
## cry gave, blinking in its last BLINK_TIME seconds. Not a Burst: it lands nothing. Drawn with the
## swing's shader. A child of its War cry, so it stands where the Character stands, goes with the
## Character and stays through a Level change. Frees itself once the Modifier is gone. Pausable in
## its scene, not inherited: a dead player's Skills stop, and the ring must still see death end the cry.

## How long the spread takes, in seconds.
const SPREAD_TIME := 0.35
## The spread's radius as it starts and as it ends, in world units.
const SPREAD_FROM := 0.3
const SPREAD_RADIUS := 3.5
## How strong the spread shows as it starts; it fades to nothing.
const SPREAD_ALPHA := 0.7
## The radius of the ring under the feet, in world units.
const HELD_RADIUS := 0.9
## How strong the ring under the feet shows.
const HELD_ALPHA := 0.5
## In its last seconds the ring under the feet blinks.
const BLINK_TIME := 1.5
## How many times a second it blinks.
const BLINKS := 4.0
## The share of each blink it is hidden for.
const BLINK_OFF := 0.4

var _character: Character
var _modifier: Modifier

@onready var _spread: MeshInstance3D = $Spread
@onready var _held: MeshInstance3D = $Held


## Shows the cry of `character`, which now holds `modifier`, in `colour`: the Skill's colour.
func play(character: Character, modifier: Modifier, colour: Color) -> void:
	_character = character
	_modifier = modifier
	position = Vector3.UP * 0.04 # just above the ground, as a Burst is
	_held.scale = Vector3.ONE * HELD_RADIUS # the plane is 2×2, so its rim is the scale
	var spread_material := _spread.material_override as ShaderMaterial
	for material: ShaderMaterial in [spread_material, _held.material_override]:
		material.set_shader_parameter(&"color", colour)
	var tween := create_tween().set_parallel()
	tween.tween_property(_spread, ^"scale", Vector3.ONE * SPREAD_RADIUS, SPREAD_TIME).from(Vector3.ONE * SPREAD_FROM) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_method(func(alpha: float) -> void: spread_material.set_shader_parameter(&"alpha", alpha), SPREAD_ALPHA, 0.0, SPREAD_TIME)


func _process(_delta: float) -> void:
	var left := _character.time_left(_modifier)
	if left <= 0.0:
		queue_free()
		return
	var shown := left > BLINK_TIME or fmod(left * BLINKS, 1.0) > BLINK_OFF
	(_held.material_override as ShaderMaterial).set_shader_parameter(&"alpha", HELD_ALPHA if shown else 0.0)
