class_name ButtonBadge
extends PanelContainer
## A Button badge (see GLOSSARY.md): the controller button that fires `action`, read from the
## input map, never written in a scene, so it follows the bindings in project.godot.

## The input map action whose controller button the badge names.
@export var action: StringName

## What a badge reads for each controller button; one not listed reads "?".
const NAMES: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "BACK", JOY_BUTTON_START: "START",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
}


func _ready() -> void:
	(%Name as Label).text = button_name(action)


## The name of the first controller button bound to `action`, or "" with none.
static func button_name(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var button := event as InputEventJoypadButton
		if button:
			return NAMES.get(button.button_index, "?")
	return ""
