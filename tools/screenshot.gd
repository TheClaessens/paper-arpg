extends SceneTree
## Opens a scene, takes a screenshot, then runs each console command and screenshots again.
## Used to check a change visually without clicking through the game.
##
##   godot --path . --resolution 1280x720 --script res://tools/screenshot.gd -- \
##       res://scenes/game.tscn "level res://scenes/sandbox.tscn" "tp 16 7.5" "set pixelated 0"
##
## A step "action <name>" presses that input action (e.g. "action toggle_map"); a step "touch" taps
## the screen once, so touch counts as used; a step "pad" presses the controller's Guide button,
## bound to nothing, so a controller counts as used.
##
## Writes 0_start.png, 1_level-res___scenes_sandbox.tscn.png, 2_tp-16-7.5.png, ... to
## user://screenshots/ and prints each path.
## Needs a window (no --headless): headless runs render nothing.
## Keep project class names out of this file: a --script entry point compiles before
## autoloads exist, so naming them (DevConsole, Standee, ...) breaks compilation.

const SETTLE_FRAMES := 30 # time for the scene to load and animations to start
const COMMAND_FRAMES := 10


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Usage: --script res://tools/screenshot.gd -- <scene> [console command]...")
		quit(1)
		return
	change_scene_to_file(args[0])
	await _frames(SETTLE_FRAMES)
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	_shot("0_start")
	var console: Node = root.get_node("Console")
	for i in range(1, args.size()):
		if args[i].begins_with("action "): # presses an input action, e.g. "action toggle_map"
			var press := InputEventAction.new()
			press.action = args[i].trim_prefix("action ")
			press.pressed = true
			Input.parse_input_event(press)
		elif args[i] == "touch": # a finger lands and lifts at the corner, so touch counts as used
			for pressed: bool in [true, false]:
				var tap := InputEventScreenTouch.new()
				tap.pressed = pressed
				Input.parse_input_event(tap)
		elif args[i] == "pad":
			for pressed: bool in [true, false]:
				var button := InputEventJoypadButton.new()
				button.button_index = JOY_BUTTON_GUIDE
				button.pressed = pressed
				Input.parse_input_event(button)
		else:
			print("> %s\n%s" % [args[i], console.call("execute", args[i])])
		await _frames(COMMAND_FRAMES)
		_shot("%d_%s" % [i, args[i].to_lower().replace(" ", "-").validate_filename()]) # a path's slashes too
	quit()


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _shot(name: String) -> void:
	var path := "user://screenshots/%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("screenshot: ", ProjectSettings.globalize_path(path))
