extends GutTest
## A Node's Preview in its panel on the Skill page (.scratch/node-previews/spec.md).
@warning_ignore_start("unsafe_call_argument")

const Fixture := preload("res://tests/fixture.gd")
const PageScene := preload("res://ui/skill_page.tscn")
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
