extends SceneTree
## Prints every Appearance of the fox in the game and checks the prints, or measures what printing
## costs. Needs a window: a headless run draws nothing.
##
##   godot --path . --resolution 1728x972 --script res://tools/gear_prints.gd -- sheets [<piece.tres>]
##   godot --path . --resolution 1728x972 --script res://tools/gear_prints.gd -- measure
##
## sheets: for both treatments, saves user://gear/<style>_poses.png (a row of six poses per
## Appearance) and user://gear/<style>_portraits.png (a row of six Expressions per Headwear),
## and prints any print whose outer pixels aren't clear (alpha above 45), which would be cut off.
## It also saves the fully equipped fox's twelve prints at full size, user://gear/<style>_full_<n>.png:
## the poses in alphabetical order (gather, hit, idle, release, swing, walk), then the Expressions.
## A piece's path adds that GearPiece to the fox's GearBody first (the third hat's test).
## measure: prints memory at launch and after each of five rounds of eight changes, each change's
## time until it shows, the worst frame meanwhile, and frames without changes. On a fox without Gear
## (master), only its memory.
## Keep project class names out of this file (see screenshot.gd).

const CLEAR_ALPHA := 45

var _console: Node
var _looks: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(30)
	_console = root.get_node("Console")
	_console.call("execute", "talk")
	var player: Node = current_scene.get("player")
	_looks = player.get("appearance")
	if _looks == null: # a fox without Gear, as on master: its memory only
		await _frames(60)
		print("unmodified fox: %s" % _memory())
		quit()
		return
	if args.size() > 1:
		var body := (_looks.get("body") as Resource).duplicate()
		var pieces: Array = (body.get("pieces") as Array).duplicate()
		pieces.append(load(args[1]))
		body.set("pieces", pieces)
		_looks.set("body", body)
	await _frames(10)
	if args.is_empty() or args[0] == "sheets":
		await _sheets()
	else:
		await _measure()
	quit()


func _sheets() -> void:
	DirAccess.make_dir_recursive_absolute("user://gear")
	var catalogue: Array = _looks.call("catalogue")
	var hats: Array[String] = []
	for looks: Dictionary in catalogue:
		if not str(looks[0]) in hats:
			hats.append(str(looks[0]))
	var cut := 0
	var idle := Rect2i()
	for style: String in ["distinct", "exaggerated"]:
		await _run("gear style " + style)
		var poses: Array[Image] = []
		var faces: Array[Image] = []
		for looks: Dictionary in catalogue:
			await _wear(looks)
			for index in 6:
				poses.append(_texture(index).get_image())
			var used := (_looks.get("frames") as SpriteFrames).get_frame_texture(&"idle", 0).get_image().get_used_rect()
			idle = used if idle.size == Vector2i.ZERO else idle.merge(used)
			if str(looks[1]) == "none" and str(looks[2]) == "none": # one row of Portraits per hat
				for index in range(6, 12):
					faces.append(_texture(index).get_image())
		for image: Image in poses:
			if not _clear(image, true):
				cut += 1
		for image: Image in faces:
			if not _clear(image, false):
				cut += 1
		await _wear({0: "airmail", 1: "zombie", 2: "clockwork"})
		for index in 12:
			_texture(index).get_image().save_png("user://gear/%s_full_%d.png" % [style, index])
		_save_sheet(poses, 6, 0.25, "user://gear/%s_poses.png" % style)
		_save_sheet(faces, 6, 0.4, "user://gear/%s_portraits.png" % style)
		print("%s: %d pose prints, %d Portraits" % [style, poses.size(), faces.size()])
	print("prints cut at their edge: %d" % cut)
	var resolution: float = (_looks.get("body") as Resource).get("resolution")
	print("every Idle print fits Rect2(%s, %s) in print pixels" % [Vector2(idle.position) / resolution,
			Vector2(idle.size) / resolution])
	print("sheets: ", ProjectSettings.globalize_path("user://gear"))


func _measure() -> void:
	var looks := ["gear hat airmail", "gear paw zombie", "gear back clockwork", "gear style toggle",
			"gear hat none", "gear reset", "gear style toggle", "gear random"]
	await _frames(30)
	print("launch, printed: %s" % _memory())
	var times: Array[float] = []
	var worst := 0.0
	for round in 5:
		for command: String in looks:
			var started := Time.get_ticks_usec()
			var last := started
			var frames := 0
			var done := [false]
			var mark := func() -> void: done[0] = true
			_looks.connect("printed", mark, CONNECT_ONE_SHOT)
			_console.call("execute", command)
			while not done[0] and frames < 30: # a command that changes nothing prints nothing
				await process_frame
				var now := Time.get_ticks_usec()
				worst = maxf(worst, (now - last) / 1000.0)
				last = now
				frames += 1
			if not done[0]:
				_looks.disconnect("printed", mark)
				continue
			times.append((Time.get_ticks_usec() - started) / 1000.0)
			if round == 0:
				print("  %s: %.1f ms over %d frames" % [command, times[-1], frames])
		await _frames(10)
		print("after round %d: %s" % [round, _memory()])
	times.sort()
	print("changes: %d, median %.1f ms, slowest %.1f ms until shown; worst frame meanwhile %.1f ms" % [
			times.size(), times[times.size() / 2], times[-1], worst])
	# A burst of changes in one frame ends on the last: its Idle print matches one printed calmly.
	for command: String in ["gear hat none", "gear paw zombie", "gear style toggle", "gear hat postal",
			"gear back clockwork", "gear hat airmail", "gear paw none", "gear paw zombie"]:
		_console.call("execute", command)
	while _looks.get("_printing"):
		await process_frame
	var burst := _texture(2).get_image().get_data() # idle
	var after_burst: String = _console.call("execute", "gear")
	await _run("gear reset")
	await _run("gear hat airmail")
	await _run("gear paw zombie")
	await _run("gear back clockwork")
	print("a burst of 8 changes ends on the last (%s): %s" % [after_burst,
			_texture(2).get_image().get_data() == burst])
	var still := Time.get_ticks_usec()
	var steady := 0.0
	for frame in 120:
		var before := Time.get_ticks_usec()
		await process_frame
		steady = maxf(steady, (Time.get_ticks_usec() - before) / 1000.0)
	print("without changes: mean frame %.1f ms, worst %.1f ms" % [(Time.get_ticks_usec() - still) / 120000.0, steady])


# The process's memory footprint (macOS `footprint`, which counts GPU memory on Apple silicon),
# with the live objects, resources and nodes, which grow if prints pile up.
func _memory() -> String:
	var output := []
	OS.execute("footprint", [str(OS.get_process_id())], output)
	var footprint := "?"
	for line: String in str(output[0]).split("\n"):
		if "Footprint:" in line:
			footprint = line.get_slice("Footprint:", 1).strip_edges()
			break
	return "footprint %s, objects %d, resources %d, nodes %d" % [footprint,
			Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]


func _wear(looks: Dictionary) -> void:
	await _run("gear hat %s" % looks[0])
	await _run("gear paw %s" % looks[1])
	await _run("gear back %s" % looks[2])


# Runs a gear command and waits until its prints are done, if it changed anything.
func _run(command: String) -> void:
	var done := [false]
	var mark := func() -> void: done[0] = true
	_looks.connect("printed", mark, CONNECT_ONE_SHOT)
	_console.call("execute", command)
	for frame in 5:
		await process_frame
		if done[0]:
			return
	_looks.disconnect("printed", mark) # nothing changed


func _texture(index: int) -> Texture2D:
	if index < 6:
		var frames: SpriteFrames = _looks.get("frames")
		return frames.get_frame_texture(frames.get_animation_names()[index], 0)
	var portrait: Resource = _looks.get("portrait")
	return portrait.call("texture_for", index - 6)


# No outer pixel shows, but a pose's bottom row: its feet stand on it, where the Standee's slot is.
func _clear(image: Image, standing: bool) -> bool:
	var size := image.get_size()
	for x in size.x:
		if image.get_pixel(x, 0).a8 > CLEAR_ALPHA:
			return false
		if not standing and image.get_pixel(x, size.y - 1).a8 > CLEAR_ALPHA:
			return false
	for y in size.y:
		if image.get_pixel(0, y).a8 > CLEAR_ALPHA or image.get_pixel(size.x - 1, y).a8 > CLEAR_ALPHA:
			return false
	return true


func _save_sheet(images: Array[Image], columns: int, scale: float, path: String) -> void:
	if images.is_empty():
		return
	var cell := Vector2i(Vector2(images[0].get_size()) * scale)
	var rows := ceili(images.size() / float(columns))
	var sheet := Image.create_empty(cell.x * columns, cell.y * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("f3ead6"))
	for index in images.size():
		var image := images[index].duplicate() as Image
		image.clear_mipmaps()
		image.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		sheet.blend_rect(image, Rect2i(Vector2i.ZERO, cell), Vector2i(index % columns, index / columns) * cell)
	sheet.save_png(path)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
