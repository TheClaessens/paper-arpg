@tool
class_name LevelPanel
extends VBoxContainer
## The Level panel (.scratch/level-panel/spec.md): finishes the Level that is open in the editor, and plays
## it.

const PLAYER := "res://addons/level_editor/play_level.tscn"
const PIECES := "_pieces.tscn"

## The editor's undo history, given by the plugin.
var undo_redo: EditorUndoRedoManager

var _scene: Node # the scene open in the editor, or null

@onready var _name: Label = %SceneName
@onready var _finish: Button = %Finish
@onready var _play: Button = %Play
@onready var _result: Label = %Result


func _ready() -> void:
	_finish.pressed.connect(_on_finish)
	_play.pressed.connect(_on_play)
	show_scene(_scene)


## Turns to `scene`, now open in the editor, or null.
func show_scene(scene: Node) -> void:
	_scene = scene
	if not is_node_ready():
		return
	var pieces := _is_pieces()
	var level := _tiles() != null
	_name.text = scene.scene_file_path.get_file() if level or pieces else "Open a Level to start."
	_finish.disabled = not (level or pieces)
	_play.disabled = not level
	_result.text = ""


func _tiles() -> GridMap:
	return _scene.get_node_or_null(^"NavigationRegion3D/Tiles") as GridMap if _scene else null


func _is_pieces() -> bool:
	return _scene != null and _scene.scene_file_path.ends_with(PIECES)


func _on_finish() -> void:
	if _scene.scene_file_path.is_empty():
		_result.text = "Save the scene first."
		return
	if _is_pieces():
		EditorInterface.save_scene()
		_result.text = _fold(_scene.scene_file_path)
		return
	var lines := PackedStringArray()
	lines.append("Walls: %d tiles changed." % _build_walls())
	lines.append(_bake())
	var pieces := _scene.scene_file_path.replace(".tscn", PIECES)
	if ResourceLoader.exists(pieces):
		lines.append(_fold(pieces))
	EditorInterface.save_scene()
	_result.text = "\n".join(lines)


func _build_walls() -> int:
	var tiles := _tiles()
	var water: Array[Vector2i] = []
	var pond := _scene.get_node_or_null(^"Pond")
	if pond:
		water.assign(pond.get(&"cells") as Array)
	var changes := LevelWalls.changes(tiles, water)
	if changes.is_empty():
		return 0
	undo_redo.create_action("Build the Level's walls", UndoRedo.MERGE_DISABLE, _scene)
	for cell in changes:
		var now := changes[cell]
		undo_redo.add_do_method(tiles, &"set_cell_item", cell, now.x, now.y)
		var before := tiles.get_cell_item(cell)
		var turned := maxi(0, tiles.get_cell_item_orientation(cell))
		undo_redo.add_undo_method(tiles, &"set_cell_item", cell, before, turned)
	undo_redo.commit_action()
	return changes.size()


func _bake() -> String:
	var region := _scene.get_node(^"NavigationRegion3D") as NavigationRegion3D
	var path := _scene.scene_file_path.replace(".tscn", "_navmesh.tres")
	var error := LevelNavmesh.bake_to(region, _tiles(), path)
	return "Where Enemies walk: %s." % ("done" if error == OK else error_string(error))


func _fold(pieces: String) -> String:
	# Loaded past the cache: the editor may hold it as it was before the last save.
	var scene := ResourceLoader.load(pieces, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var rooms := scene.instantiate() as Node3D
	add_child(rooms) # in the tree, so its models know where they are
	var folded := SceneryFold.fold(rooms, pieces)
	rooms.free()
	return "Painted scenery: %s." % ("done" if folded else "failed, see the Output")


func _on_play() -> void:
	if _scene.scene_file_path.is_empty():
		_result.text = "Save the scene first."
		return
	EditorInterface.save_scene()
	OS.set_environment("PLAY_LEVEL", _scene.scene_file_path) # the game it starts inherits it
	EditorInterface.play_custom_scene(PLAYER)
