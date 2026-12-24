class_name GameMenuSounds
extends Node
## The Sounds every menu shares, so that a new menu has them without doing anything: a button pressed, and
## the focus moving to another item. A button whose press has a Sound of its own, such as Back, is in the
## group OWN_SOUND and gets none here. The Console's buttons are silent.

const OWN_SOUND := &"own_sound"
const MOVES: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]

@export var press_sound: AudioStream
@export var focus_sound: AudioStream

var _moved_in := -1 # the frame a key or the controller last moved the focus in


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button and not Console.is_ancestor_of(button) and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed.bind(button))


func _on_pressed(button: BaseButton) -> void:
	if not button.is_in_group(OWN_SOUND):
		Sounds.play(press_sound)


# The focus also moves when a screen opens or a finger lands: only a press that moves it sounds.
func _input(event: InputEvent) -> void:
	for move in MOVES:
		if event.is_action_pressed(move, true):
			_moved_in = Engine.get_process_frames()


func _on_focus_changed(_to: Control) -> void:
	if _moved_in == Engine.get_process_frames():
		Sounds.play(focus_sound)
