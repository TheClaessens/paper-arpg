class_name MenuTap
extends RefCounted
## Buttons in a scrollable menu also see releases at the end of a drag.
## Follow Godot's primary pointer (mouse or emulated touch) in viewport coordinates,
## before GUI dispatch. Once cancelled, returning to the origin never restores a tap.

var _start := Vector2.INF
var _cancelled := false


func cancel() -> void:
	_start = Vector2.INF
	_cancelled = true


func allows() -> bool:
	return not _cancelled and not Console.is_open()


func track(event: InputEvent, slop: float) -> void:
	if Console.is_open():
		cancel()
		return
	var mouse := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if mouse and mouse.button_index == MOUSE_BUTTON_LEFT:
		if mouse.pressed:
			_start = Vector2.INF if mouse.canceled else mouse.position
			_cancelled = mouse.canceled
		else:
			_cancelled = mouse.canceled or _start.distance_to(mouse.position) > slop
			_start = Vector2.INF
	elif motion and motion.button_mask & MOUSE_BUTTON_MASK_LEFT and _start.distance_to(motion.position) > slop:
		cancel()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).canceled:
		cancel()
	elif event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		# A fresh keyboard or controller action can proceed. Invalidate any outstanding mouse release.
		_start = Vector2.INF
		_cancelled = false
