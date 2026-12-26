class_name Preview
extends Control
## A Preview (see GLOSSARY.md) at the top of a Node's panel on the Skill page, or of a Skill's card on the
## Learn screen: it starts by itself, loops
## and is silent. It takes the height the panel's words leave it, with the Node's Rank on its corner. The film
## covers that: what doesn't fit falls off its edges, and it is never squeezed.
## Only a Preview in view plays: out of view its film is let go, and it costs nothing.

var _film: VideoStream # what it shows, or null

@onready var _window: Control = %Window
@onready var _player: VideoStreamPlayer = %Player


func _ready() -> void:
	_window.resized.connect(_cover)


## Shows `film` from its start with `rank` on its corner, if any, or hides for null. The film it already shows plays
## on.
func show_film(film: VideoStream, rank: String) -> void:
	(%Rank/Margin/Text as Label).text = rank
	(%Rank as Control).visible = rank != ""
	if film != _film:
		_let_go()
	_film = film
	visible = film != null
	_play_in_view()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		_play_in_view()


## Plays the film again from its end. VideoStreamPlayer.loop isn't enough: some films that Godot wrote itself
## (tools/film_previews.sh) never say they are over, and stand still on their last picture.
func _process(_delta: float) -> void:
	if _player.stream and (not _player.is_playing() or _player.stream_position >= _player.get_stream_length()):
		_player.stop()
		_player.play()


func _play_in_view() -> void:
	if not is_visible_in_tree():
		_let_go()
	elif not _player.stream:
		_player.stream = _film
		_player.play()
		_cover()


func _let_go() -> void:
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
