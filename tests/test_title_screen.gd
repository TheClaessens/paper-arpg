extends GutTest
## The title screen and the Class screen (.scratch/first-act/spec.md, rules 1 to 3).

const TITLE_SCREEN := preload("res://ui/title_screen.tscn")


func before_each() -> void:
	await wait_process_frames(1) # or what the test file before this one leaves behind takes the input


func test_the_game_opens_on_the_title_screen() -> void:
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene")
	assert_eq((load(main_scene) as PackedScene).resource_path, TITLE_SCREEN.resource_path)
	assert_true(ResourceLoader.exists(TitleScreen.ACT))
	assert_true(ResourceLoader.exists(TitleScreen.DUNGEON))


func test_start_leads_to_the_class_screen_and_cancel_back() -> void:
	var screen: TitleScreen = TITLE_SCREEN.instantiate()
	add_child_autofree(screen)
	var title: Control = screen.get_node("%TitlePage")
	var classes: Control = screen.get_node("%ClassPage")
	assert_true(title.visible)
	assert_false(classes.visible)
	assert_true((screen.get_node("%Start") as Button).has_focus(), "ready for a controller")
	(screen.get_node("%Start") as Button).pressed.emit()
	assert_false(title.visible)
	assert_true(classes.visible)
	assert_true((screen.get_node("%SetOut") as Button).has_focus())
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	get_viewport().push_input(cancel)
	assert_true(title.visible, "back on the title")


# As the pause menu does: the outline shows after a button, and stays hidden after a tap.
func test_focus_shows_after_a_button_and_hides_after_a_tap() -> void:
	var screen: TitleScreen = TITLE_SCREEN.instantiate()
	add_child_autofree(screen)
	var set_out: Button = screen.get_node("%SetOut")
	screen._input(InputEventJoypadButton.new())
	screen.show_classes()
	assert_true(set_out.has_focus(true))
	screen.show_title()
	screen._input(InputEventScreenTouch.new())
	screen.show_classes()
	assert_false(set_out.has_focus(true))
	assert_true(set_out.has_focus())
