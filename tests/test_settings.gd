extends GutTest

# Assertions compare dynamic values (settings, shader parameters), which are Variant by design.
@warning_ignore_start("unsafe_call_argument")

var settings: GameSettings


func before_each() -> void:
	settings = autofree(GameSettings.new())


func test_starts_with_declared_defaults() -> void:
	assert_eq(settings.get_value(&"pixelated"), false)


func test_set_value_emits_changed() -> void:
	watch_signals(settings)
	assert_eq(settings.set_value(&"pixelated", true), OK)
	assert_eq(settings.get_value(&"pixelated"), true)
	assert_signal_emitted_with_parameters(settings, "changed", [&"pixelated", true])


func test_setting_same_value_does_not_emit() -> void:
	watch_signals(settings)
	settings.set_value(&"pixelated", false)
	assert_signal_not_emitted(settings, "changed")


func test_rejects_unknown_key() -> void:
	assert_eq(settings.set_value(&"nope", true), ERR_DOES_NOT_EXIST)


func test_rejects_wrong_type() -> void:
	assert_eq(settings.set_value(&"pixelated", 1), ERR_INVALID_PARAMETER)
	assert_eq(settings.get_value(&"pixelated"), false)


func test_set_from_text_parses_bools() -> void:
	for text: String in ["0", "false", "OFF"]:
		settings.set_value(&"pixelated", true)
		assert_eq(settings.set_from_text(&"pixelated", text), OK, text)
		assert_eq(settings.get_value(&"pixelated"), false, text)
	for text: String in ["1", "true", "On"]:
		settings.set_value(&"pixelated", false)
		assert_eq(settings.set_from_text(&"pixelated", text), OK, text)
		assert_eq(settings.get_value(&"pixelated"), true, text)


func test_set_from_text_parses_numbers() -> void:
	assert_eq(settings.set_from_text(&"volume", "42.5"), OK)
	assert_eq(settings.get_value(&"volume"), 42.5)
	assert_eq(settings.set_from_text(&"volume", "loud"), ERR_PARSE_ERROR)
	assert_eq(settings.get_value(&"volume"), 42.5)


func test_set_from_text_rejects_garbage() -> void:
	assert_eq(settings.set_from_text(&"pixelated", "maybe"), ERR_PARSE_ERROR)
	assert_eq(settings.get_value(&"pixelated"), false)


func test_only_what_was_saved_is_remembered() -> void:
	settings.file = "user://test_settings.cfg"
	settings.set_value(&"volume", 30.0)
	settings.set_value(&"music_volume", 0.0) # as the Console does: never saved
	assert_eq(settings.save(&"volume"), OK)
	var next: GameSettings = autofree(GameSettings.new())
	next.file = settings.file
	next.load_saved()
	assert_eq(next.get_value(&"volume"), 30.0)
	assert_eq(next.get_value(&"music_volume"), 100.0)
	next.set_value(&"music_volume", 60.0)
	next.save(&"music_volume")
	next.set_value(&"volume", 100.0)
	next.load_saved()
	assert_eq(next.get_value(&"volume"), 30.0, "saving the one leaves the other")
	DirAccess.remove_absolute(settings.file)


func test_a_setting_that_cannot_be_written_leaves_the_file() -> void:
	settings.file = "user://test_settings.cfg"
	settings.set_value(&"volume", 30.0)
	assert_eq(settings.save(&"volume"), OK)
	var in_the_way := settings.file + ".new"
	DirAccess.make_dir_absolute(in_the_way) # a folder can't be opened as a file
	settings.set_value(&"volume", 60.0)
	assert_ne(settings.save(&"volume"), OK)
	DirAccess.remove_absolute(in_the_way)
	settings.load_saved()
	assert_eq(settings.get_value(&"volume"), 30.0)
	DirAccess.remove_absolute(settings.file)


func test_a_missing_or_spoiled_file_changes_nothing() -> void:
	settings.file = "user://no_such_settings.cfg"
	settings.load_saved()
	assert_eq(settings.get_value(&"volume"), 100.0)
	settings.file = "user://test_settings.cfg"
	var spoiled := ConfigFile.new()
	spoiled.set_value(GameSettings.SECTION, "volume", "loud")
	spoiled.save(settings.file)
	settings.load_saved()
	assert_eq(settings.get_value(&"volume"), 100.0)
	DirAccess.remove_absolute(settings.file)
