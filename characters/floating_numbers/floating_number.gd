class_name FloatingNumber
extends Label3D
## One floating number (see GLOSSARY.md): it pops up at once, rises a little and shrinks away, and
## frees itself. While it is still `fresh`, more can be added to it (see show_amount()). It runs through
## the hitstop. It never lies over another one: it takes the nearest free place to where it belongs.

## The group every one in the world is in.
const GROUP := &"floating_numbers"
## How long after it popped up more can still be added, in seconds.
const FRESH_TIME := 0.3
## How long it takes to pop up to its full size, stays there, and takes to shrink away, in seconds.
const POP_TIME := 0.14
const STAY_TIME := 0.3
const SHRINK_TIME := 0.18
## How far it rises from where it pops up to where it rests, in world units.
const RISE := 0.35
## How much bigger than its size it gets for an instant as it pops up.
const OVERSHOOT := 1.2
## Where it may rest, nearest first, in its own widths to the side and heights up.
const PLACES: Array[Vector2] = [
	Vector2(0, 0), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1),
	Vector2(0, 2), Vector2(1, 2), Vector2(-1, 2), Vector2(2, 0), Vector2(-2, 0), Vector2(0, 3),
]

## Whether more can still be added to it.
var fresh := false

var _amount := 0.0
var _rest := Vector3.ZERO # where it rests, in the world
var _drawn := Vector2.ZERO # its size with its outline, in the font's pixels: show_amount() measures it
var _seen_rect := Rect2() # its rectangle on the screen where it rests, in the view `_seen_in`
var _seen_in := [] # see _view_of(); empty when it shows or rests anew, so its rectangle isn't known yet
var _play: Tween


func _init() -> void:
	add_to_group(GROUP)


## Pops up at `at` in the world, for `more` on top of what it already shows, with `sign_text` before
## it. Called again, it plays from the start.
func show_amount(more: float, at: Vector3, sign_text := "") -> void:
	_amount += more
	text = sign_text + str(maxi(roundi(_amount), 1)) # less than half a point is still something
	# Worked out from the font, as a Label3D knows its size a frame late.
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_drawn = Vector2(width + outline_size, font.get_ascent(font_size))
	var camera := get_viewport().get_camera_3d()
	_rest = _free_place(at, camera) if camera else at
	_seen_in = []
	var up := camera.global_basis.y if camera else Vector3.UP
	if _play:
		_play.kill()
	fresh = true
	_play = create_tween().set_ignore_time_scale().set_parallel() # through the hitstop
	_play.tween_property(self, ^"global_position", _rest, POP_TIME + STAY_TIME).from(_rest - up * RISE) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_play.tween_property(self, ^"scale", Vector3.ONE * OVERSHOOT, POP_TIME / 2.0).from(Vector3.ONE * 0.4)
	_play.tween_property(self, ^"scale", Vector3.ONE, POP_TIME / 2.0).set_delay(POP_TIME / 2.0)
	_play.tween_property(self, ^"fresh", false, 0.0).set_delay(FRESH_TIME)
	_play.tween_property(self, ^"scale", Vector3.ONE * 0.01, SHRINK_TIME).set_delay(POP_TIME + STAY_TIME) \
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_play.chain().tween_callback(queue_free)


## Turns `color` and `size` times as big, once: call it before show_amount().
func stand_out(color: Color, size: float) -> void:
	if modulate != color:
		modulate = color
		pixel_size *= size


## Its rectangle on the screen where it rests at `at`, in the viewport's pixels.
func screen_rect(at: Vector3, camera: Camera3D) -> Rect2:
	var middle := camera.unproject_position(at)
	var pixels := camera.unproject_position(at + camera.global_basis.x).distance_to(middle) # to a world unit
	var size := _size() * pixels
	return Rect2(middle - size / 2.0, size)


# In world units, with its outline.
func _size() -> Vector2:
	return _drawn * pixel_size


# All that decides where on the screen a spot in the world shows, and whether it is behind the camera: in an
# equal view every spot is on the same pixel.
static func _view_of(camera: Camera3D) -> Array:
	return [camera.global_transform, camera.get_camera_transform(), camera.get_camera_projection(),
			camera.get_viewport().get_visible_rect().size]


# Its rectangle on the screen where it rests, worked out once for a `view`: a Hit on a crowd places all its
# numbers in the same one, and each asks all the others. Behind the camera it touches no other.
func _resting_rect(camera: Camera3D, view: Array) -> Rect2:
	if _seen_in != view:
		_seen_in = view
		_seen_rect = Rect2(Vector2.INF, Vector2.ZERO) if camera.is_position_behind(_rest) \
				else screen_rect(_rest, camera)
	return _seen_rect


## The first of PLACES around `at` where it lies over no other, or `at` itself if none is free. Behind the
## camera nothing has a place on the screen.
func _free_place(at: Vector3, camera: Camera3D) -> Vector3:
	if camera.is_position_behind(at):
		return at
	var view := _view_of(camera)
	var taken: Array[Rect2] = []
	for other: FloatingNumber in get_tree().get_nodes_in_group(GROUP):
		if other != self and not other.is_queued_for_deletion():
			taken.append(other._resting_rect(camera, view))
	var size := _size()
	for place in PLACES:
		var spot := at + camera.global_basis.x * place.x * size.x + camera.global_basis.y * place.y * size.y
		var rect := screen_rect(spot, camera)
		if not taken.any(func(other: Rect2) -> bool: return other.intersects(rect)):
			return spot
	return at
