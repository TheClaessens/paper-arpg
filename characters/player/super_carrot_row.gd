class_name SuperCarrotRow
extends Node3D
## The Super carrots over the player's Standee: one print for each the Character can hold, side by side
## on the screen, golden for each it holds and dark for the rest. One just gained pops. The Player
## says how many and whether it shows (see Player._show_super_carrots()).

## From one print to the next, as a share of a print's width.
const APART := 0.86
## How long one just gained takes to pop, in seconds, and how much bigger it starts.
const POP_TIME := 0.25
const POP_SCALE := 1.6

@export var full: Texture2D
@export var empty: Texture2D
## How wide a print is, in world units.
@export var width := 0.36

var _held := 0
var _prints: Array[Sprite3D] = []


## Shows `held` golden prints out of `most`.
func show_held(held: int, most: int) -> void:
	while _prints.size() < most:
		_prints.append(_add_print())
	for i in _prints.size():
		var print := _prints[i]
		print.visible = i < most
		print.texture = full if i < held else empty
		print.pixel_size = width / print.texture.get_width()
		# In pixels of its print, so the row stays level on the screen whichever way the camera looks.
		print.offset.x = (i - (most - 1) / 2.0) * APART * print.texture.get_width()
		if i >= _held and i < held:
			_pop(print)
	_held = held


func _add_print() -> Sprite3D:
	var print := Sprite3D.new()
	print.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	print.no_depth_test = true # over whoever stands in front
	print.render_priority = 1
	print.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	print.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(print)
	return print


func _pop(print: Sprite3D) -> void:
	var tween := print.create_tween()
	tween.tween_property(print, ^"pixel_size", print.pixel_size, POP_TIME).from(print.pixel_size * POP_SCALE)
