class_name InputDevice
extends Node
## The device in use (see GLOSSARY.md): a controller or touch, from the last input that says
## which. A controller button, or a stick or trigger pushed past half way, means a controller; a
## touch or a mouse click means touch, so keyboard and mouse play counts as touch. A key press
## and a mouse wheel tick change nothing. Screens that show Button badges or Controller hints
## follow `changed`.

enum Device { TOUCH, CONTROLLER }

## How far a stick or trigger is pushed before it counts: past half way, so drift doesn't.
const STICK_PUSH := 0.5

## Emitted when the device in use changes, with the new one.
signal changed(device: Device)

## The device in use. Touch until a controller is used.
var device := Device.TOUCH


func _input(event: InputEvent) -> void:
	if (event is InputEventJoypadButton and event.is_pressed()) \
			or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > STICK_PUSH):
		_use(Device.CONTROLLER)
	elif (event is InputEventScreenTouch or (event is InputEventMouseButton
			and (event as InputEventMouseButton).button_index <= MOUSE_BUTTON_MIDDLE)) and event.is_pressed():
		_use(Device.TOUCH)


func _use(new_device: Device) -> void:
	if new_device != device:
		device = new_device
		changed.emit(device)
