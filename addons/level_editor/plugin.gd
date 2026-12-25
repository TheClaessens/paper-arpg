@tool
extends EditorPlugin
## Puts the Level panel (.scratch/level-panel/spec.md) in a dock beside the 3D view.

const PANEL := preload("res://addons/level_editor/level_panel.tscn")

var _dock: EditorDock


func _enter_tree() -> void:
	var panel := PANEL.instantiate() as LevelPanel
	panel.undo_redo = get_undo_redo()
	scene_changed.connect(panel.show_scene)
	_dock = EditorDock.new()
	_dock.title = "Level"
	_dock.default_slot = EditorDock.DOCK_SLOT_RIGHT_UL
	_dock.add_child(panel)
	add_dock(_dock)
	panel.show_scene(EditorInterface.get_edited_scene_root())


func _exit_tree() -> void:
	remove_dock(_dock)
	_dock.queue_free()
