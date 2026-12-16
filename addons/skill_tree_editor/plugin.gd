@tool
extends EditorPlugin
## The Skill tree tab (.scratch/skill-tree-authoring/spec.md) in the editor's main screen, beside
## 2D, 3D, Script and AssetLib. Opening a Skill tree file anywhere in the editor shows it there.

const TAB := preload("res://addons/skill_tree_editor/skill_tree_tab.tscn")

var _tab: SkillTreeTab


func _enter_tree() -> void:
	_tab = TAB.instantiate() as SkillTreeTab
	_tab.undo_redo = get_undo_redo()
	EditorInterface.get_editor_main_screen().add_child(_tab)
	_make_visible(false)


func _exit_tree() -> void:
	_tab.queue_free()


func _has_main_screen() -> bool:
	return true


func _make_visible(visible: bool) -> void:
	_tab.visible = visible


func _get_plugin_name() -> String:
	return "Skill tree"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon(&"GraphEdit", &"EditorIcons")


func _handles(object: Object) -> bool:
	return object is SkillTree


func _edit(object: Object) -> void:
	if object is SkillTree:
		_tab.open(object as SkillTree)


func _save_external_data() -> void:
	_tab.save()
