class_name HealthBar
extends MeshInstance3D
## An Enemy's or an Ally's Health bar (see GLOSSARY.md): the small strip over its Standee, filled by its
## Health's share of the maximum. It shows only while Health is below its maximum. The
## Character connects its Health's `changed` to show_health().
## When Health drops, the lost chunk shows for a moment before it drops too; under a quarter of
## the maximum, the fill blinks. The shader draws both (health_bar.gdshader).
## The quad is 44×10 viewport units on screen, the shader's `size`: the camera shows 6 world units
## over the viewport's 648, so 0.407×0.093 in the world. Change the camera's size, change the quad.

## How long the lost chunk shows, in seconds.
const LOST_TIME := 0.4
## Under this share of the maximum, the fill blinks.
const LOW := 0.25

## The colour of its fill. An Enemy's is red.
@export var fill := Color(0.875, 0.282, 0.22)
## Whether a chunk of Health just lost shows. Not for one whose Health drops all the time.
@export var shows_lost := true

## How full the bar is: current Health over the maximum, 0 to 1.
var fraction := 1.0:
	set(value):
		fraction = value
		set_instance_shader_parameter(&"fraction", value)
		set_instance_shader_parameter(&"low", value < LOW)
## Where the lost chunk ends: the Health before the latest drops, until LOST_TIME after the last.
var lost := 1.0:
	set(value):
		lost = value
		set_instance_shader_parameter(&"lost", value)

var _lost_left := 0.0 # how long the lost chunk still shows


func _ready() -> void:
	set_instance_shader_parameter(&"fill_color", fill)


## Shows `current` of `max_health`, or hides the bar at the maximum.
func show_health(current: float, max_health: float) -> void:
	var dropped := current / max_health < fraction
	fraction = current / max_health
	if dropped and shows_lost:
		_lost_left = LOST_TIME # the chunk keeps the Health from before the first drop
	else:
		lost = fraction
	visible = current < max_health


func _process(delta: float) -> void:
	if _lost_left <= 0.0:
		return
	_lost_left -= delta
	if _lost_left <= 0.0:
		lost = fraction
