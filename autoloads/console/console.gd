class_name DevConsole
extends CanvasLayer
## Developer console, available in debug builds only.
## Open with the backtick key (`), by clicking both sticks in at once, or with the button at the
## top centre (for touch screens).
## Systems add their own commands with register() and register_toggle(), and say where an
## argument's values come from with register_values(). The console itself only knows `help`,
## `clear`, the commands for reading and changing Settings, and engine debug toggles.
##
## In release builds the Console is an empty shell: no panel, no input, and register()
## does nothing. Game code can call it freely without checking the build type.
##
## A usage lists a command's arguments, without its name: words separated by spaces, with `[ ]`
## around optional ones. `<x>` is a value to type, whose values come from register_values(&"x", ...);
## `<x|a|b>` is such a value or one of the words a and b; `<1-5>` is a whole number from 1 to 5;
## `a|b` is one of those words, and any other word is itself.

## Resume the underlying screen with the changes made through the Console.
signal closed

## A command callback takes the words typed after the command name and returns text to show. A line
## of that text with tabs in it is a table row: the panel lines its columns up.
## Example: Console.register(&"hello", func(args: PackedStringArray) -> String: return "hi",
##     &"Console", "", "Say hi.")

## The groups of the command list, in its order. Registering under any other group asserts.
const GROUPS: Array[StringName] = [
	&"World", &"Player", &"Build", &"Draw", &"Settings", &"Touch", &"Conversation", &"Console",
]
## How many entries the output keeps: each line run is one, and so is the answer to it.
const MAX_ENTRIES := 500
const IDLE_HINT := "Tap a command, or type one. Tab completes, ↑ ↓ walk the history."
# The output's colours, as the bbcode writes them. The Theme holds the rest.
const _DIM := "8B93A1"
const _NAME := "F5B94A"
const _ARGS := "8FB8FF"
const _ERROR := "FF8F6B"
const _ON := Color("6BD69B")
const _OFF := Color("4A505C")

## The Settings autoload, swapped for a fresh instance in tests.
var settings: GameSettings
## The dot a pinned button shows, green when on and grey when off.
@export var dot: Texture2D

var _enabled := OS.is_debug_build()
var _commands: Dictionary[StringName, Dictionary] = {}
var _values: Dictionary[StringName, Callable] = {}
var _log: Array[String] = [] # the output's entries, as bbcode
var _history: Array[String] = []
var _back := -1 # the history line the field shows while walking it, or -1
var _game_was_paused := false
var _height := 0.0 # the panel's height, as set in the editor
var _command_buttons: Dictionary[StringName, Button] = {}

@onready var _panel: Control = $Panel
@onready var _list: Control = %List
@onready var _groups: VBoxContainer = %Groups
@onready var _pins: HFlowContainer = %Pins
@onready var _output: RichTextLabel = %Output
@onready var _hint: HFlowContainer = %Hint
@onready var _field: LineEdit = %Input
@onready var _run: Button = %Run
@onready var _button: Button = %Button


# The Console's own commands belong to the Console, so they would go if it left the tree.
# As an autoload it never does, which is why they can be registered once, here.
func _init() -> void:
	register(&"help", _cmd_help, &"Console", "", "List every command.")
	register(&"clear", _cmd_clear, &"Console", "", "Clear the output.")
	register(&"settings", _cmd_settings, &"Settings", "", "List every setting with its value.")
	register(&"get", _cmd_get, &"Settings", "<setting>", "Show a setting's value.")
	register(&"set", _cmd_set, &"Settings", "<setting> <value>", "Change a setting.")
	register_toggle(&"collisions", _cmd_collisions, &"Draw", "Draw collision shapes.", _collisions_on)
	register_toggle(&"nav", _cmd_nav, &"Draw", "Draw every Enemy's path.", NavigationServer3D.get_debug_enabled)
	register_values(&"setting", _setting_names)


func _ready() -> void:
	set_process(false)
	if not _enabled:
		_panel.queue_free()
		_button.queue_free()
		set_process_input(false)
		return
	if settings == null:
		settings = Settings
	_height = _panel.offset_bottom - _panel.offset_top
	_panel.hide()
	_field.text_submitted.connect(_submit_field.unbind(1))
	_field.text_changed.connect(_on_text_changed)
	_field.gui_input.connect(_on_field_input)
	_run.pressed.connect(_submit_field)
	_button.pressed.connect(_toggle_panel)
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()


# Only while open: the iPhone's keyboard may come up or go down in any frame.
func _process(_delta: float) -> void:
	_fit_safe_area()


## Adds a command under one of GROUPS. `usage` lists its arguments (see the top of this script)
## and is empty when it takes none; `help` says what it does in one short sentence.
## When `callback` belongs to a node, the command goes when that node leaves the tree, so register
## it in `_enter_tree` to have it back after a re-entry. A static callback, or one on an object that
## isn't a node, stays until the game quits.
## Registering the same callback again does nothing; another callback under a taken name asserts.
func register(command: StringName, callback: Callable, group: StringName, usage: String, help: String) -> void:
	if not _enabled:
		return
	assert(group in GROUPS, "Console group unknown: %s" % group)
	if _commands.has(command):
		assert(_commands[command].callback == callback, "Console command registered twice: %s" % command)
		return
	_commands[command] = {callback = callback, group = group, usage = usage, help = help, state = Callable()}
	_watch(callback)


## Adds a command that takes no arguments and flips something on or off, and pins it above the
## output. `state` returns whether it is on now, for the pinned button's dot.
func register_toggle(command: StringName, callback: Callable, group: StringName, help: String, state: Callable) -> void:
	register(command, callback, group, "", help)
	if _commands.has(command) and _commands[command].callback == callback:
		_commands[command].state = state


## Says where the values of `<placeholder>` in a usage come from: `callback` returns them as a
## PackedStringArray. It goes with its node, as a command does.
func register_values(placeholder: StringName, callback: Callable) -> void:
	if not _enabled:
		return
	_values[placeholder] = callback
	_watch(callback)


## Runs one line of input and returns the text to show.
func execute(line: String) -> String:
	return _answer(line).text


## Whether the panel is showing. The game is paused meanwhile, and the Console restores the
## pause state it found, so nothing else should pause or unpause while this is true.
func is_open() -> bool:
	return _enabled and _panel.visible


## A Level change closed the menu that had paused the game before the Console opened.
func resume_on_close() -> void:
	_game_was_paused = false


## Whether the on-screen button covers `spot`, a point in the viewport's coordinates (as `_input`
## gets an event's position): a touch or click there is the Console's, so whoever takes every touch,
## as a Conversation does, leaves that one alone and the Console still opens.
func covers(spot: Vector2) -> bool:
	if not _enabled or not _button.is_visible_in_tree():
		return false
	var local := _button.get_global_transform_with_canvas().affine_inverse() * spot
	return Rect2(Vector2.ZERO, _button.size).has_point(local)


func _input(event: InputEvent) -> void:
	if _is_toggle(event):
		get_viewport().set_input_as_handled() # keeps the ` out of the text field
		_toggle_panel(event is InputEventKey)


## Opens or closes the panel. Opening focuses the field only when asked, as the ` key does: a tap
## on the button leaves the iPhone's keyboard down until a command needs typing.
func _toggle_panel(focus := false) -> void:
	_panel.visible = not _panel.visible
	set_process(_panel.visible)
	# Typing must not drive the game: the Player reads the keyboard directly, so pause the
	# whole tree while open (the Console runs with process_mode ALWAYS). Closing restores
	# whatever pause state the game had before.
	if _panel.visible:
		_game_was_paused = get_tree().paused
		get_tree().paused = true
		_field.clear()
		_back = -1
		_show_log()
		_refresh()
		if focus:
			_field.grab_focus() # on iOS this brings up the on-screen keyboard
	else:
		get_tree().paused = _game_was_paused
		_field.release_focus()
		_fit_safe_area()
		closed.emit()


## Keeps the button and the panel clear of an iPhone's notch and rounded corners (SafeArea).
## The button sits at the top centre, where the game's own UI leaves room for it (Pause is at the
## top left, the Map button and the Minimap at the top right). The panel spans the width below it,
## and while the on-screen keyboard is up it ends above it, without its command list.
func _fit_safe_area() -> void:
	var safe := SafeArea.of(get_viewport())
	var view := get_viewport().get_visible_rect().size
	_button.position = Vector2(safe.get_center().x - _button.size.x / 2.0, safe.position.y)
	# The panel spans the width (anchors 0 to 1), so its right offset is measured from the right edge.
	_panel.offset_left = safe.position.x
	_panel.offset_right = safe.end.x - view.x
	_panel.offset_top = _button.position.y + _button.size.y + 8.0
	# The keyboard's height is in the screen's pixels. Asking a desktop for it warns.
	var keyboard := 0.0
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		keyboard = DisplayServer.virtual_keyboard_get_height() * view.y / float(DisplayServer.window_get_size().y)
	_list.visible = keyboard <= 0.0
	var bottom := view.y - keyboard - 8.0 if keyboard > 0.0 else INF
	_panel.offset_bottom = minf(_panel.offset_top + _height, bottom)


func _is_toggle(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key:
		return key.pressed and not key.echo and key.physical_keycode == KEY_QUOTELEFT
	var button := event as InputEventJoypadButton
	if button and button.pressed:
		# Fires when the second stick goes down while the first is still held.
		match button.button_index:
			JOY_BUTTON_LEFT_STICK:
				return Input.is_joy_button_pressed(button.device, JOY_BUTTON_RIGHT_STICK)
			JOY_BUTTON_RIGHT_STICK:
				return Input.is_joy_button_pressed(button.device, JOY_BUTTON_LEFT_STICK)
	return false


# Owners -------------------------------------------------------------------------------------------

func _watch(callback: Callable) -> void:
	var owner_node := callback.get_object() as Node
	# One connection per node, however much it owns. is_connected matches the bound connection
	# below by its method, ignoring the bound argument.
	if owner_node and not owner_node.tree_exiting.is_connected(_drop_owned_by):
		owner_node.tree_exiting.connect(_drop_owned_by.bind(owner_node), CONNECT_ONE_SHOT)


## Drops every command and values callback `owner_node` still owns. One another node has
## registered since belongs to that node and stays.
func _drop_owned_by(owner_node: Node) -> void:
	for command: StringName in _commands.keys():
		var callback: Callable = _commands[command].callback
		if callback.get_object() == owner_node:
			_commands.erase(command)
	for placeholder: StringName in _values.keys():
		if _values[placeholder].get_object() == owner_node:
			_values.erase(placeholder)


# Running a line -----------------------------------------------------------------------------------

## The text to show for `line`, and whether it is the Console's own error (an unknown command, or
## too few words), which the panel shows in orange.
func _answer(line: String) -> Dictionary:
	var words := line.strip_edges().split(" ", false)
	if words.is_empty():
		return {text = "", error = false}
	var command := StringName(words[0].to_lower()) # iOS capitalises the first letter
	if not _commands.has(command):
		return {text = _unknown(command), error = true}
	var usage: String = _commands[command].usage
	if words.size() - 1 < _required(usage):
		return {text = "Usage: %s %s" % [command, usage], error = true}
	var callback: Callable = _commands[command].callback
	var reply: String = callback.call(words.slice(1))
	return {text = reply, error = false}


func _unknown(command: StringName) -> String:
	var close: Array[String] = []
	for name: StringName in _commands:
		if String(command).similarity(name) > 0.3:
			close.append(String(name))
	if close.is_empty():
		return "Unknown command '%s'. Type 'help' for a list." % command
	close.sort_custom(func(a: String, b: String) -> bool: return String(command).similarity(a) > String(command).similarity(b))
	var quoted: Array[String] = []
	for name: String in close.slice(0, 3):
		quoted.append("'%s'" % name)
	var last: String = quoted.pop_back()
	var choices := last if quoted.is_empty() else "%s or %s" % [", ".join(quoted), last]
	return "Unknown command '%s'. Did you mean %s?" % [command, choices]


## How many words a usage requires: those outside `[ ]`.
static func _required(usage: String) -> int:
	var count := 0
	var depth := 0
	for word in usage.split(" ", false):
		if word.begins_with("["):
			depth += 1
		if depth == 0:
			count += 1
		if word.ends_with("]"):
			depth -= 1
	return count


## A usage's arguments in order, optional or not.
static func _arguments(usage: String) -> PackedStringArray:
	return usage.replace("[", "").replace("]", "").split(" ", false)


## The values one argument of a usage takes, as the grammar at the top of this script says.
func _values_of(argument: String) -> PackedStringArray:
	if not (argument.begins_with("<") and argument.ends_with(">")):
		return argument.split("|")
	var parts := argument.substr(1, argument.length() - 2).split("|")
	var found := PackedStringArray()
	var bounds := parts[0].split("-")
	if bounds.size() == 2 and bounds[0].is_valid_int() and bounds[1].is_valid_int():
		for number in range(bounds[0].to_int(), bounds[1].to_int() + 1):
			found.append(str(number))
	elif _values.has(StringName(parts[0])):
		var values: PackedStringArray = _values[StringName(parts[0])].call()
		found.append_array(values)
	found.append_array(parts.slice(1))
	return found


# Typing -------------------------------------------------------------------------------------------

## The command the hint row shows for `text`: the one whose whole name is typed once a space
## follows it, or else the first by name that starts with the word typed. Empty for none.
func _hinted(text: String) -> StringName:
	text = text.lstrip(" ")
	var first := text.get_slice(" ", 0).to_lower()
	if first.is_empty():
		return &""
	if " " in text:
		return StringName(first) if _commands.has(StringName(first)) else &""
	for command in _sorted(_commands.keys()):
		if command.begins_with(first):
			return command
	return &""


## The values of the argument being typed that start with what is typed of it.
func _suggestions(text: String) -> PackedStringArray:
	var words := text.lstrip(" ").split(" ")
	var command := StringName(words[0].to_lower())
	if words.size() < 2 or not _commands.has(command):
		return PackedStringArray()
	var usage: String = _commands[command].usage
	var arguments := _arguments(usage)
	if words.size() - 2 >= arguments.size():
		return PackedStringArray()
	var typed := words[-1].to_lower()
	var found := PackedStringArray()
	for value in _values_of(arguments[words.size() - 2]):
		if value.to_lower().begins_with(typed) and value.to_lower() != typed:
			found.append(value)
	return found


## What Tab makes of `text`: the command's name, or the argument being typed, completed to its
## first match and followed by a space. Unchanged when nothing matches.
func _complete(text: String) -> String:
	if " " not in text.lstrip(" "):
		var command := _hinted(text)
		return text if command.is_empty() else String(command) + " "
	var choices := _suggestions(text)
	return text if choices.is_empty() else _with_last_word(text, choices[0])


static func _with_last_word(text: String, word: String) -> String:
	var words := text.lstrip(" ").split(" ")
	words[-1] = word
	return " ".join(words) + " "


## Keeps `line` for ↑ and ↓, once when it is run twice in a row.
func _remember(line: String) -> void:
	if _history.is_empty() or _history[-1] != line:
		_history.append(line)
	_back = -1


## The line ↑ (`step` -1) or ↓ (`step` 1) puts in the field, which shows `current` now. ↓ past
## the last line empties it.
func _walk(step: int, current: String) -> String:
	if step < 0:
		if _history.is_empty():
			return current
		_back = _history.size() - 1 if _back < 0 else maxi(_back - 1, 0)
		return _history[_back]
	if _back < 0:
		return current
	_back += 1
	if _back >= _history.size():
		_back = -1
		return ""
	return _history[_back]


# The panel ----------------------------------------------------------------------------------------

## Runs `line` as typed or tapped: keeps it for ↑ and ↓, and shows it and its answer.
func _submit(line: String) -> void:
	line = line.strip_edges()
	if line.is_empty():
		return
	_remember(line)
	_add("[color=#%s]› %s[/color]" % [_DIM, _escape(line)])
	var answer := _answer(line)
	var text: String = answer.text
	if not text.is_empty():
		var error: bool = answer.error
		_add(_format(text, error))
	_show_log()
	if _output:
		_refresh()


func _submit_field() -> void:
	var line := _field.text
	_field.clear()
	_submit(line)


func _add(entry: String) -> void:
	_log.append(entry)
	while _log.size() > MAX_ENTRIES:
		_log.pop_front()


func _show_log() -> void:
	if _output:
		_output.text = "\n".join(_log)


## An answer as bbcode: an error in orange, and each run of lines with tabs in them as one table,
## its first column in the command colour and its second in the argument colour.
static func _format(text: String, error: bool) -> String:
	if error:
		return "[color=#%s]%s[/color]" % [_ERROR, _escape(text)]
	var parts: Array[String] = []
	var rows: Array[PackedStringArray] = []
	for line in text.split("\n"):
		if "\t" in line:
			rows.append(line.split("\t"))
			continue
		if not rows.is_empty():
			parts.append(_table(rows))
			rows.clear()
		parts.append(_escape(line))
	if not rows.is_empty():
		parts.append(_table(rows))
	return "\n".join(parts)


static func _table(rows: Array[PackedStringArray]) -> String:
	var columns := 0
	for row in rows:
		columns = maxi(columns, row.size())
	var cells: Array[String] = []
	for row in rows:
		for column in columns:
			var text := _escape(row[column]) if column < row.size() else ""
			if column == 0:
				text = "[color=#%s]%s[/color]" % [_NAME, text]
			elif column == 1:
				text = "[color=#%s]%s[/color]" % [_ARGS, text]
			# The last column takes the room left and wraps; the others keep two spaces after them.
			cells.append("[cell expand=1]%s[/cell]" % text if column == columns - 1 else "[cell]%s  [/cell]" % text)
	return "[table=%d]%s[/table]" % [columns, "".join(cells)]


static func _escape(text: String) -> String:
	return text.replace("[", "[lb]")


## What the pinned row shows: each toggle, in group order and then by name, and then each bool
## setting, with the line a tap runs and whether it is on now.
func _pinned() -> Array[Dictionary]:
	var toggles: Array[StringName] = []
	for command: StringName in _commands:
		var state: Callable = _commands[command].state
		if state.is_valid():
			toggles.append(command)
	toggles.sort_custom(func(a: StringName, b: StringName) -> bool:
		var group_a := GROUPS.find(_commands[a].group)
		var group_b := GROUPS.find(_commands[b].group)
		return group_a < group_b if group_a != group_b else String(a) < String(b))
	var pins: Array[Dictionary] = []
	for command in toggles:
		var state: Callable = _commands[command].state
		var on: bool = state.call()
		pins.append({label = String(command), line = String(command), on = on})
	for key: StringName in settings.DEFINITIONS:
		if settings.DEFINITIONS[key].type == TYPE_BOOL:
			var on: bool = settings.get_value(key)
			pins.append({label = String(key), line = "set %s %s" % [key, not on], on = on})
	return pins


func _refresh() -> void:
	_clear(_pins)
	for pin in _pinned():
		var label: String = pin.label
		var button := _new_button(label, &"PinButton")
		button.icon = dot
		var colour: Color = _ON if pin.on else _OFF
		for state: StringName in [&"icon_normal_color", &"icon_hover_color", &"icon_pressed_color", &"icon_hover_pressed_color", &"icon_focus_color"]:
			button.add_theme_color_override(state, colour)
		button.pressed.connect(_submit.bind(pin.line))
		_pins.add_child(button)
	_clear(_groups)
	_command_buttons.clear()
	for group in GROUPS:
		var names: Array[StringName] = []
		for command: StringName in _commands:
			if _commands[command].group == group:
				names.append(command)
		if names.is_empty():
			continue
		var heading := Label.new()
		heading.text = String(group).to_upper()
		heading.theme_type_variation = &"GroupLabel"
		var flow := HFlowContainer.new()
		for command in _sorted(names):
			var button := _new_button(command, &"")
			var typed := ("%s %s" % [command, _commands[command].usage]).strip_edges()
			button.tooltip_text = "%s  %s" % [typed, _commands[command].help]
			button.pressed.connect(_pick.bind(command))
			flow.add_child(button)
			_command_buttons[command] = button
		var box := VBoxContainer.new()
		box.add_child(heading)
		box.add_child(flow)
		_groups.add_child(box)
	_refresh_typing()


## Redraws what follows the field as it changes: the list's dimming and the hint row.
func _refresh_typing() -> void:
	var text := _field.text.lstrip(" ")
	var first := text.get_slice(" ", 0).to_lower()
	var whole := " " in text
	for command in _command_buttons:
		var button := _command_buttons[command]
		var matches := first.is_empty() or (String(command) == first if whole else command.begins_with(first))
		button.modulate.a = 1.0 if matches else 0.35
		button.theme_type_variation = &"MarkedButton" if whole and String(command) == first else &""
	_clear(_hint)
	var command := _hinted(text)
	if command.is_empty():
		_hint.add_child(_new_label(IDLE_HINT, &"DimLabel"))
		return
	var usage: String = _commands[command].usage
	var help: String = _commands[command].help
	_hint.add_child(_new_label(command, &"NameLabel"))
	if not usage.is_empty():
		_hint.add_child(_new_label(usage, &"ArgsLabel"))
	_hint.add_child(_new_label(help, &"DimLabel"))
	for value in _suggestions(text):
		var button := _new_button(value, &"ValueButton")
		button.pressed.connect(_fill.bind(_with_last_word(_field.text, value)))
		_hint.add_child(button)


## A tap on a command in the list: one without arguments runs, any other waits in the field.
func _pick(command: StringName) -> void:
	var usage: String = _commands[command].usage
	if usage.is_empty():
		_submit(command)
	else:
		_fill(String(command) + " ")


func _fill(text: String) -> void:
	_field.text = text
	_field.caret_column = text.length()
	_field.grab_focus()
	_refresh_typing()


func _on_text_changed(_text: String) -> void:
	_back = -1
	_refresh_typing()


func _on_field_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key or not key.pressed:
		return
	match key.keycode:
		KEY_TAB:
			_fill(_complete(_field.text))
		KEY_UP:
			_fill(_walk(-1, _field.text))
		KEY_DOWN:
			_fill(_walk(1, _field.text))
		_:
			return
	_field.accept_event() # Tab would move the focus, and ↑ ↓ the caret


# Buttons that take no focus, so a tap leaves the field focused and the iPhone's keyboard where it is.
func _new_button(text: String, variation: StringName) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = variation
	return button


func _new_label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	return label


# A tap may rebuild the row its own button is in, so the old buttons go at the end of the frame.
static func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


static func _sorted(names: Array) -> Array[StringName]:
	var sorted: Array[StringName] = []
	sorted.assign(names)
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return sorted


# The Console's commands ---------------------------------------------------------------------------

func _cmd_help(_args: PackedStringArray) -> String:
	var lines := PackedStringArray()
	for command in _sorted(_commands.keys()):
		lines.append("%s\t%s\t%s" % [command, _commands[command].usage, _commands[command].help])
	return "\n".join(lines)


func _cmd_clear(_args: PackedStringArray) -> String:
	_log.clear()
	return ""


func _cmd_settings(_args: PackedStringArray) -> String:
	var lines := PackedStringArray()
	for key: StringName in settings.DEFINITIONS:
		lines.append("%s\t%s\t%s" % [key, settings.get_value(key), settings.DEFINITIONS[key].description])
	return "\n".join(lines)


func _setting_names() -> PackedStringArray:
	var names := PackedStringArray()
	if settings:
		for key: StringName in settings.DEFINITIONS:
			names.append(key)
	return names


func _cmd_get(args: PackedStringArray) -> String:
	if args.size() != 1:
		return "Usage: get <setting>"
	if not settings.has_setting(args[0]):
		return _unknown_setting(args[0])
	return _show_setting(args[0])


func _cmd_set(args: PackedStringArray) -> String:
	if args.size() != 2:
		return "Usage: set <setting> <value>"
	match settings.set_from_text(args[0], args[1]):
		OK:
			return _show_setting(args[0])
		ERR_DOES_NOT_EXIST:
			return _unknown_setting(args[0])
		_:
			return "'%s' is not a valid value for %s." % [args[1], args[0]]


func _collisions_on() -> bool:
	return is_inside_tree() and get_tree().debug_collisions_hint


func _cmd_collisions(_args: PackedStringArray) -> String:
	var tree := get_tree()
	tree.debug_collisions_hint = not tree.debug_collisions_hint
	# Shapes build their debug mesh when they enter the tree, so the scene re-enters to redraw.
	# Unlike reloading it, this keeps its state: everything stays where it is.
	var scene := tree.current_scene
	tree.root.remove_child(scene)
	tree.root.add_child(scene)
	tree.current_scene = scene
	# A GridMap builds its debug shapes with its tile chunks, which only a rebuild recreates.
	for grid_map: GridMap in scene.find_children("*", "GridMap", true, false):
		grid_map.cell_size = grid_map.cell_size
	return "collisions %s" % ("on" if tree.debug_collisions_hint else "off")


## Only the paths: the navmesh itself draws only when navigation debugging is on from launch
## (editor: Debug > Visible Navigation, or --debug-navigation), and scripts can't switch it.
func _cmd_nav(_args: PackedStringArray) -> String:
	var on := not NavigationServer3D.get_debug_enabled()
	NavigationServer3D.set_debug_enabled(on)
	for agent: NavigationAgent3D in get_tree().root.find_children("*", "NavigationAgent3D", true, false):
		agent.debug_enabled = on
	return "nav %s" % ("on" if on else "off")


func _show_setting(key: StringName) -> String:
	return "%s = %s" % [key, settings.get_value(key)]


func _unknown_setting(key: StringName) -> String:
	return "Unknown setting '%s'. Type 'settings' for a list." % key
