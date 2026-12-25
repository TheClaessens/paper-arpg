extends SceneTree
## Plays a Preview's plan in the real game and writes its pictures, 30 a second, for tools/film_previews.sh:
##   godot --path . --resolution 1568x880 --fixed-fps 60 \
##       --script res://tools/preview/stage.gd -- <plan> <folder>
## A plan is a ConfigFile beside the film, such as skills/carrot_throw/previews/rapid_carrots.cfg:
##   [film]            level, spot (x and z), size (how much of the world shows, in metres of height),
##                     ahead (how far right of the player the middle is, in metres), skill (its title),
##                     node (its number in the `tree` command)
##   [without] [with]  the Skill first without its Node and then with it: seconds, enemies and steps
## An enemy is [scene in characters/enemy, right, down, Health] and stands still and drops nothing. A step is
## [second, command]: a command of the Console, or one of these. Right and down are metres on the screen
## from the spot.
##   throw <right> <down>             uses the Skill that way
##   walk <right> <down> <seconds>    walks that way
## From the moment the Node counts, its icon stands in the film's corner: no word to translate.
## Keep project class names out of this file (see tools/screenshot.gd).

const EVERY := 2 # the world moves 60 times a second, the film shows 30
const SETTLE := 30 # frames for a Level to stand before it is filmed
const RIGHT := Vector3(0.7071, 0, -0.7071) # the screen's directions on the ground: the camera never turns
const DOWN := Vector3(0.7071, 0, 0.7071)
const ABOVE := 0.8 # how far the middle of the film is above the ground, in metres: the numbers need room
const STAMP := 150.0 # the icon's size in the picture
const STAMP_AT := Vector2(32, 120) # and where: the panel may cut off a strip above it

var _plan := ConfigFile.new()
var _folder := ""
var _written := 0
var _player: Node3D
var _stamp: Control


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or _plan.load(args[0]) != OK:
		printerr("Usage: --script res://tools/preview/stage.gd -- <plan.cfg> <folder>")
		quit(1)
		return
	_folder = args[1]
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(SETTLE)
	_player = current_scene.get("player")
	(_player.get("satchel") as Object).set("critical_chance", 0.0) # luck would blur the comparison
	for part: String in ["without", "with"]:
		await _film(part)
	print("%d pictures" % _written)
	quit()


func _film(part: String) -> void:
	await _set_stage(part)
	var steps: Array = _plan.get_value(part, "steps", [])
	var done := 0
	for frame in roundi((_plan.get_value(part, "seconds") as float) * 60.0):
		while done < steps.size() and (steps[done] as Array)[0] <= frame / 60.0:
			_do((steps[done] as Array)[1] as String)
			done += 1
		if frame % EVERY == 0:
			await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			picture.resize(784, 440, Image.INTERPOLATE_LANCZOS)
			picture.save_png(_folder.path_join("%04d.png" % _written))
			_written += 1
		await process_frame


## A fresh Level with only the plan's Enemies in it, and the Node in or out.
func _set_stage(part: String) -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)
	_console("level %s" % _plan.get_value("film", "level"))
	await _frames(2)
	# After the Level, which sets how much shows. A Hit shakes the camera by its offsets, so those stay free.
	var camera: Camera3D = current_scene.get("camera")
	camera.size = _plan.get_value("film", "size")
	if part == "without": # the camera moves along with the player
		camera.position += RIGHT * (_plan.get_value("film", "ahead", 0.0) as float) + Vector3.UP * ABOVE
	for body in current_scene.find_children("*", "CharacterBody3D", true, false):
		if body != _player:
			body.queue_free()
	var skill: String = _plan.get_value("film", "skill")
	var word := skill.replace(" ", "")
	var spot: Vector2 = _plan.get_value("film", "spot")
	_console("tp %s %s" % [spot.x, spot.y])
	_console("bar 2 %s" % word)
	if part == "with":
		_console("grant 1")
		_console("invest %s %d" % [word, _plan.get_value("film", "node")])
		_show_stamp(skill)
	for enemy: Array in _plan.get_value(part, "enemies", []):
		var body: Node3D = (load("res://characters/enemy/%s.tscn" % enemy[0]) as PackedScene).instantiate()
		body.get_node("Health").set("max_health", enemy[3])
		_player.add_sibling(body)
		body.global_position = _player.global_position + RIGHT * enemy[1] + DOWN * enemy[2]
		body.set_physics_process(false)
		body.set("has_dropped", true)
	_hide_screen()
	await _frames(SETTLE)
	_hide_screen() # what the Level showed as it began


func _do(command: String) -> void:
	var words := command.split(" ")
	match words[0]:
		"throw":
			var way := RIGHT * words[1].to_float() + DOWN * words[2].to_float()
			_console("activate 2 %s %s" % [way.x, way.z])
		"walk":
			var way := Vector2(words[1].to_float(), words[2].to_float()).normalized()
			var held: Array[StringName] = [&"move_right" if way.x > 0 else &"move_left", &"move_down" if way.y > 0 else &"move_up"]
			Input.action_press(held[0], absf(way.x))
			Input.action_press(held[1], absf(way.y))
			await _frames(roundi(words[3].to_float() * 60.0))
			for action in held:
				Input.action_release(action)
		_:
			_console(command)


## Says a command to the Console, and what it answers.
func _console(command: String) -> void:
	print("> %s: %s" % [command, root.get_node("Console").call("execute", command)])


## Only the world is filmed: Health bars and numbers stand in it.
func _hide_screen() -> void:
	for layer: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		if not _stamp or layer != _stamp.get_parent():
			layer.visible = false


## The Node's icon on its Skill's colour, as on the Skill page.
func _show_stamp(title: String) -> void:
	var skill: Node
	for one: Node in _player.get("skills"):
		if one.get("title") == title:
			skill = one
	var nodes: Array = skill.call("tree_nodes")
	var layer := CanvasLayer.new()
	root.add_child(layer)
	_stamp = (load("res://ui/sticker.tscn") as PackedScene).instantiate()
	_stamp.set("corner_radius", int(STAMP / 2.0))
	_stamp.position = STAMP_AT
	layer.add_child(_stamp)
	_stamp.size = Vector2.ONE * STAMP
	_stamp.call("paint_skill", skill)
	var icon := TextureRect.new()
	icon.texture = (nodes[(_plan.get_value("film", "node") as int) - 1] as Resource).get("icon")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2.ONE * STAMP * 0.2
	icon.size = Vector2.ONE * STAMP * 0.6
	_stamp.add_child(icon)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
