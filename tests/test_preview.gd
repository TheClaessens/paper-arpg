extends GutTest
## Shared playback in Skills, on the Skill page and in the recorded library.
@warning_ignore_start("unsafe_call_argument")

const Fixture := preload("res://tests/fixture.gd")
const PageScene := preload("res://ui/skill_page.tscn")
const PreviewScene := preload("res://ui/preview.tscn")
const Card := preload("res://tests/preview/card.ogv") # half a second long

var page: SkillPage
var player: Player
var had: Dictionary[TreeNode, VideoStream] = {} # what the Nodes a test gave a Preview had: they are the files' own


func before_each() -> void:
	player = Fixture.player(self)
	page = PageScene.instantiate()
	page.player = player
	var layer: CanvasLayer = add_child_autofree(CanvasLayer.new())
	layer.add_child(page)
	page.visible = true


func after_each() -> void:
	for node in had:
		node.preview = had[node]
	had.clear()


func _give(node: TreeNode, film: VideoStream = Card) -> void:
	had[node] = node.preview
	node.preview = film


func _press(node: TreeNode) -> void:
	for child in page.get_node("%Tree").get_children():
		var button := child as SkillNodeButton
		if button and button.node == node:
			button.pressed.emit()


func _film() -> VideoStreamPlayer:
	return page.get_node("%Preview/%Player")


func _shows() -> bool:
	return (page.get_node("%Preview") as Control).is_visible_in_tree()


func test_a_node_with_a_preview_plays_it_silently_in_place_of_its_icon() -> void:
	var fireball := Fixture.skill_titled(player, "Fireball")
	var node := fireball.tree_nodes()[0]
	_give(node)
	page.show_skill(fireball)
	assert_false(_film().is_playing(), "nothing plays before a Node is pressed")
	_press(node)
	assert_true(_shows())
	assert_true(_film().is_playing())
	assert_eq(_film().volume, 0.0)
	assert_false((page.get_node("%Seal") as Control).visible)
	_press(fireball.tree_nodes()[1])
	assert_false(_shows(), "a Node without one has none")
	assert_null(_film().stream)
	assert_true((page.get_node("%Seal") as Control).visible)


func test_it_starts_again_from_its_end() -> void:
	var fireball := Fixture.skill_titled(player, "Fireball")
	_give(fireball.tree_nodes()[0])
	page.show_skill(fireball)
	_press(fireball.tree_nodes()[0])
	var starts := 0
	var at := 0.0
	var until := Time.get_ticks_msec() + 5000 # far more than a slow machine needs
	while starts < 2 and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if _film().stream_position < at:
			starts += 1
		at = _film().stream_position
	assert_eq(starts, 2, "it plays a third time")


func test_out_of_view_its_film_is_let_go() -> void:
	var fireball := Fixture.skill_titled(player, "Fireball")
	_give(fireball.tree_nodes()[0])
	page.show_skill(fireball)
	_press(fireball.tree_nodes()[0])
	page.visible = false # as leaving the page or the menu does
	assert_null(_film().stream)
	page.visible = true
	assert_true(_film().is_playing(), "back in view it plays again")
	page.back()
	assert_null(_film().stream, "the panel closed")


func test_a_point_put_in_lets_it_play_on() -> void:
	var fireball := Fixture.skill_titled(player, "Fireball")
	var node := fireball.tree_nodes()[0]
	_give(node)
	player.build.points = 1
	page.show_skill(fireball)
	_press(node)
	await wait_seconds(0.2)
	var at := _film().stream_position
	assert_gt(at, 0.0)
	(page.get_node("%Invest") as Button).pressed.emit()
	assert_eq(fireball.rank(node), 1)
	assert_almost_eq(_film().stream_position, at, 0.1)


func test_it_covers_its_window_without_squeezing_the_film() -> void:
	var fireball := Fixture.skill_titled(player, "Fireball")
	_give(fireball.tree_nodes()[0])
	page.show_skill(fireball)
	_press(fireball.tree_nodes()[0])
	await wait_physics_frames(3)
	var window: Control = page.get_node("%Preview/%Window")
	assert_true(_film().get_rect().grow(0.5).encloses(Rect2(Vector2.ZERO, window.size)))
	assert_almost_eq(_film().size.aspect(), 784.0 / 440.0, 0.01, "the card's own shape")


func _standalone() -> Preview:
	page.hide()
	var layer: CanvasLayer = add_child_autofree(CanvasLayer.new())
	layer.layer = 129 # above the test runner
	var preview: Preview = PreviewScene.instantiate()
	preview.tappable = true
	layer.add_child(preview)
	return preview


func test_a_redraw_preserves_the_paused_frame_and_a_new_selection_restarts_it() -> void:
	var preview := _standalone()
	var film := preview.get_node("%Player") as VideoStreamPlayer
	var first := Resource.new()
	var second := Resource.new()
	preview.show_film(Card, "Rank 1", first)
	await wait_seconds(0.15)
	var at := film.stream_position
	assert_gt(at, 0.0)
	watch_signals(preview)
	preview.toggle_pause()
	preview.show_film(Card, "Rank 2", first)
	await wait_seconds(0.1)
	assert_true(film.paused)
	assert_eq(film.stream_position, at)
	assert_signal_emitted_with_parameters(preview, "pause_changed", [true])
	preview.toggle_pause()
	await wait_seconds(0.1)
	assert_gt(film.stream_position, at)
	preview.toggle_pause()
	preview.show_film(Card, "Rank 1", second)
	assert_false(film.paused)
	assert_lt(film.stream_position, at)


func test_a_discontinued_film_falls_back_and_only_retries_for_another_selection() -> void:
	var preview := _standalone()
	var film := preview.get_node("%Player") as VideoStreamPlayer
	var first := Resource.new()
	preview.show_film(Card, "", first)
	film.stop() # the decoder stopped before giving the Preview a frame
	await wait_process_frames(2)
	assert_false(preview.visible)
	assert_null(film.stream)
	preview.show_film(Card, "Rank 2", first)
	assert_false(preview.visible)
	var second := Resource.new()
	preview.show_film(Card, "", second)
	assert_true(preview.visible)
	assert_true(film.is_playing())


func test_a_drag_or_interrupted_tap_does_not_pause_the_film() -> void:
	var preview := _standalone()
	preview.show_film(Card, "")
	var film := preview.get_node("%Player") as VideoStreamPlayer
	var point := preview.get_global_rect().get_center()
	Fixture.finger(self, point, true, true)
	Fixture.finger_moves(self, point + Vector2(18, 0), Vector2(18, 0), true)
	Fixture.finger(self, point, false, true)
	assert_false(film.paused, "returning to the starting point still ends a drag")
	for interruption: int in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		Fixture.finger(self, point, true, true)
		preview.notification(interruption)
		Fixture.finger(self, point, false, true)
		assert_false(film.paused)
	Fixture.finger(self, point, true, true)
	Console._toggle_panel()
	Console._toggle_panel()
	Fixture.finger(self, point, false, true)
	assert_false(film.paused)
	Fixture.finger(self, point, true, true)
	Fixture.finger(self, point, false, true)
	assert_true(film.paused)


## A phone's screen is 648 units high, less the margins and the strip along its bottom edge. Every Node that
## is neither a Socket nor a Travel node, not open and open, with Controller hints under the panel and
## without.
func test_every_big_nodes_text_and_buttons_fit_under_a_preview() -> void:
	var panel: Control = page.get_node("%Panel")
	var body: Control = panel.get_node("Body")
	(page.get_node("%Content") as Control).size = Vector2(1232, 566)
	for skill: Skill in player.get_node("Skills").get_children():
		page.show_skill(skill)
		for node: TreeNode in skill.tree_nodes():
			if node.is_socket or node.is_travel:
				continue
			_give(node)
			for device: InputDevice.Device in [InputDevice.Device.TOUCH, InputDevice.Device.CONTROLLER]:
				page.show_device(device)
				_press(node)
				await wait_process_frames(2)
				var needs := body.get_combined_minimum_size().y
				var room := panel.size.y - 40.0
				assert_lte(needs, room, "%s, %s, device %d" % [skill.title, node.title, device])
				for said: Label in page.get_node("%Numbers").get_children():
					assert_eq(said.get_line_count(), 1, said.text)
					assert_lte(said.size.x, body.size.x, said.text)
				if device == InputDevice.Device.TOUCH:
					assert_gte((page.get_node("%Preview") as Control).size.y, 100.0, "room to watch " + node.title)


func test_the_briar_post_films_start_silently_and_advance_in_the_menu_player() -> void:
	var preview := _standalone()
	var film: VideoStreamPlayer = preview.get_node("%Player")
	var scenes := ["attack", "fireball", "burrow", "carrot_patch", "carrot_rain", "carrot_throw", "sprout"]
	var seen: Array[VideoStream] = []
	for key: String in scenes:
		var file := "res://skills/%s/%s.tscn" % [key, key]
		var skill := (load(file) as PackedScene).instantiate() as Skill
		var recordings: Array[VideoStream] = [skill.preview]
		for node in skill.tree_nodes():
			if node.preview:
				recordings.append(node.preview)
		for recording in recordings:
			assert_not_null(recording, file)
			if not recording:
				continue
			preview.show_film(recording, "", skill)
			await wait_process_frames(4)
			assert_true(film.is_playing(), recording.resource_path)
			assert_gt(film.stream_position, 0.0, recording.resource_path)
			assert_eq(film.volume, 0.0)
			if recording not in seen:
				seen.append(recording)
		skill.free()
	assert_gte(seen.size(), 32, "seven Skills and twenty-five Nodes")
	preview.hide()
	assert_null(film.stream)
