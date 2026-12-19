extends GutTest
## The fox's Appearance in the running game: a change shows in a paused view without leaving it, and
## the Appearance outlasts Level changes and the restart after a defeat.

var game: Game


func before_each() -> void:
	var main_scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene") as String)
	game = main_scene.instantiate()
	game.seeds.seed = 1
	add_child_autofree(game)
	await wait_physics_frames(1)


func after_each() -> void:
	Appearance.forget_session()
	if Console.is_open():
		Console._toggle_panel()
	get_tree().paused = false


func test_a_change_during_a_conversation_keeps_its_line_its_expressions_and_the_pause() -> void:
	var conversation := Conversation.new()
	for text: String in ["One", "Two"]:
		var line := Line.new()
		line.text = text
		line.player_expression = Portrait.ExpressionId.SURPRISED
		conversation.lines.append(line)
	assert_true(game.conversation_view.start(conversation, game.player.portrait, null))
	var face := game.conversation_view.get_node("PlayerPortrait") as TextureRect
	var shown := face.texture
	var text := (game.conversation_view.find_children("*", "Label", true, false)
			.filter(func(label: Label) -> bool: return label.text == "One"))
	assert_eq(text.size(), 1, "control: the first Line shows")
	for command: String in ["gear hat airmail", "gear style toggle", "gear style toggle", "gear random", "gear reset"]:
		Console.execute(command)
		await wait_process_frames(1)
		assert_true(game.conversation_view.visible, command)
		assert_true(get_tree().paused, command)
		assert_same(face.texture, shown, command + ": the same Expression, drawn anew")
		assert_eq((text[0] as Label).text, "One", command + ": the same Line")
	assert_same(shown, game.player.portrait.texture_for(Portrait.ExpressionId.SURPRISED))


func test_a_change_in_the_pause_menu_keeps_it_open_on_the_fox() -> void:
	game.pause_menu.open()
	var card := (game.pause_menu.get_node("%Card/Picture") as StandeePicture).standee
	assert_same(card.frames, game.player.appearance.frames, "the card's Standee wears the fox's own prints")
	Console.execute("gear back clockwork")
	Console.execute("gear style toggle")
	await wait_process_frames(1)
	assert_true(get_tree().paused)
	assert_true((game.pause_menu.get_node("Menu") as Control).visible, "the menu stays open")
	assert_same(card.frames, game.player.appearance.frames)


func test_the_appearance_outlasts_level_changes_and_the_restart_after_a_defeat() -> void:
	Console.execute("gear hat none")
	Console.execute("gear paw zombie")
	Console.execute("gear style distinct")
	var frames := game.player.appearance.frames
	for command: String in ["dungeon 7", "talk", "level res://scenes/sandbox.tscn"]:
		Console.execute(command)
		assert_eq(Console.execute("gear"), "gear: hat none, paw zombie, back none, style distinct", command)
	game._restart_level()
	assert_eq(Console.execute("gear"), "gear: hat none, paw zombie, back none, style distinct", "the restart")
	assert_same((game.player.get_node("Standee") as Standee).frames, frames)
