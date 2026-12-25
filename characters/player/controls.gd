class_name Controls
extends Node
## The player's Controls (see GLOSSARY.md): reads the keys and mouse, a controller and touch.
## The Player asks it where the player walks and aims, each physics frame and when a Skill is
## activated, and connects its signals to the Skill bar. The `activate_skill_slot_1` to `_5`
## actions press and let go of the Skill slots; it knows the slots only by number.

## The player pressed the binding of `slot`, `on_controller` if it is a controller's button.
signal slot_pressed(slot: int, on_controller: bool)
## The player let go of the binding of `slot`.
signal slot_released(slot: int)
## The player pressed the controller's button that cancels an aim.
signal aim_cancelled
## The player pressed what picks up a Drop.
signal pick_up_pressed

## The input action that presses each Skill slot, the main slot first.
const SLOT_ACTIONS: Array[StringName] = [
	&"activate_skill_slot_1", &"activate_skill_slot_2", &"activate_skill_slot_3", &"activate_skill_slot_4", &"activate_skill_slot_5",
]

var _cursor := Vector2.ZERO # mouse position in this viewport
var _mouse_leads := false
var _picking_up := false # its key or trigger is down: a trigger reports each step of its way


# It hears nothing while the game is paused, such as the release of the press that picked up a legendary
# piece.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_picking_up = Input.is_action_pressed(&"pick_up")


# _input, not _unhandled_input: the full-screen PixelatedView would claim mouse motion as GUI
# input first. The mouse leads Facing once it moves; the keys only walk. A gamepad stick or a
# touch takes Facing back from the mouse. A touch also moves the emulated mouse, which mustn't
# count as the mouse.
func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and motion.device != InputEvent.DEVICE_ID_EMULATION:
		_cursor = motion.position
		_mouse_leads = true
	elif event is InputEventScreenTouch:
		_mouse_leads = false
	elif event is InputEventJoypadMotion:
		var stick := event as InputEventJoypadMotion
		if stick.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y] and absf(stick.axis_value) > 0.2:
			_mouse_leads = false


func _unhandled_input(event: InputEvent) -> void:
	var slot := slot_for(event, true)
	if slot != SkillBar.NONE:
		slot_pressed.emit(slot, event is InputEventJoypadButton)
	slot = slot_for(event, false)
	if slot != SkillBar.NONE:
		slot_released.emit(slot)
	if event.is_action_pressed(&"cancel_aim"):
		aim_cancelled.emit()
	if event.is_action(&"pick_up"):
		var down := event.is_action_pressed(&"pick_up", true)
		if down and not _picking_up:
			pick_up_pressed.emit()
		_picking_up = down


## Which Skill slot `event` presses (or, with `pressed` false, lets go of): 0 for the main slot,
## 1 to 4 for the small ones, or SkillBar.NONE. Godot also turns every touch into a left click,
## which would press the main slot wherever a thumb lands, so those emulated clicks don't count.
static func slot_for(event: InputEvent, pressed: bool) -> int:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return SkillBar.NONE
	for slot in SLOT_ACTIONS.size():
		var action := SLOT_ACTIONS[slot]
		if event.is_action_pressed(action) if pressed else event.is_action_released(action):
			return slot
	return SkillBar.NONE


## Where the left stick or the keys walk, as a unit direction on the ground, or zero.
func move_direction() -> Vector3:
	return _stick_direction(&"move_left", &"move_right", &"move_up", &"move_down")


## Where the right stick aims, as a unit direction on the ground, or zero while it rests.
func aim_direction() -> Vector3:
	return _stick_direction(&"aim_left", &"aim_right", &"aim_up", &"aim_down")


## How the sticks aim a Skill whose button is held: right and down on the screen, 1 long when pushed all
## the way. The right stick's push, or the left's (or the keys') while the right one rests.
func aim_push() -> Vector2:
	var right := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
	return right if not right.is_zero_approx() else Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


## Whether the mouse leads Facing: it has moved since the last stick push or touch.
func leads_with_mouse() -> bool:
	return _mouse_leads


## The spot on the ground under the mouse cursor, at `height`, or null.
func cursor_on_ground(height: float) -> Variant:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var ground := Plane(Vector3.UP, height)
	return ground.intersects_ray(camera.project_ray_origin(_cursor), camera.project_ray_normal(_cursor))


## Screen right and screen down on the ground, in that order: the camera's right and back axes,
## flattened. Flattening each axis before mixing them keeps diagonals at 45° on the ground.
## With no camera (a test without one), the world's own right and back.
func ground_axes() -> Array[Vector3]:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return [Vector3.RIGHT, Vector3.BACK]
	return axes_of(camera)


## A camera's right and back axes flattened onto the ground, in that order: what the maps read too.
static func axes_of(camera: Camera3D) -> Array[Vector3]:
	var view := camera.global_basis
	return [Vector3(view.x.x, 0.0, view.x.z).normalized(), Vector3(view.z.x, 0.0, view.z.z).normalized()]


## A stick's pushed direction as a unit vector on the ground, or zero inside the deadzone.
## Direction only: any push past the deadzone counts in full, so the vector is normalised.
func _stick_direction(to_left: StringName, to_right: StringName, to_up: StringName, to_down: StringName) -> Vector3:
	# Deadzone comes from the actions in the Input Map (0.2).
	var input := Input.get_vector(to_left, to_right, to_up, to_down)
	var axes := ground_axes()
	return (axes[0] * input.x + axes[1] * input.y).normalized()
