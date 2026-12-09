extends GutTest
## A Drop's look (props/drop.tscn): its Support's title, drawn on the window at the Drop's spot on
## the ground, wherever the pixelated view puts the world and however much it shrinks it.

const DropScene := preload("res://props/drop.tscn")


func test_the_look_is_on_the_window_where_the_pixelated_view_shows_the_drop() -> void:
	var view := SubViewportContainer.new() # a pixelated view, its world rendered at a quarter size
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
	var drop: Drop = DropScene.instantiate()
	drop.support = Player.PROOF_MODIFIERS["pierce"]
	drop.position = Vector3(1.0, 0.0, -0.5)
	world.add_child(drop)
	await wait_process_frames(2)
	var shown_at := view.position + camera.unproject_position(drop.position) * view.stretch_shrink
	assert_almost_eq((drop.get_node("Look/Place") as Control).position, shown_at, Vector2.ONE * 0.01)
	assert_eq((drop.get_node("Look") as CanvasLayer).custom_viewport, get_tree().root, "drawn on the window, outside the pixelated view")
	assert_eq((drop.get_node("Look/Place/Title/Row/Text") as Label).text, drop.support.title)
