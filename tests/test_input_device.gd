extends GutTest
## The device in use: a controller button or a stick past half way means a controller; a touch
## or a click means touch; a key press, a wheel tick and a small stick drift change nothing.

var _device: InputDevice


func before_each() -> void:
	await wait_process_frames(1) # or what the test file before this one leaves behind takes the input
	_device = InputDevice.new()
	add_child_autofree(_device)
	watch_signals(_device)


func _push(event: InputEvent) -> void:
	get_viewport().push_input(event, true)


func _button() -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = true
	return event


func _stick(value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	return event


func _touch() -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.position = Vector2(100, 100)
	event.pressed = true
	return event


func test_it_starts_on_touch() -> void:
	assert_eq(_device.device, InputDevice.Device.TOUCH)


func test_a_controller_button_means_a_controller() -> void:
	_push(_button())
	assert_eq(_device.device, InputDevice.Device.CONTROLLER)
	assert_signal_emitted_with_parameters(_device, "changed", [InputDevice.Device.CONTROLLER])


func test_a_stick_past_half_way_means_a_controller() -> void:
	_push(_stick(-0.6))
	assert_eq(_device.device, InputDevice.Device.CONTROLLER)


func test_a_small_stick_drift_changes_nothing() -> void:
	_push(_stick(0.3))
	assert_eq(_device.device, InputDevice.Device.TOUCH)
	assert_signal_not_emitted(_device, "changed")


func test_a_touch_means_touch() -> void:
	_push(_button())
	_push(_touch())
	assert_eq(_device.device, InputDevice.Device.TOUCH)
	assert_signal_emit_count(_device, "changed", 2)


func test_a_click_means_touch() -> void:
	_push(_button())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_push(click)
	assert_eq(_device.device, InputDevice.Device.TOUCH)


func test_a_key_press_changes_nothing() -> void:
	_push(_button())
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	_push(key)
	assert_eq(_device.device, InputDevice.Device.CONTROLLER)


func test_a_mouse_wheel_tick_changes_nothing() -> void:
	_push(_button())
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	_push(wheel)
	assert_eq(_device.device, InputDevice.Device.CONTROLLER)


func test_the_same_device_again_emits_nothing() -> void:
	_push(_button())
	_push(_stick(1.0))
	assert_signal_emit_count(_device, "changed", 1)
