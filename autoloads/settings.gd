class_name GameSettings
extends Node
## Runtime settings: the single source of truth for values a developer or player may change.
## Every setting is declared once in DEFINITIONS; the console and a future settings HUD
## both read that list, so adding a setting there is all it takes to expose it.
## Values reset to their defaults on every launch, but for those a player sets for good (`saved`):
## save() writes one to `file`, and they are read back at launch.

signal changed(key: StringName, value: Variant)

const SECTION := "settings"

const DEFINITIONS: Dictionary[StringName, Dictionary] = {
	&"pixelated": {
		type = TYPE_BOOL,
		default = false,
		description = "Render the world at low resolution with crisp, blocky upscaling.",
	},
	# shortcut: testing aid that lifts the Dungeon lock on Skill changes and is on by default,
	# set the default back to off (or remove it) once the UI is tested on the phone.
	&"customise_in_dungeon": {
		type = TYPE_BOOL,
		default = true,
		description = "Testing aid: allow changes to Skills inside a Dungeon.",
	},
	&"volume": {
		type = TYPE_FLOAT,
		default = 100.0,
		saved = true,
		description = "How loud the Sounds are, in percent. 0 is silent.",
	},
	&"music_volume": {
		type = TYPE_FLOAT,
		default = 100.0,
		saved = true,
		description = "How loud the Music is, in percent. 0 is silent.",
	},
	&"tips": {
		type = TYPE_BOOL,
		default = true,
		saved = true,
		description = "Show what to try next: a line at the top, and arrows in the menus.",
	},
}

## Where the saved ones are kept. A test points it elsewhere, so it never touches the player's.
var file := "user://settings.cfg"

var _values: Dictionary[StringName, Variant] = {}


func _init() -> void:
	for key: StringName in DEFINITIONS:
		_values[key] = DEFINITIONS[key].default


func _ready() -> void:
	load_saved()


## Reads the saved settings back from `file`. One that is missing there, or isn't of its type, keeps
## its value.
func load_saved() -> void:
	var from := ConfigFile.new()
	if from.load(file) != OK: # none yet
		return
	for key: StringName in DEFINITIONS:
		if DEFINITIONS[key].get("saved", false) and from.has_section_key(SECTION, key):
			set_value(key, from.get_value(SECTION, key))


## Writes the saved setting `key` to `file`, and leaves the others there as they are. Whoever lets the
## player change one calls it; the Console doesn't.
func save(key: StringName) -> Error:
	assert(DEFINITIONS[key].get("saved", false), "Not a saved setting: %s" % key)
	var to := ConfigFile.new()
	to.load(file) # nothing there yet is fine
	to.set_value(SECTION, key, _values[key])
	return to.save(file)


func has_setting(key: StringName) -> bool:
	return DEFINITIONS.has(key)


func get_value(key: StringName) -> Variant:
	assert(has_setting(key), "Unknown setting: %s" % key)
	return _values[key]


## Sets a value of the exact declared type. Emits `changed` only when the value differs.
func set_value(key: StringName, value: Variant) -> Error:
	if not has_setting(key):
		return ERR_DOES_NOT_EXIST
	if typeof(value) != DEFINITIONS[key].type:
		return ERR_INVALID_PARAMETER
	if _values[key] == value:
		return OK
	_values[key] = value
	changed.emit(key, value)
	return OK


## Parses text (as typed in the console) into the setting's declared type, then sets it.
func set_from_text(key: StringName, text: String) -> Error:
	if not has_setting(key):
		return ERR_DOES_NOT_EXIST
	var type: Variant.Type = DEFINITIONS[key].type
	var parsed: Variant = _parse(type, text)
	if parsed == null:
		return ERR_PARSE_ERROR
	return set_value(key, parsed)


## Returns null when the text doesn't fit the type. Add a branch per new type.
static func _parse(type: Variant.Type, text: String) -> Variant:
	match type:
		TYPE_BOOL:
			match text.to_lower():
				"1", "true", "on":
					return true
				"0", "false", "off":
					return false
		TYPE_FLOAT:
			if text.is_valid_float():
				return text.to_float()
	return null
