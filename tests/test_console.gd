extends GutTest

# Assertions compare dynamic values (settings, shader parameters), which are Variant by design.
@warning_ignore_start("unsafe_call_argument")

const ConsoleScene := preload("res://autoloads/console/console.tscn")

var console: DevConsole
var settings: GameSettings


## A node that owns a console command, as Player owns `tp`.
class CommandOwner:
	extends Node

	func ping(_args: PackedStringArray) -> String:
		return "pong"

	func words() -> PackedStringArray:
		return PackedStringArray(["word"])

	# Static, like Aggro's `aggro` command: it belongs to no node.
	static func version(_args: PackedStringArray) -> String:
		return "1"


func before_each() -> void:
	settings = autofree(GameSettings.new())
	console = autofree(DevConsole.new())
	console.settings = settings


func test_blank_line_does_nothing() -> void:
	assert_eq(console.execute("   "), "")


func test_registered_command_receives_args() -> void:
	console.register(&"echo", func(args: PackedStringArray) -> String: return "|".join(args), &"Console", "[<word>]", "Echo.")
	assert_eq(console.execute("  echo a  b "), "a|b")


func test_command_leaves_with_its_node() -> void:
	var owner_node: CommandOwner = add_child_autofree(CommandOwner.new())
	console.register(&"ping", owner_node.ping, &"Console", "", "Ping.")
	assert_eq(console.execute("ping"), "pong")
	remove_child(owner_node)
	assert_string_contains(console.execute("ping"), "Unknown command")


func test_a_node_leaving_keeps_other_nodes_commands() -> void:
	var leaving: CommandOwner = add_child_autofree(CommandOwner.new())
	var staying: CommandOwner = add_child_autofree(CommandOwner.new())
	console.register(&"ping", leaving.ping, &"Console", "", "Ping.")
	console.register(&"pong", staying.ping, &"Console", "", "Pong.")
	remove_child(leaving)
	assert_eq(console.execute("pong"), "pong")


func test_static_command_outlives_the_node_that_registered_it() -> void:
	var owner_node: CommandOwner = add_child_autofree(CommandOwner.new())
	console.register(&"version", CommandOwner.version, &"Console", "", "Version.")
	remove_child(owner_node)
	assert_eq(console.execute("version"), "1")


func test_registering_the_same_callback_again_does_nothing() -> void:
	var owner_node: CommandOwner = add_child_autofree(CommandOwner.new())
	console.register(&"ping", owner_node.ping, &"Console", "", "Ping.")
	console.register(&"ping", owner_node.ping, &"Console", "", "Ping.")
	assert_eq(console.execute("ping"), "pong")
	assert_eq(console.execute("help").count("ping\t\tPing."), 1)


func test_another_callback_under_a_taken_name_asserts_and_keeps_the_first() -> void:
	# Two live Players would both register `tp`.
	var first: CommandOwner = add_child_autofree(CommandOwner.new())
	var second: CommandOwner = add_child_autofree(CommandOwner.new())
	console.register(&"ping", first.ping, &"Console", "", "Ping.")
	console.register(&"ping", second.ping, &"Console", "", "Ping.")
	assert_engine_error("Console command registered twice: ping")
	remove_child(second)
	assert_eq(console.execute("ping"), "pong", "the first registration is still there")


func test_help_lists_commands_with_descriptions() -> void:
	var help: String = console.execute("help")
	assert_string_contains(help, "set\t<setting> <value>\tChange a setting.")
	assert_string_contains(help, "settings\t\tList every setting")


func test_set_changes_setting() -> void:
	assert_eq(console.execute("set pixelated 1"), "pixelated = true")
	assert_eq(settings.get_value(&"pixelated"), true)


func test_set_reports_bad_input() -> void:
	assert_eq(console.execute("set pixelated"), "Usage: set <setting> <value>")
	assert_string_contains(console.execute("set wobble 1"), "Unknown setting 'wobble'")
	assert_string_contains(console.execute("set pixelated maybe"), "not a valid value")
	assert_eq(settings.get_value(&"pixelated"), false)


func test_get_and_settings_show_values() -> void:
	assert_eq(console.execute("get pixelated"), "pixelated = false")
	assert_string_contains(console.execute("settings"), "pixelated\tfalse\t")


func test_open_console_pauses_game_and_closing_restores_it() -> void:
	var open_console: DevConsole = add_child_autofree(ConsoleScene.instantiate())
	var toggle := InputEventKey.new()
	toggle.pressed = true
	toggle.physical_keycode = KEY_QUOTELEFT
	open_console._input(toggle)
	assert_true(get_tree().paused, "open console pauses the game")
	open_console._input(toggle)
	assert_false(get_tree().paused, "closing unpauses a game that was running")


func test_closing_console_keeps_game_paused_if_it_was() -> void:
	var open_console: DevConsole = add_child_autofree(ConsoleScene.instantiate())
	var toggle := InputEventKey.new()
	toggle.pressed = true
	toggle.physical_keycode = KEY_QUOTELEFT
	get_tree().paused = true
	open_console._input(toggle)
	open_console._input(toggle)
	assert_true(get_tree().paused, "a game paused before opening stays paused")
	get_tree().paused = false


func test_button_toggles_console_like_the_key() -> void:
	var open_console: DevConsole = add_child_autofree(ConsoleScene.instantiate())
	var button: Button = open_console.get_node("%Button")
	button.pressed.emit()
	assert_true(get_tree().paused, "button opens the console")
	button.pressed.emit()
	assert_false(get_tree().paused, "button closes it again")


func test_command_word_ignores_case() -> void:
	# iOS capitalises the first letter typed.
	assert_string_contains(console.execute("Help"), "settings\t\tList every setting")


func test_the_button_sits_at_the_safe_areas_top_centre() -> void:
	var shown: DevConsole = add_child_autofree(ConsoleScene.instantiate())
	var button: Button = shown.get_node("%Button")
	var panel: Control = shown.get_node("Panel")
	var safe := SafeArea.of(shown.get_viewport())
	var rect := button.get_global_rect()
	assert_eq(Vector2(rect.get_center().x, rect.position.y), Vector2(safe.get_center().x, safe.position.y))
	var spans := panel.get_global_rect()
	assert_eq([spans.position.x, spans.end.x], [safe.position.x, safe.end.x], "the panel spans the width")
	assert_gt(spans.position.y, rect.end.y, "below the button")


func test_an_unknown_group_asserts_and_adds_nothing() -> void:
	console.register(&"ping", func(_args: PackedStringArray) -> String: return "pong", &"Gossip", "", "Ping.")
	assert_engine_error("Console group unknown: Gossip")
	assert_string_contains(console.execute("ping"), "Unknown command")


func test_too_few_words_answer_the_usage_and_run_nothing() -> void:
	var ran: Array[bool] = []
	console.register(&"tree", func(_args: PackedStringArray) -> String:
		ran.append(true)
		return "ran", &"Build", "<skill> [<node>]", "Tree.")
	assert_eq(console._answer("tree"), {text = "Usage: tree <skill> [<node>]", error = true})
	assert_eq(ran, [] as Array[bool], "the command didn't run")
	assert_eq(console._answer("tree fireball"), {text = "ran", error = false}, "the optional word isn't required")


func test_an_unknown_name_suggests_close_ones() -> void:
	console.register(&"tree", CommandOwner.version, &"Build", "", "Tree.")
	console.register(&"tp", CommandOwner.version, &"World", "", "Tp.")
	assert_eq(console._answer("tre"), {text = "Unknown command 'tre'. Did you mean 'tree'?", error = true})
	assert_eq(console.execute("dance"), "Unknown command 'dance'. Type 'help' for a list.")


func test_tab_completes_a_name_then_an_argument() -> void:
	console.register(&"tree", CommandOwner.version, &"Build", "<skill>", "Tree.")
	console.register_values(&"skill", func() -> PackedStringArray: return PackedStringArray(["Fireball", "Attack"]))
	assert_eq(console._complete("tr"), "tree ")
	assert_eq(console._complete("tree "), "tree Fireball ")
	assert_eq(console._complete("tree a"), "tree Attack ")
	assert_eq(console._complete("tree q"), "tree q", "nothing matches")
	assert_eq(console._complete("zz"), "zz")


func test_the_values_an_argument_takes() -> void:
	console.register_values(&"skill", func() -> PackedStringArray: return PackedStringArray(["Fireball"]))
	assert_eq(console._values_of("<skill>"), PackedStringArray(["Fireball"]))
	assert_eq(console._values_of("<skill|empty>"), PackedStringArray(["Fireball", "empty"]))
	assert_eq(console._values_of("<1-3>"), PackedStringArray(["1", "2", "3"]))
	assert_eq(console._values_of("on|off"), PackedStringArray(["on", "off"]))
	assert_eq(console._values_of("follow"), PackedStringArray(["follow"]))
	assert_eq(console._values_of("<amount>"), PackedStringArray(), "no callback, no values")
	assert_eq(console._values_of("<setting>"), PackedStringArray(["pixelated", "volume", "music_volume", "tips"]))


func test_suggestions_follow_the_argument_being_typed() -> void:
	console.register(&"touchstick", CommandOwner.version, &"Touch", "follow on|off", "Stick.")
	assert_eq(console._suggestions("touchstick "), PackedStringArray(["follow"]))
	assert_eq(console._suggestions("touchstick follow o"), PackedStringArray(["on", "off"]))
	assert_eq(console._suggestions("touchstick follow on"), PackedStringArray(), "a whole value offers nothing")
	assert_eq(console._suggestions("touchstick follow on "), PackedStringArray(), "past the last argument")
	assert_eq(console._hinted("touch"), &"touchstick")
	assert_eq(console._hinted("tp "), &"", "a space after a name that isn't one")


func test_a_values_callback_leaves_with_its_node() -> void:
	var owner_node: CommandOwner = add_child_autofree(CommandOwner.new())
	console.register_values(&"word", owner_node.words)
	assert_eq(console._values_of("<word>").size(), 1)
	remove_child(owner_node)
	assert_eq(console._values_of("<word>"), PackedStringArray())


func test_a_toggles_dot_follows_its_command() -> void:
	var owner_node: CommandOwner = add_child_autofree(CommandOwner.new())
	var on: Array[bool] = [false]
	# The command's callback is the node's, so it leaves with the node, as the Player's `immortal` does.
	console.register_toggle(&"flip", owner_node.ping, &"Draw", "Flip.", func() -> bool: return on[0])
	var pins := console._pinned()
	assert_eq(pins[0], {label = "collisions", line = "collisions", on = false}, "the Console's own toggles first, by name")
	assert_eq(pins.map(func(pin: Dictionary) -> String: return pin.label), ["collisions", "flip", "nav", "pixelated", "tips"])
	assert_eq(pins[3].line, "set pixelated true", "a bool setting's button sets the opposite")
	on[0] = true
	assert_true(console._pinned()[1].on)
	remove_child(owner_node)
	assert_false(console._pinned().any(func(pin: Dictionary) -> bool: return pin.label == "flip"), "gone with its node")


func test_clear_empties_the_output() -> void:
	console._submit("help")
	assert_gt(console._log.size(), 0)
	console._submit("clear")
	assert_eq(console._log.size(), 0)


func test_the_output_keeps_its_last_entries() -> void:
	for i in DevConsole.MAX_ENTRIES:
		console._submit("get pixelated") # two entries each: the line and its answer
	assert_eq(console._log.size(), DevConsole.MAX_ENTRIES)
	assert_string_ends_with(console._log[-1], "pixelated = false")


func test_history_walks_back_and_forth_and_keeps_a_repeat_once() -> void:
	for line: String in ["help", "get pixelated", "get pixelated", "wobble"]:
		console._submit(line)
	assert_eq(console._history, ["help", "get pixelated", "wobble"] as Array[String], "a failed line is kept too")
	assert_eq(console._walk(-1, "typed"), "wobble")
	assert_eq(console._walk(-1, "wobble"), "get pixelated")
	assert_eq(console._walk(-1, "get pixelated"), "help")
	assert_eq(console._walk(-1, "help"), "help", "the oldest stays")
	assert_eq(console._walk(1, "help"), "get pixelated")
	assert_eq(console._walk(1, "get pixelated"), "wobble")
	assert_eq(console._walk(1, "wobble"), "", "past the last line empties the field")
	assert_eq(console._walk(1, "new"), "new", "not walking: nothing changes")


func test_an_answer_with_tabs_is_one_table() -> void:
	var bbcode := DevConsole._format("head\na\tb\tc\nd\te\ntail [x]", false)
	assert_eq(bbcode.count("[table=3]"), 1)
	assert_string_starts_with(bbcode, "head\n[table=3]")
	assert_string_ends_with(bbcode, "[/table]\ntail [lb]x]")
	assert_eq(DevConsole._format("Usage: x", true), "[color=#FF8F6B]Usage: x[/color]")


func test_a_value_to_type_in_brackets_offers_no_literal_word() -> void:
	# `dungeon [seed]` once offered the word "seed" itself.
	console.register(&"dungeon", CommandOwner.version, &"World", "[<seed>]", "Dungeon.")
	assert_eq(console._suggestions("dungeon "), PackedStringArray())


func test_a_command_buttons_tooltip_keeps_its_help_apart_from_its_usage() -> void:
	var panel: DevConsole = add_child_autofree(ConsoleScene.instantiate())
	panel._refresh()
	assert_eq(panel._command_buttons[&"get"].tooltip_text, "get <setting>  Show a setting's value.")
	assert_eq(panel._command_buttons[&"clear"].tooltip_text, "clear  Clear the output.")
