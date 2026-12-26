class_name LoadAhead
extends RefCounted
## Loads what comes next while the player still looks at what comes before it, on another thread, so that
## changing to it doesn't freeze the game. The title screen loads the Act while its menu shows, and the game
## scene loads the next Level while the player is in this one.
## It holds only what was last wanted: two Levels' art at a time, not a whole Act's.

## Whether want() waits for each file. Only without a screen, as in the tests: that renderer keeps its list of
## meshes for one thread, and loses some when a scene is loaded while the game makes others.
static var waits := DisplayServer.get_name() == "headless"

static var _wanted: PackedStringArray = [] # the files being loaded, or loaded
static var _taken: Dictionary[String, Resource] = {} # what take() already gave, by file
static var _dropped: PackedStringArray = [] # files still being loaded that nothing wants any more
static var _changing := false # change_scene() waits for its scene


## Starts loading `files`, and lets go of any other. A file already here stays; one the game doesn't have is
## left out.
static func want(files: PackedStringArray) -> void:
	for file in _wanted.duplicate():
		if not file in files:
			_wanted.erase(file)
			if not _taken.erase(file):
				_dropped.append(file)
	for file in files:
		if file in _dropped:
			_dropped.erase(file)
			_wanted.append(file)
		elif not file in _wanted and ResourceLoader.exists(file):
			if ResourceLoader.load_threaded_request(file) == OK:
				_wanted.append(file)
				if waits:
					take(file)
	# A load can't be called off, only collected once it is done.
	for file in _dropped.duplicate():
		if _is_done(file):
			ResourceLoader.load_threaded_get(file)
			_dropped.erase(file)


## The resource in `file`. Freezes the game until it is loaded, if it isn't: see is_ready().
static func take(file: String) -> Resource:
	if not file in _wanted:
		return load(file)
	if not file in _taken:
		_taken[file] = ResourceLoader.load_threaded_get(file)
	return _taken[file]


## All that is wanted and loaded already.
static func loaded() -> Array[Resource]:
	var resources: Array[Resource] = []
	for file in _wanted:
		if file in _taken or _is_done(file):
			resources.append(take(file))
	return resources


## Whether all that is wanted is loaded, so take() gives it at once.
static func is_ready() -> bool:
	for file in _wanted:
		if not file in _taken and not _is_done(file):
			return false
	return true


## Changes to the scene in `file` once all that is wanted is loaded. Until then the scene showing stands still
## and hears nothing: no other button, no Enemy still fighting. A second call before it changed does nothing.
static func change_scene(tree: SceneTree, file: String) -> void:
	if _changing:
		return
	_changing = true
	tree.paused = true
	tree.root.gui_disable_input = true
	if not file in _wanted:
		want([file])
	while not is_ready():
		await tree.process_frame
	_changing = false
	tree.paused = false
	tree.root.gui_disable_input = false
	tree.change_scene_to_packed(take(file) as PackedScene)


static func _is_done(file: String) -> bool:
	return ResourceLoader.load_threaded_get_status(file) != ResourceLoader.THREAD_LOAD_IN_PROGRESS
