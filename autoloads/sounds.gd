class_name GameSounds
extends Node
## Plays the game's Sounds (see GLOSSARY.md). A Sound is a file in sounds/: an AudioStreamRandomizer,
## which holds its takes, never plays one take twice in a row, and shifts its pitch and loudness a little.
## Whoever has a moment to sound exports the Sound for it and hands it to play(). A Sound is heard as
## loud wherever it happens: the camera follows the player, so what happens is always near.

## `sound` started playing.
signal played(sound: AudioStream)

## The audio bus every Sound plays on (default_bus_layout.tres).
const BUS := &"Sounds"
## Most copies of one Sound at once: one more ends the oldest.
const MOST_AT_ONCE := 4
## A Sound that started less than this many physics frames ago isn't started again: ten Enemies dying
## at once would only be louder, not more.
const APART := 3

var _players: Dictionary[AudioStream, AudioStreamPlayer] = {} # one for each Sound played so far
var _started: Dictionary[AudioStream, int] = {} # the physics frame each last started in


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS # a Sound plays out when the game pauses
	Settings.changed.connect(_on_setting_changed)
	set_volume(BUS, Settings.get_value(&"volume") as float)


## Plays `sound` once, or nothing for null: a moment without a Sound.
func play(sound: AudioStream) -> void:
	if sound == null:
		return
	var frame := Engine.get_physics_frames()
	if sound in _started and frame - _started[sound] < APART:
		return
	_started[sound] = frame
	if sound not in _players:
		_players[sound] = _player_for(sound)
	_players[sound].play()
	played.emit(sound)


## End a warning when the action it announces is cancelled.
func stop(sound: AudioStream) -> void:
	if sound in _players:
		_players[sound].stop()


func _player_for(sound: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.bus = BUS
	player.max_polyphony = MOST_AT_ONCE
	add_child(player)
	return player


func _on_setting_changed(key: StringName, value: Variant) -> void:
	if key == &"volume":
		set_volume(BUS, value as float)


## Sets how loud the bus `of` is, in percent; anything outside 0 to 100 counts as the nearest of the two.
static func set_volume(of: StringName, percent: float) -> void:
	var bus := AudioServer.get_bus_index(of)
	AudioServer.set_bus_volume_linear(bus, clampf(percent / 100.0, 0.0, 1.0))
	AudioServer.set_bus_mute(bus, percent <= 0.0)
