class_name SkillPicture
extends TextureRect
## The picture on the button of a Skill or a Node: its icon, cut to the button's shape and coloured for the
## state it is in (.scratch/skill-pictures/spec.md). The shader its scene carries does both.

enum Look {
	FULL, ## In its own colours: a Skill that is ready, an available or invested Node.
	FADED, ## Its colours half drained: a locked Node.
	PRINTED, ## A dark print in one colour: a Skill On cooldown.
}

## How far FADED drains the colours.
const FADE := 0.45

## Use the diamond cut for other screens that still call for it.
@export var diamond := false:
	set(value):
		diamond = value
		set_instance_shader_parameter(&"diamond", value)

var look := Look.FULL:
	set(value):
		look = value
		set_instance_shader_parameter(&"fade", FADE if value == Look.FADED else 0.0)
		set_instance_shader_parameter(&"printed", 1.0 if value == Look.PRINTED else 0.0)
## The share of a PRINTED picture, clockwise from 12 o'clock, that has its colours back.
var wedge := 0.0:
	set(value):
		if value != wedge:
			wedge = value
			set_instance_shader_parameter(&"wedge", value)
