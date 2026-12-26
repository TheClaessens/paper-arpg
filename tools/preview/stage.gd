extends SceneTree
## Plays a Preview's plan in the real game and writes its pictures, 30 a second, for tools/film_previews.sh:
##   godot --path . --resolution 1568x880 --fixed-fps 60 \
##       --script res://tools/preview/stage.gd -- <plan> <folder>
## A plan is a ConfigFile beside the film, such as skills/carrot_throw/previews/leftover_carrot.cfg:
##   [film]            level, spot (x and z), size (how much of the world shows, in metres of height),
##                     ahead (how far right of the player the middle is, in metres), skill (its title),
##                     node (its number in the `tree` command), also (such numbers of Nodes that count in
##                     both parts, for a Node that builds on them), luck (another number lands Carrot
##                     Rain's carrots elsewhere)
##   [without] [with]  the Skill first without its Node and then with it: seconds, enemies and steps. The
##                     Preview of a Skill itself, for the Learn screen, has only [without] and no node
## An enemy is [scene in characters/enemy, right, down, Health] and drops nothing. It stands still, or
## fights with a fifth value, true. A step is [second, command]: a command of the Console, or one of these.
## Right and down are metres on the screen, from the player or for a carrot from the spot.
##   use <right> <down>               uses the Skill that way
##   walk <right> <down> <seconds>    walks that way
##   carrot <right> <down>            a left-behind carrot lies there
##   end_ally                         the Ally loses all its Health
##   end_patch                        the Patch ends now
## From the moment the Node counts, its icon stands in the film's corner: no word to translate.
## Keep project class names out of this file (see tools/screenshot.gd).

const SAVING_AT_ONCE := 32 # pictures: more would only wait in memory, 5 MB each
const EVERY := 2 # the world moves 60 times a second, the film shows 30
const SETTLE := 30 # frames for a Level to stand before it is filmed
const RIGHT := Vector3(0.7071, 0, -0.7071) # the screen's directions on the ground: the camera never turns
const DOWN := Vector3(0.7071, 0, 0.7071)
const ABOVE := 0.8 # how far the middle of the film is above the ground, in metres: the numbers need room
const STAMP := 150.0 # the icon's size in the picture
const STAMP_AT := Vector2(32, 248) # and where: above the Rank, and in view in the lowest strip a panel shows

var _plan := ConfigFile.new()
var _folder := ""
var _written := 0
var _saving: Array[int] = [] # the pictures that Godot's worker threads save: packing a PNG takes long
var _unsaved := PackedStringArray() # those that could not be
var _player: Node3D
var _spot := Vector3.ZERO # where the player stands as a part begins
var _fighters: Array[Node3D] = [] # the Enemies that don't stand still
var _stamp: Control


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or _plan.load(args[0]) != OK:
		printerr("Usage: --script res://tools/preview/stage.gd -- <plan.cfg> <folder>")
		quit(1)
		return
	_folder = args[1]
	for part: String in ["without", "with"]:
		if _plan.has_section(part):
			await _film(part)
	for picture in _saving:
		WorkerThreadPool.wait_for_task_completion(picture)
	await process_frame # _save() hands in what it couldn't save a frame later
	print("%d pictures" % _written)
	if not _unsaved.is_empty():
		printerr("Not saved: ", ", ".join(_unsaved))
	quit(0 if _unsaved.is_empty() else 1)


func _film(part: String) -> void:
	await _set_stage(part)
	seed(_plan.get_value("film", "luck", 1) as int) # the same in both parts, and each time it is filmed
	for enemy in _fighters:
		enemy.set_physics_process(true)
	var steps: Array = _plan.get_value(part, "steps", [])
	var done := 0
	for frame in roundi((_plan.get_value(part, "seconds") as float) * 60.0):
		while done < steps.size() and (steps[done] as Array)[0] <= frame / 60.0:
			_do((steps[done] as Array)[1] as String)
			done += 1
		if frame % EVERY == 0:
			# Drawn by hand: macOS draws nothing in a window that others cover, and waiting for it would skip time.
			RenderingServer.force_draw(false)
			var picture := root.get_texture().get_image()
			if _saving.size() == SAVING_AT_ONCE:
				WorkerThreadPool.wait_for_task_completion(_saving.pop_front() as int)
			# High priority: of the project's four worker threads only one takes tasks of low priority.
			var path := _folder.path_join("%04d.png" % _written)
			_saving.append(WorkerThreadPool.add_task(_save.bind(picture, path), true))
			_written += 1
		await process_frame


func _save(picture: Image, path: String) -> void:
	picture.resize(784, 440, Image.INTERPOLATE_LANCZOS)
	if picture.save_png(path) != OK:
		(func() -> void: _unsaved.append(path)).call_deferred() # on the main thread


## A fresh game, so no Cooldown is left, with only the plan's Enemies in it, and the Node in or out.
func _set_stage(part: String) -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(SETTLE)
	_player = current_scene.get("player")
	(_player.get("satchel") as Object).set("critical_chance", 0.0) # luck would blur the comparison
	_console("level %s" % _plan.get_value("film", "level"))
	await _frames(2)
	# After the Level, which sets how much shows. A Hit shakes the camera by its offsets, so those stay free.
	var camera: Camera3D = current_scene.get("camera")
	camera.size = _plan.get_value("film", "size")
	camera.position += RIGHT * (_plan.get_value("film", "ahead", 0.0) as float) + Vector3.UP * ABOVE # it moves along with the player
	for body in current_scene.find_children("*", "CharacterBody3D", true, false):
		if body != _player:
			body.queue_free()
	var skill: String = _plan.get_value("film", "skill")
	var spot: Vector2 = _plan.get_value("film", "spot")
	_console("tp %s %s" % [spot.x, spot.y])
	_spot = _player.global_position
	_console("bar 2 %s" % skill.replace(" ", ""))
	# Set by hand and not invested: the Travel nodes on the way there would change the numbers too.
	var one := _skill_titled(skill)
	var counts: Array = _plan.get_value("film", "also", [])
	if part == "with":
		counts = counts + [_plan.get_value("film", "node")]
		_show_stamp(one)
	for number: int in counts:
		(one.get("ranks") as Dictionary)[(one.call("tree_nodes") as Array)[number - 1]] = 1
	_place_enemies(part)
	_hide_screen()
	await _frames(SETTLE)
	_hide_screen() # what the Level showed as it began


## Puts the part's Enemies around the player, all standing still until _film() lets the fighters go.
func _place_enemies(part: String) -> void:
	_fighters.clear()
	for enemy: Array in _plan.get_value(part, "enemies", []):
		var body: Node3D = (load("res://characters/enemy/%s.tscn" % enemy[0]) as PackedScene).instantiate()
		body.get_node("Health").set("max_health", enemy[3])
		_player.add_sibling(body)
		body.global_position = _spot + RIGHT * enemy[1] + DOWN * enemy[2]
		body.set_physics_process(false)
		if enemy.size() > 4 and enemy[4]:
			_fighters.append(body)
		body.set("has_dropped", true)


func _do(command: String) -> void:
	var words := command.split(" ")
	match words[0]:
		"use":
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
		"carrot":
			var carrot: Node3D = (load("res://skills/carrot_throw/left_behind_carrot.tscn") as PackedScene).instantiate()
			_player.add_sibling(carrot)
			carrot.global_position = _spot + RIGHT * words[1].to_float() + DOWN * words[2].to_float()
		"end_ally":
			for body in current_scene.find_children("*", "Ally", true, false):
				body.get_node("Health").call("damage", 9999.0)
		"end_patch":
			for patch in current_scene.find_children("*", "Patch", true, false):
				patch.call("end")
		_:
			_console(command)


func _console(command: String) -> void:
	print("> %s: %s" % [command, root.get_node("Console").call("execute", command)])


## Only the world is filmed: Health bars and numbers stand in it.
func _hide_screen() -> void:
	for layer: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		if not _stamp or layer != _stamp.get_parent():
			layer.visible = false


## The Node's icon on its Skill's colour, as on the Skill page.
func _show_stamp(skill: Node) -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	_stamp = (load("res://ui/sticker.tscn") as PackedScene).instantiate()
	_stamp.set("corner_radius", int(STAMP / 2.0))
	_stamp.position = STAMP_AT
	layer.add_child(_stamp)
	_stamp.size = Vector2.ONE * STAMP
	_stamp.call("paint_skill", skill)
	var picture: TextureRect = (load("res://ui/skill_picture.tscn") as PackedScene).instantiate()
	picture.texture = ((skill.call("tree_nodes") as Array)[(_plan.get_value("film", "node") as int) - 1] as Resource).get("icon")
	picture.position = Vector2.ONE * STAMP * 0.03
	picture.size = Vector2.ONE * STAMP * 0.94
	_stamp.add_child(picture)


func _skill_titled(title: String) -> Node:
	for one: Node in _player.get("skills"):
		if one.get("title") == title:
			return one
	return null


func _frames(count: int) -> void:
	for i in count:
		await process_frame
