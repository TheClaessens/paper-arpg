extends SceneTree
## Starts the bunny's Conversation in the game with six Lines, one per fox Expression, and saves a
## screenshot of each Line with the UI showing, then runs `gear style toggle` on that same Line and
## saves it again, so each Expression shows in both treatments. Needs a window.
##
##   godot --path . --resolution 1280x800 --script res://tools/expression_shots.gd -- <prefix> [command]...
##
## Writes user://screenshots/<prefix>_expression_<n>_<a|b>.png: a before the toggle, b after. Extra
## arguments run as console commands before the Conversation starts (e.g. "gear hat airmail").


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix := args[0] if not args.is_empty() else "baseline"
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(30)
	var console: Node = root.get_node("Console")
	print(console.call("execute", "talk"))
	for i in range(1, args.size()):
		print(console.call("execute", args[i]))
	await _frames(20)
	var game: Node = current_scene
	var bunny: Node = get_first_node_in_group(&"villagers")
	var conversation: Resource = (bunny.get("conversation") as Resource).duplicate(true)
	var lines: Array = conversation.get("lines")
	var line_script: Script = load("res://characters/villager/line.gd")
	lines.clear()
	for expression in 6:
		var line: Resource = line_script.call("new")
		line.set("player_expression", expression)
		line.set("text", "Expression %d" % expression)
		lines.append(line)
	bunny.set("conversation", conversation)
	game.call("_talk_to", bunny)
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var view: Node = game.get("conversation_view")
	for expression in 6:
		await _frames(40)
		await _shot("%s_expression_%d_a" % [prefix, expression])
		print(console.call("execute", "gear style toggle"))
		await _frames(3)
		await _shot("%s_expression_%d_b" % [prefix, expression])
		console.call("execute", "gear style toggle")
		view.call("_press") # the whole Line
		view.call("_press") # the next one
	quit()


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	var path := "user://screenshots/%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("screenshot: ", ProjectSettings.globalize_path(path))
