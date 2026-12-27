class_name Preview
extends Control
## An automatic silent film. A Learn card owns its tap. In Skills and the Skill page
## the film accepts a tap of its own to pause it without losing the position.

signal pause_changed(paused: bool)

const TAP_SLOP := 8.0

var tappable := false:
	set(value):
		tappable = value
		if is_node_ready():
			_show_toggle()

var _film: VideoStream
var _selection_id := 0
var _failed := false
var _advanced := false
var _press_at := Vector2.INF
var _tap := false

@onready var _toggle: Button = %Toggle
@onready var _window: Control = %Window
@onready var _player: VideoStreamPlayer = %Player


func _ready() -> void:
	_window.resized.connect(_cover)
	Console.closed.connect(_cancel_tap)
	_show_toggle()
	_toggle.gui_input.connect(_start_tap)
	_toggle.pressed.connect(_finish_tap)
	_toggle.draw.connect(_draw_play)
	set_process(false)
	set_process_input(false)


func is_paused() -> bool:
	return _player.paused


func toggle_pause() -> void:
	if is_visible_in_tree() and _player.stream and tappable and not Console.is_open():
		_set_paused(not _player.paused)


func _set_paused(paused: bool) -> void:
	if _player.paused != paused:
		_player.paused = paused
		_toggle.queue_redraw()
		pause_changed.emit(paused)


func _show_toggle() -> void:
	_toggle.visible = tappable
	mouse_filter = MOUSE_FILTER_PASS if tappable else MOUSE_FILTER_IGNORE
	if not tappable:
		_cancel_tap()


func _start_tap(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse and mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed and not mouse.canceled and not Console.is_open():
		_press_at = _toggle.get_global_transform_with_canvas() * mouse.position
		_tap = false
		set_process_input(true)


func _input(event: InputEvent) -> void:
	if Console.is_open() or _press_at == Vector2.INF:
		_cancel_tap()
		return
	var mouse := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if mouse and mouse.button_index == MOUSE_BUTTON_LEFT:
		var at := mouse.position
		_tap = not mouse.pressed and not mouse.canceled and at.x >= 0.0 and at.y >= 0.0 and at.distance_to(_press_at) <= TAP_SLOP
		_press_at = Vector2.INF
		set_process_input(false)
	elif motion and motion.position.distance_to(_press_at) > TAP_SLOP:
		_cancel_tap()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.is_canceled():
			_cancel_tap()


func _finish_tap() -> void:
	var tapped := _tap
	_cancel_tap()
	if tapped:
		toggle_pause()


func _cancel_tap() -> void:
	_press_at = Vector2.INF
	_tap = false
	set_process_input(false)


func _draw_play() -> void:
	if _player.paused:
		var c := _toggle.size * 0.5
		var cream := _toggle.get_theme_color(&"post_cream", &"Sticker")
		_toggle.draw_circle(c, 27, _toggle.get_theme_color(&"post_dark", &"Sticker"), true, -1, true)
		_toggle.draw_circle(c, 27, cream, false, 2, true)
		var triangle := PackedVector2Array([c + Vector2(-7, -13), c + Vector2(13, 0), c + Vector2(-7, 13)])
		_toggle.draw_colored_polygon(triangle, cream)


## A new Skill or Node starts its film over, even if it shares a recording with the previous one.
## Redrawing the same selection leaves its position and pause alone.
func show_film(film: VideoStream, rank: String, selection: Object = null) -> void:
	(%Rank/Margin/Text as Label).text = rank
	(%Rank as Control).visible = rank != ""
	var selection_id := selection.get_instance_id() if is_instance_valid(selection) else 0
	if film != _film or selection_id != _selection_id:
		_let_go()
		_film = film
		_selection_id = selection_id
		_failed = false
	visible = _film != null and not _failed
	_play_in_view()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_play_in_view()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_cancel_tap()


func _exit_tree() -> void:
	_let_go()


## Plays the film again from its end. VideoStreamPlayer.loop isn't enough: some films that Godot wrote itself
## (tools/film_previews.sh) never say they are over, and stand still on their last picture.
func _process(_delta: float) -> void:
	if _press_at != Vector2.INF and Console.is_open():
		_cancel_tap()
	if _player.paused:
		return
	var length := _player.get_stream_length()
	var position_in_film := _player.stream_position
	if position_in_film > 0.0:
		_advanced = true
	if not _player.is_playing() or (length > 0.0 and position_in_film >= length):
		if not _advanced:
			_fail()
			return
		_player.stop()
		_start()


func _play_in_view() -> void:
	if not is_visible_in_tree():
		_let_go()
	elif _film and not _failed and not _player.stream:
		_player.stream = _film
		if _player.get_video_texture():
			_start()
			_cover()
		else:
			_fail()


func _start() -> void:
	_advanced = false
	_player.play()
	if _player.is_playing():
		set_process(true)
	else:
		_fail()


func _fail() -> void:
	_failed = true
	hide()
	_let_go()


func _let_go() -> void:
	_cancel_tap()
	set_process(false)
	_set_paused(false)
	_player.stop()
	_player.stream = null


## Sizes the film to cover the window, centred on it. The window is laid out after the film starts, so its
## `resized` calls this too.
func _cover() -> void:
	var picture := _player.get_video_texture()
	if not picture or picture.get_width() == 0:
		return
	var film := picture.get_size()
	_player.size = film * maxf(_window.size.x / film.x, _window.size.y / film.y)
	_player.position = (_window.size - _player.size) / 2.0
