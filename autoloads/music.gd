class_name GameMusic
extends Node
## Plays the Music and the Air of a place (see GLOSSARY.md), each a file in music/ that loops. Whoever
## knows the place says what plays there; the same one asked for again just plays on, so the Music doesn't
## start over from Level to Level.

## The audio bus both play on (default_bus_layout.tres).
const BUS := &"Music"
## How long one takes to give way to the next, in seconds, and how quiet it fades from and to.
const FADE := 1.2
const SILENT_DB := -50.0

## What plays now, or null.
var music: AudioStream
var air: AudioStream

var _players: Dictionary[AudioStream, AudioStreamPlayer] = {} # what plays or fades out
var _fades: Dictionary[AudioStream, Tween] = {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS # it plays on when the game pauses
	Settings.changed.connect(_on_setting_changed)
	GameSounds.set_volume(BUS, Settings.get_value(&"music_volume") as float)


## Changes to `new_music` and `new_air`; null for none.
func play(new_music: AudioStream, new_air: AudioStream = null) -> void:
	for old: AudioStream in [music, air]:
		if old and old != new_music and old != new_air:
			_fade(old, SILENT_DB)
	music = new_music
	air = new_air
	for new: AudioStream in [music, air]:
		if new:
			_fade(new, 0.0)


func _fade(stream: AudioStream, to: float) -> void:
	if stream not in _players:
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = BUS
		player.volume_db = SILENT_DB
		add_child(player)
		player.play()
		_players[stream] = player
	if stream in _fades:
		_fades[stream].kill()
	var tween := create_tween().set_ignore_time_scale() # a hitstop doesn't hold it
	_fades[stream] = tween
	# In quickly and out slowly, so the two overlap without a dip.
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if to == 0.0 else Tween.EASE_IN)
	tween.tween_property(_players[stream], ^"volume_db", to, FADE)
	if to == SILENT_DB:
		tween.tween_callback(_stop.bind(stream))


func _stop(stream: AudioStream) -> void:
	_players[stream].queue_free()
	_players.erase(stream)
	_fades.erase(stream)


func _on_setting_changed(key: StringName, value: Variant) -> void:
	if key == &"music_volume":
		GameSounds.set_volume(BUS, value as float)
