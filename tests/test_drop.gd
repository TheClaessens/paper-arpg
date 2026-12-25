extends GutTest
## A Drop's look (props/drop.tscn): its title, drawn on the window at the Drop's spot on
## the ground, wherever the pixelated view puts the world and however much it shrinks it; and which
## titles show when Drops lie close (Q44).

const DropScene := preload("res://props/drop.tscn")
const Fixture := preload("res://tests/fixture.gd")


func test_the_look_is_on_the_window_where_the_pixelated_view_shows_the_drop() -> void:
	var view := _pixelated_view()
	var world := view.get_child(0) as SubViewport
	var camera := world.get_child(0) as Camera3D
	var drop := _drop(world, Vector3(1.0, 0.0, -0.5))
	await wait_process_frames(2)
	var shown_at := view.position + camera.unproject_position(drop.position) * view.stretch_shrink
	assert_almost_eq((drop.get_node("Look/Place") as Control).position, shown_at, Vector2.ONE * 0.01)
	assert_eq((drop.get_node("Look") as CanvasLayer).custom_viewport, get_tree().root, "drawn on the window, outside the pixelated view")
	assert_eq((drop.get_node("Look/Place/Title/Row/Text") as Label).text, (drop.item as Stamp).title)


func test_drops_apart_all_show_their_titles() -> void:
	var titles: Array[Rect2] = [Rect2(0, 0, 100, 20), Rect2(300, 0, 100, 20)]
	var tokens: Array[Rect2] = [Rect2(35, 40, 30, 30), Rect2(335, 40, 30, 30)]
	assert_eq(Drop.shown_titles(titles, tokens), [true, true] as Array[bool])


func test_a_drop_stays_on_its_spot_when_the_view_is_scaled_to_fit_the_hud() -> void:
	var view := _pixelated_view()
	view.stretch_shrink = 1
	view.scale = Vector2(0.5, 0.5)
	var world := view.get_child(0) as SubViewport
	var camera := world.get_child(0) as Camera3D
	var drop := _drop(world, Vector3(1.0, 0.0, -0.5))
	await wait_process_frames(2)
	var spot := view.position + camera.unproject_position(drop.position) * view.scale
	assert_almost_eq((drop.get_node("Look/Place") as Control).position, spot, Vector2.ONE * 0.01)


func test_of_two_titles_that_overlap_the_nearer_drops_shows() -> void:
	var titles: Array[Rect2] = [Rect2(0, 0, 100, 20), Rect2(40, 10, 100, 20)]
	var tokens: Array[Rect2] = [Rect2(35, 40, 30, 30), Rect2(75, 50, 30, 30)]
	assert_eq(Drop.shown_titles(titles, tokens), [true, false] as Array[bool])


func test_a_title_over_another_drops_token_hides_even_for_the_nearer_drop() -> void:
	# The nearer Drop lies just below the other, so its title falls on the other's token.
	var titles: Array[Rect2] = [Rect2(0, 40, 100, 20), Rect2(0, 0, 100, 20)]
	var tokens: Array[Rect2] = [Rect2(35, 80, 30, 30), Rect2(35, 40, 30, 30)]
	assert_eq(Drop.shown_titles(titles, tokens), [false, true] as Array[bool])


func test_a_hidden_title_leaves_room_for_the_next_one() -> void:
	# Three in a row, each title over the next one's: the first and the third show.
	var titles: Array[Rect2] = [Rect2(0, 0, 100, 20), Rect2(60, 0, 100, 20), Rect2(120, 0, 100, 20)]
	var tokens: Array[Rect2] = [Rect2(35, 40, 30, 30), Rect2(95, 40, 30, 30), Rect2(155, 40, 30, 30)]
	assert_eq(Drop.shown_titles(titles, tokens), [true, false, true] as Array[bool])


func test_of_two_drops_side_by_side_the_one_nearer_the_character_keeps_its_title() -> void:
	var view := _pixelated_view()
	var world := view.get_child(0) as SubViewport
	# The camera looks at the ground at (0, 0, 0.23): the Character's spot.
	var farther := _drop(world, Vector3(0.6, 0.0, 0.23))
	var nearer := _drop(world, Vector3(0.0, 0.0, 0.23))
	await wait_process_frames(3)
	assert_true((nearer.get_node("Look/Place/Title") as Control).visible)
	assert_false((farther.get_node("Look/Place/Title") as Control).visible, "its title would cover the nearer one's")


func test_a_drop_behind_a_wall_fades_and_one_in_the_open_does_not() -> void:
	var view := _pixelated_view()
	var world := view.get_child(0) as SubViewport
	var behind := _drop(world, Vector3(0.0, 0.0, 0.0))
	var open := _drop(world, Vector3(3.0, 0.0, 0.0))
	# The view's world is the window's, so the fixture's walls stand in it.
	Fixture.wall_at(self, Vector3(0.0, 1.7, 1.0)) # on the camera's line of sight to `behind`
	Fixture.wall_at(self, Vector3(0.0, -0.5, 0.0), Vector3(10.0, 1.0, 10.0)) # the ground both lie on, its top at y 0: it hides neither
	await wait_physics_frames(3)
	assert_almost_eq((behind.get_node("Look/Place") as Control).modulate.a, Drop.FADED, 0.001)
	assert_eq((open.get_node("Look/Place") as Control).modulate.a, 1.0)


## A pixelated view, its world rendered at a quarter size, with a camera tilted down like the game's.
func _pixelated_view() -> SubViewportContainer:
	var view := SubViewportContainer.new()
	view.stretch = true
	view.stretch_shrink = 4
	view.position = Vector2(40.0, 30.0)
	view.size = Vector2(400.0, 200.0)
	add_child_autofree(view)
	var world := SubViewport.new()
	view.add_child(world)
	var camera := Camera3D.new() # tilted down like the game's
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.0
	camera.position = Vector3(0.0, 10.0, 6.0)
	camera.rotation_degrees.x = -60.0
	world.add_child(camera)
	return view


## A Drop of Pierce at `at` in `world`.
func _drop(world: SubViewport, at: Vector3) -> Drop:
	var drop: Drop = DropScene.instantiate()
	drop.item = Stamp.named(&"needle", 1)
	drop.position = at
	world.add_child(drop)
	return drop


func test_a_piece_with_a_socket_shows_it_and_brings_it() -> void:
	Appearance.forget_session()
	var player := Fixture.player(self)
	var piece := player.appearance.body.piece_called(&"zombie")
	for has_one: bool in [true, false]:
		var drop: Drop = DropScene.instantiate()
		drop.item = piece if has_one else player.appearance.body.piece_called(&"airmail")
		drop.has_socket = has_one
		drop.position = Vector3(9.0, 0.0, 9.0)
		add_child_autofree(drop)
		assert_eq((drop.get_node("Look/Place/Token/Sockets") as Control).visible, has_one)
		assert_eq((drop.get_node("Look/Place/Title/Row/Sockets") as Control).visible, has_one)
		drop.take(player)
		assert_eq(player.satchel.sockets(drop.item as GearPiece).size(), int(has_one))
	Appearance.forget_session()
