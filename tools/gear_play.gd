extends SceneTree
## Plays the fox through every pose in the game wearing an Appearance, and saves an enlarged crop
## around its Standee after each step: idle and walking both ways, holding Fireball's Aim in both
## treatments, tapping Fireball, swinging, taking a Hit, falling, and a Level change. Needs a window.
##
##   godot --path . --resolution 1728x972 --script res://tools/gear_play.gd -- <prefix> [command]...
##
## Commands run first (e.g. "gear hat airmail"). Writes user://screenshots/<prefix>_<n>_<step>.png.
## Keep project class names out of this file (see screenshot.gd).

const CROP := Vector2i(300, 260) # around the fox, in screen pixels at 1728 x 972
const ENLARGE := 2

var _prefix := ""
var _shots := 0
var _player: Node3D
var _console: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_prefix = args[0] if not args.is_empty() else "play"
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(30)
	_console = root.get_node("Console")
	_player = current_scene.get("player")
	print(_console.call("execute", "level res://scenes/sandbox.tscn"))
	print(_console.call("execute", "immortal"))
	for i in range(1, args.size()):
		print(_console.call("execute", args[i]))
	await _frames(10)
	await _shot("idle_right")
	for side: String in ["right", "left"]:
		Input.action_press("move_" + side)
		await _frames(20)
		await _shot("walk_" + side)
		Input.action_release("move_" + side)
		await _frames(10)
	await _shot("idle_left")
	# Holding Fireball's Aim to the right shows the Gather; the treatment switches while it is held.
	var fireball: Object = _player.call("skill_named", "Fireball")
	_player.call("show_aim", fireball, Vector3(2.0, 0.0, 0.0), false)
	await _frames(5)
	await _shot("gather_" + _style())
	print(_console.call("execute", "gear style toggle"))
	await _frames(3)
	await _shot("gather_" + _style())
	print(_console.call("execute", "gear style toggle"))
	await _frames(3)
	_player.call("hide_aim")
	print(_console.call("execute", "activate 2 2 0"))
	await _frames(4)
	await _shot("release")
	await _frames(30)
	print(_console.call("execute", "activate 1 2 0"))
	await _frames(4)
	await _shot("swing")
	await _frames(30)
	# `damage` takes Health without a Hit's feedback: rock the Standee as a Hit does.
	var standee: Node = _player.get_node("Standee")
	standee.call("flash", 0.08)
	standee.call("recoil", 0.3)
	await _frames(4)
	await _shot("hit")
	await _frames(30)
	print(_console.call("execute", "immortal"))
	print(_console.call("execute", "damage 1000"))
	await _frames(30)
	await _shot("falling")
	await _frames(12)
	await _shot("sinking")
	await _frames(8)
	await _shot("sunk")
	await _frames(122)
	print(_console.call("execute", "dungeon 7"))
	await _frames(20)
	await _shot("new_level")
	quit()


func _style() -> String:
	var looks: Node = _player.get("appearance")
	if looks == null: # a fox without Gear, as on master
		return "unmodified"
	return "exaggerated" if looks.call("is_exaggerated") else "distinct"


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _shot(step: String) -> void:
	_hide_ui(root)
	await process_frame
	var view := _player.get_viewport() # the pixelated view, stretched over the window
	var window := root.get_texture().get_image()
	var on_view := view.get_camera_3d().unproject_position(_player.global_position + Vector3.UP * 0.5)
	var at := Vector2i(on_view * Vector2(window.get_size()) / Vector2(view.get_visible_rect().size))
	var area := Rect2i(at - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, window.get_size()))
	var crop := window.get_region(area)
	crop.resize(area.size.x * ENLARGE, area.size.y * ENLARGE, Image.INTERPOLATE_NEAREST)
	var path := "user://screenshots/%s_%d_%s.png" % [_prefix, _shots, step]
	_shots += 1
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	crop.save_png(path)
	print("screenshot: ", ProjectSettings.globalize_path(path))


func _hide_ui(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).hide()
		elif child.has_method(&"set_visible") and child.get_class() == "Label3D":
			child.set(&"visible", false)
		_hide_ui(child)
