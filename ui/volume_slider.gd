class_name VolumeSlider
extends HSlider
## Sets one of the volume Settings, in steps of a tenth, and remembers it. Left and right move it while it
## has the focus.

## The Setting it sets.
@export var setting: StringName
## A Sound to hear the new volume by, or null where what it sets is always heard.
@export var sample: AudioStream


func _ready() -> void:
	value = Settings.get_value(setting)
	value_changed.connect(_on_value_changed)
	Settings.changed.connect(_on_setting_changed)


# The Console can change it too.
func _on_setting_changed(key: StringName, now: Variant) -> void:
	if key == setting:
		set_value_no_signal(now as float)


func _on_value_changed(now: float) -> void:
	Settings.set_value(setting, now)
	Settings.save(setting)
	Sounds.play(sample)


func _draw() -> void:
	if has_focus(true): # Godot draws no focus on a slider
		draw_style_box(get_theme_stylebox(&"focus"), Rect2(Vector2.ZERO, size))
