class_name CryRing
extends Node3D
## What War cry shows: a ring in its Skill colour spreading from its Character as it cries, then a
## thin ring under the Character's feet for as long as the Character holds the Timed Modifier the
## cry gave, blinking in its last BLINK_TIME seconds. Not a Burst: it lands nothing. Drawn with the
## swing's shader. Frees itself once the Modifier is gone or the Character is.

## How long the spread takes and how far it reaches, in world units.
const SPREAD_TIME := 0.35
const SPREAD_RADIUS := 3.5
## The ring under the feet: its radius and how strong it shows.
const HELD_RADIUS := 0.9
const HELD_ALPHA := 0.5
## In its last seconds the held ring blinks, this many times a second.
const BLINK_TIME := 1.5
const BLINKS := 4.0

var _character: Character
var _modifier: Modifier

@onready var _spread: MeshInstance3D = $Spread
@onready var _held: MeshInstance3D = $Held


## Shows the cry of `character`, which now holds `modifier`.
func play(character: Character, modifier: Modifier) -> void:
	_character = character
	_modifier = modifier
	_follow()
	_held.scale = Vector3.ONE * HELD_RADIUS # the plane is 2×2, so its rim is the scale
	var spread_material := _spread.material_override as ShaderMaterial
	var tween := create_tween().set_parallel()
	tween.tween_property(_spread, ^"scale", Vector3.ONE * SPREAD_RADIUS, SPREAD_TIME).from(Vector3.ONE * 0.3) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_method(func(alpha: float) -> void: spread_material.set_shader_parameter(&"alpha", alpha), 0.7, 0.0, SPREAD_TIME)


func _process(_delta: float) -> void:
	if not is_instance_valid(_character) or _modifier not in _character.timed:
		queue_free()
		return
	_follow()
	var left := _character.timed[_modifier]
	var blink_on := left > BLINK_TIME or fmod(left * BLINKS, 1.0) > 0.4
	(_held.material_override as ShaderMaterial).set_shader_parameter(&"alpha", HELD_ALPHA if blink_on else 0.0)


func _follow() -> void:
	global_position = _character.global_position + Vector3.UP * 0.04 # just above the ground, as a Burst is
