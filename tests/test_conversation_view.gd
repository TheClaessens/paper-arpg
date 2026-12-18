extends GutTest
## A Conversation on screen (ConversationView): it pauses the game, types each Line out, presses step
## through the Lines and end it, `ui_cancel` ends it at any Line, and while it shows it takes every
## press, click and touch before anything else sees them, except the Console's.
## Placeholder Lines and names stand in here: the shipped text is the developer's.

const ViewScene := preload("res://ui/conversation_view.tscn")
## Long enough to still be typing at the first look, and to need more than two rows.
const LONG := "Somewhere past the old abbey wall a letter waits under a loose stone, and the post must go through whatever the weather does to the garden paths and the bridges."

var view: ConversationView
var fox: Portrait
var bunny: Portrait
var unhandled: Array[InputEvent] = [] # what reached past the view, as the Controls would see it


## Records every event nothing handled, even while the game is paused.
class Probe extends Node:
	var seen: Array[InputEvent]

	func _init(into: Array[InputEvent]) -> void:
		seen = into
		process_mode = PROCESS_MODE_ALWAYS

	func _unhandled_input(event: InputEvent) -> void:
		seen.append(event)


func before_each() -> void:
	view = ViewScene.instantiate()
	# On a layer of its own, as under the game's HUD.
	var layer: CanvasLayer = add_child_autofree(CanvasLayer.new())
	layer.add_child(view)
	fox = _portrait("Fox")
	bunny = _portrait("Bunny")
	unhandled.clear()
	add_child_autofree(Probe.new(unhandled))


func after_each() -> void:
	if Console.is_open(): # a test opened it, or failed with it open
		Console._toggle_panel()
	Console.offset = Vector2.ZERO # a test moved its layer
	get_tree().paused = false


## A Portrait called `name` with a texture of its own for each Expression.
func _portrait(name: String) -> Portrait:
	var portrait := Portrait.new()
	portrait.name = name
	for property: String in ["neutral", "smirk", "angry", "surprised", "worried", "laughing"]:
		portrait.set(property, PlaceholderTexture2D.new())
	return portrait


## A Line said by `speaker` with `text`, the fox's and the Villager's Expressions as given.
func _line(speaker: Line.Speaker, text: String, player_expression := Portrait.ExpressionId.NEUTRAL,
		villager_expression := Portrait.ExpressionId.NEUTRAL) -> Line:
	var line := Line.new()
	line.speaker = speaker
	line.text = text
	line.player_expression = player_expression
	line.villager_expression = villager_expression
	return line


## A Conversation of `count` long Lines, the speakers taking turns from the fox.
func _conversation(count := 3, text := LONG) -> Conversation:
	var conversation := Conversation.new()
	for i in count:
		conversation.lines.append(_line(Line.Speaker.PLAYER if i % 2 == 0 else Line.Speaker.VILLAGER, text))
	return conversation


func _start(conversation: Conversation) -> void:
	assert_true(view.start(conversation, fox, bunny), "control: it starts")


func _push(event: InputEvent) -> void:
	get_viewport().push_input(event, true)


func _key(keycode: Key, pressed := true, echo := false) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = pressed
	key.echo = echo
	return key


func _pad(button: JoyButton, pressed := true) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


func _touch(index: int, pressed := true) -> InputEventScreenTouch:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = Vector2(400.0, 200.0)
	touch.pressed = pressed
	return touch


func _click(pressed := true, emulated := false) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(400.0, 200.0)
	click.pressed = pressed
	if emulated: # the click Godot makes up from a touch
		click.device = InputEvent.DEVICE_ID_EMULATION
	return click


## `event`, a touch or a click, lifted where it landed.
func _lifted(event: InputEvent) -> InputEvent:
	var lift := event.duplicate() as InputEvent
	lift.set(&"pressed", false)
	return lift


func _label() -> Label:
	return view.get_node("Line")


func _shows_whole() -> bool:
	return _label().visible_characters == -1 and (view.get_node("Mark") as CanvasItem).visible


func _shown_text() -> String:
	return _label().text


func test_start_pauses_the_game_and_shows_the_first_line_typing() -> void:
	watch_signals(view)
	_start(_conversation())
	assert_true(get_tree().paused, "the game stops")
	assert_true(view.visible)
	assert_signal_emitted(view, "started")
	assert_eq(_shown_text(), LONG, "Line 1")
	assert_lt(_label().visible_characters, LONG.length(), "still typing")
	assert_false(_shows_whole(), "no mark while it types")


func test_the_line_types_out_at_letters_per_second() -> void:
	_start(_conversation())
	OS.delay_msec(250) # real time: the typing follows the clock, and GUT's timed waits stop while paused
	await wait_process_frames(1)
	var typed := _label().visible_characters
	assert_between(typed, 4, 20, "about 10 letters in a quarter second at 40 a second")
	assert_false(_shows_whole())


func test_a_press_while_it_types_shows_the_whole_line() -> void:
	_start(_conversation())
	_push(_key(KEY_ENTER))
	assert_true(_shows_whole(), "whole, with the mark")
	assert_eq(_shown_text(), LONG, "still Line 1")


func test_a_press_on_a_whole_line_shows_the_next() -> void:
	var conversation := _conversation()
	conversation.lines[1].text = "Line 2"
	_start(conversation)
	_push(_key(KEY_ENTER))
	_push(_key(KEY_SPACE))
	assert_eq(_shown_text(), "Line 2")
	assert_false(_shows_whole(), "typing again")


func test_a_press_on_the_whole_last_line_closes_it_and_the_game_runs() -> void:
	watch_signals(view)
	_start(_conversation(2))
	for i in 4:
		_push(_key(KEY_ENTER))
	assert_false(view.visible, "closed")
	assert_false(get_tree().paused, "the game runs")
	assert_signal_emitted(view, "ended")


func test_ui_cancel_closes_it_at_any_line() -> void:
	_start(_conversation())
	_push(_key(KEY_ESCAPE)) # Escape is also `pause`: it closes, and the pause menu doesn't open
	assert_false(view.visible, "Escape on a typing Line 1")
	assert_false(get_tree().paused)
	_start(_conversation())
	_push(_key(KEY_ENTER))
	_push(_key(KEY_ENTER))
	_push(_pad(JOY_BUTTON_B))
	assert_false(view.visible, "B on Line 2")
	assert_false(get_tree().paused)


func test_talking_again_starts_at_the_first_line() -> void:
	var conversation := _conversation()
	conversation.lines[0].text = "Line 1"
	_start(conversation)
	_push(_key(KEY_ENTER))
	_push(_key(KEY_ENTER))
	view.close()
	_start(conversation)
	assert_eq(_shown_text(), "Line 1")


func test_each_line_sets_both_portraits_and_the_name_tab_beside_its_speaker() -> void:
	var conversation := Conversation.new()
	conversation.lines.append(_line(Line.Speaker.PLAYER, "", Portrait.ExpressionId.SMIRK, Portrait.ExpressionId.NEUTRAL))
	conversation.lines.append(_line(Line.Speaker.VILLAGER, "", Portrait.ExpressionId.WORRIED, Portrait.ExpressionId.LAUGHING))
	_start(conversation)
	var left := view.get_node("PlayerPortrait") as TextureRect
	var right := view.get_node("VillagerPortrait") as TextureRect
	var tab := view.get_node("NameTab") as Control
	var name := view.get_node("%Name") as Label
	assert_eq(left.texture, fox.smirk, "the fox smirks")
	assert_eq(right.texture, bunny.neutral, "the Villager is neutral")
	assert_eq(name.text, "Fox")
	# By the Portrait's side towards the middle, wherever the window's width puts that.
	assert_gt(tab.get_rect().position.x, left.get_rect().get_center().x, "beside the fox, by its right side")
	assert_lt(tab.get_rect().position.x, left.get_rect().end.x, "reaching in over the fox's Portrait")
	_push(_key(KEY_ENTER)) # an empty Line is whole at once: on to Line 2
	assert_eq(left.texture, fox.worried, "the fox's Expression changes though it doesn't speak")
	assert_eq(right.texture, bunny.laughing)
	assert_eq(name.text, "Bunny")
	assert_lt(tab.get_rect().end.x, right.get_rect().get_center().x, "beside the Villager, by its left side")
	assert_gt(tab.get_rect().end.x, right.get_rect().position.x, "reaching in over the Villager's Portrait")


# Edge case 11.
func test_a_portrait_without_a_name_shows_no_name_tab() -> void:
	bunny.name = ""
	_start(_conversation(2, ""))
	var tab := view.get_node("NameTab") as Control
	assert_true(tab.visible, "the fox has a name")
	_push(_key(KEY_ENTER))
	assert_false(tab.visible, "the Villager hasn't")


func test_an_empty_line_is_whole_at_once() -> void:
	_start(_conversation(2, ""))
	assert_true(_shows_whole())


# Edge case 12: at most two rows, cut with "…", and typing doesn't move words between rows: the rows
# are laid out from the whole Line, not from the letters typed so far. Once the second row is typed
# the Line is whole (rule 9): the mark shows, and a press shows the next Line, though the letters of
# the hidden rows were never typed.
func test_a_long_line_shows_two_rows_that_never_change_and_is_whole_once_they_are_typed() -> void:
	var conversation := _conversation()
	conversation.lines[1].text = "Line 2"
	view.letters_per_second = 100.0
	_start(conversation)
	var label := _label()
	assert_gt(label.get_line_count(), 2, "control: the Line needs more than two rows")
	assert_eq(label.get_visible_line_count(), 2, "two show")
	assert_eq(label.text_overrun_behavior, TextServer.OVERRUN_TRIM_ELLIPSIS, "cut with an ellipsis")
	var rows := label.get_line_count()
	label.visible_characters = 12
	assert_eq(label.get_line_count(), rows, "a few letters in, the rows are the whole Line's")
	assert_eq(label.get_character_bounds(60).size, Vector2.ZERO, "control: letter 60 is past the two rows")
	# Real time, as above: 60 letters at least, well short of the whole Line's 161 (1.6 s).
	OS.delay_msec(600)
	await wait_process_frames(1)
	assert_true(_shows_whole(), "whole, with the mark, once the second row is typed")
	_push(_key(KEY_ENTER))
	assert_eq(_shown_text(), "Line 2", "so a press shows the next Line")


# Rule 10: one tap is one press, though Godot also makes up a click from it.
func test_a_tap_is_one_press_and_its_made_up_click_is_taken_too() -> void:
	_start(_conversation())
	_push(_touch(0))
	_push(_click(true, true))
	assert_true(_shows_whole(), "whole after the tap")
	assert_eq(_shown_text(), LONG, "not the next Line: the made-up click didn't press")
	_push(_click(false, true))
	_push(_touch(0, false))
	assert_eq(unhandled, [] as Array[InputEvent], "nothing behind it saw any of them")


func test_the_controllers_a_is_one_press() -> void:
	var conversation := _conversation()
	conversation.lines[1].text = "Line 2"
	_start(conversation)
	_push(_pad(JOY_BUTTON_A)) # ui_accept and the main slot's binding both
	assert_true(_shows_whole())
	assert_eq(_shown_text(), LONG, "one press: still Line 1")
	_push(_pad(JOY_BUTTON_A, false))
	_push(_pad(JOY_BUTTON_A))
	assert_eq(_shown_text(), "Line 2")


func test_the_left_mouse_button_presses() -> void:
	_start(_conversation())
	_push(_click())
	assert_true(_shows_whole())
	_push(_click(false))
	assert_eq(unhandled, [] as Array[InputEvent], "the press and its release are its own")


func test_a_key_held_down_doesnt_press_again() -> void:
	var conversation := _conversation()
	conversation.lines[1].text = "Line 2"
	_start(conversation)
	_push(_key(KEY_ENTER))
	_push(_key(KEY_ENTER, true, true))
	assert_eq(_shown_text(), LONG, "the echo didn't show the next Line")
	assert_eq(unhandled, [] as Array[InputEvent], "nor reached past it")


# Edge case 7: Start does nothing, and nothing behind the view sees it, so the pause menu can't open.
func test_start_does_nothing_and_reaches_nothing() -> void:
	_start(_conversation())
	_push(_pad(JOY_BUTTON_START))
	assert_true(view.visible, "still showing")
	assert_false(_shows_whole(), "and not a press")
	assert_eq(unhandled, [] as Array[InputEvent], "the pause menu never sees it")


# Edge case 2: the press that ends it is spent on it: nothing behind it, the Controls included, sees it.
func test_the_press_that_ends_it_reaches_nothing_behind_it() -> void:
	_start(_conversation(1, ""))
	_push(_pad(JOY_BUTTON_A))
	assert_false(view.visible, "ended")
	assert_eq(unhandled, [] as Array[InputEvent], "the press went no further")


func test_the_lift_of_a_touch_it_took_is_its_own_even_after_it_closes() -> void:
	_start(_conversation(1, ""))
	_push(_touch(2)) # ends it
	assert_false(view.visible)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	_push(drag)
	_push(_touch(2, false))
	assert_eq(unhandled, [] as Array[InputEvent], "its drag and lift go nowhere")


# A release lost with the window's focus must not leave it waiting: it would take the next release of
# that button or finger from whoever follows it, and the Attack would never hear its slot let go.
func test_losing_focus_lets_go_of_the_touches_and_clicks_it_took() -> void:
	_start(_conversation())
	_push(_touch(1))
	_push(_click())
	view.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT) # their releases never come
	view.close()
	unhandled.clear()
	_push(_touch(1)) # the next touch and click, after it closed: the Controls' to follow
	_push(_click())
	_push(_touch(1, false))
	_push(_click(false))
	assert_eq(unhandled.size(), 4, "their releases go past it too")


# The thumb that started the Conversation landed before it showed: its follower, a Skill slot's button,
# still hears it lift, or it would hold that finger forever.
func test_a_touch_that_landed_before_it_showed_is_left_to_its_follower() -> void:
	_start(_conversation())
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	_push(drag)
	_push(_touch(0, false))
	assert_eq(unhandled.size(), 2, "its drag and lift go past")
	assert_false(_shows_whole(), "and press nothing")


func test_the_console_still_opens() -> void:
	_start(_conversation())
	_push(_key(KEY_QUOTELEFT))
	assert_true(Console.is_open(), "the back-quote key reached the Console")


# Rule 6 on touch: a tap on the Console's button, the touch and the click Godot makes up from it, is
# the Console's, not a press of the Conversation.
func test_a_tap_on_the_consoles_button_opens_the_console_and_presses_nothing() -> void:
	_start(_conversation())
	# Moved off the top centre, where GUT's own window covers it; moving its layer, not the button,
	# also checks that the Console reads the tap in the viewport's coordinates, not its layer's.
	Console.offset = Vector2(-200.0, 500.0)
	var button := Console.get_node("%Button") as Control
	var spot := button.get_global_transform_with_canvas() * (button.size / 2.0)
	var touch := _touch(0)
	touch.position = spot
	var click := _click(true, true)
	click.position = spot
	_push(touch)
	_push(click)
	_push(_lifted(click))
	_push(_lifted(touch))
	assert_true(Console.is_open(), "the tap reached the Console's button")
	assert_false(_shows_whole(), "and didn't show the whole Line")
	assert_eq(_shown_text(), LONG, "nor the next")


# Edge case 9 and the Console's contract: it has paused the game and restores the pause it found.
func test_while_the_console_is_open_no_conversation_starts_and_none_takes_input() -> void:
	Console._toggle_panel() # open
	assert_false(view.start(_conversation(), fox, bunny), "none starts")
	assert_false(view.visible)
	Console._toggle_panel() # close
	assert_false(get_tree().paused, "the Console restored the running game")
	_start(_conversation())
	Console._toggle_panel() # open, over the Conversation
	_push(_key(KEY_ESCAPE))
	assert_true(view.visible, "Escape is the Console's now, not the view's")


# Edge case 8: a Level change from the Console ends the Conversation; the game runs once it closes.
func test_closed_under_the_open_console_the_game_runs_once_it_closes() -> void:
	watch_signals(view)
	_start(_conversation())
	Console._toggle_panel() # open: it finds the game paused
	view.close()
	assert_false(view.visible, "closed at once")
	assert_signal_emitted(view, "ended", "the HUD can come back at once")
	assert_true(get_tree().paused, "not unpaused under the open Console")
	Console._toggle_panel() # close: it restores the pause it found
	await wait_process_frames(1)
	assert_false(get_tree().paused, "the game runs")


func test_listener_changes_how_the_one_not_speaking_looks() -> void:
	var left := view.get_node("PlayerPortrait") as TextureRect
	var right := view.get_node("VillagerPortrait") as TextureRect
	_start(_conversation())
	var rest_left := left.position
	var rest_right := right.position
	view.close()
	assert_eq(Console.execute("listener dim"), "listener dim")
	_start(_conversation()) # the fox speaks; the first Line shows its look at once
	assert_eq(left.modulate, Color.WHITE, "dim: the speaker as it is")
	assert_eq(right.modulate, ConversationView.DIMMED, "dim: the other darker")
	view.close()
	Console.execute("listener sink")
	_start(_conversation())
	assert_almost_eq(right.position.y, rest_right.y + 0.1 * right.size.y, 0.01, "sink: down a tenth of its height")
	assert_almost_eq(right.scale, Vector2.ONE * 0.9, Vector2.ONE * 0.001, "sink: smaller")
	assert_eq(left.scale, Vector2.ONE, "sink: the speaker as it is")
	view.close()
	Console.execute("listener pop")
	_start(_conversation())
	assert_almost_eq(left.position.y, rest_left.y - 0.04 * left.size.y, 0.01, "pop: the speaker up")
	assert_almost_eq(left.scale, Vector2.ONE * 1.06, Vector2.ONE * 0.001, "pop: bigger")
	assert_almost_eq(left.rotation_degrees, -3.0, 0.001, "pop: the fox tilts away from the centre")
	assert_almost_eq(right.scale, Vector2.ONE * 0.95, Vector2.ONE * 0.001, "pop: the other smaller")
	assert_eq(left.pivot_offset, left.size * Vector2(0.5, 0.9), "about the middle, near the bottom")
	view.close()
	Console.execute("listener none")
	_start(_conversation())
	assert_eq(right.modulate, Color.WHITE, "none: as it is")
	assert_eq(right.scale, Vector2.ONE)
	assert_eq(right.position, rest_right)


func test_listener_refuses_anything_else() -> void:
	assert_eq(Console.execute("listener"), "Usage: listener none|dim|sink|pop")
	assert_eq(Console.execute("listener grey"), "Usage: listener none|dim|sink|pop")
	assert_eq(Console.execute("listener dim sink"), "Usage: listener none|dim|sink|pop")
	assert_eq(view.listener, ConversationView.Listener.NONE, "unchanged")


# Rule 7, as in the sketch: the ribbon nearly the full width, each Portrait over its end and standing
# above it, the name tab on its top edge, the Line and the mark on it between the Portraits.
func test_the_portraits_stand_over_the_ribbons_ends_and_the_rest_sits_on_it() -> void:
	_start(_conversation())
	var stage := SafeArea.of(get_viewport())
	var ribbon := (view.get_node("Ribbon") as Control).get_rect()
	var left := (view.get_node("PlayerPortrait") as Control).get_rect()
	var right := (view.get_node("VillagerPortrait") as Control).get_rect()
	var tab := (view.get_node("NameTab") as Control).get_rect()
	assert_gt(ribbon.size.x, stage.size.x * 0.9, "nearly the full width")
	assert_almost_eq(ribbon.end.y, stage.end.y - 0.11 * stage.size.y, 0.5, "above the bottom")
	for portrait: Rect2 in [left, right]:
		assert_true(portrait.intersects(ribbon), "over the ribbon")
		assert_lt(portrait.position.y, ribbon.position.y, "standing above it")
	assert_lt(left.position.x, ribbon.position.x, "the fox over its left end")
	assert_gt(right.end.x, ribbon.end.x, "the Villager over its right end")
	assert_almost_eq(tab.end.y, stage.end.y - 0.38 * stage.size.y, 0.5, "the name tab on the ribbon's top edge")
	assert_gt(tab.end.y, ribbon.position.y, "its lower edge on the ribbon")
	var line := _label().get_rect()
	assert_true(ribbon.encloses(line), "the Line on the ribbon")
	assert_almost_eq(line.get_center().x, stage.get_center().x, 0.5, "centred between the Portraits")
