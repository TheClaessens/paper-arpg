@tool
class_name SkillTreeTab
extends VBoxContainer
## The Skill tree tab (.scratch/skill-tree-authoring/spec.md): one Skill tree file drawn as plain
## editor boxes, the Skill first and fixed at the origin. Dragging places a Node, dragging from a
## right edge to a left edge adds a Connection, and the number on a line sets its points. Every
## change goes through the editor's undo history; the Inspector edits the rest of a Node.

## Every box's size. A Node's `position` is its box's centre, as the Skill page draws it.
const BOX := Vector2(200.0, 72.0)
const SKILL := &"Skill" # the root box's name
const NEW_TREE := 1_000_000 # the picker's "New tree…", past any tree file's id

## The editor's undo history, handed over by the plugin.
var undo_redo: EditorUndoRedoManager

var _tree: SkillTree
var _user_names := PackedStringArray() # of the Skills using it
var _changed := false # since the tree file was last saved
var _listed: Array[String] = [] # the picker's tree files, by item id
var _points: Array[Array] = [] # [the number's GraphElement, the Connection, the Node it goes into]

@onready var _graph: GraphEdit = %Graph
@onready var _picker: MenuButton = %Picker
@onready var _used_by: Label = %UsedBy
@onready var _new_dialog: EditorFileDialog = %NewDialog


func _ready() -> void:
	_picker.about_to_popup.connect(_list_trees)
	_picker.get_popup().id_pressed.connect(_on_picked)
	(%AddNode as Button).pressed.connect(_add.bind(false))
	(%AddSocket as Button).pressed.connect(_add.bind(true))
	_graph.connection_request.connect(_on_connection_request)
	_graph.disconnection_request.connect(_on_disconnection_request)
	_graph.delete_nodes_request.connect(_on_delete_request)
	_graph.end_node_move.connect(_on_moved)
	_graph.node_selected.connect(_on_selected)
	_new_dialog.file_selected.connect(_create)
	EditorInterface.get_inspector().property_edited.connect(_on_property_edited)


## Shows `tree` in the tab.
func open(tree: SkillTree) -> void:
	if tree != _tree:
		save()
	_tree = tree
	_picker.text = "%s ▾" % tree.resource_path.get_file()
	_user_names = _users(tree)
	_used_by.text = "used by %s" % ", ".join(_user_names) if _user_names else "used by no Skill"
	_rebuild()


## Writes the tree file if the tab changed it, as the editor saves.
func save() -> void:
	if _tree and _changed and _tree.resource_path:
		ResourceSaver.save(_tree)
	_changed = false


# Draws the tree again from the file, keeping which Nodes are selected.
func _rebuild() -> void:
	var selected: Array[TreeNode] = []
	for box in _boxes():
		if box.selected and _node_of(box.name):
			selected.append(_node_of(box.name))
	_graph.clear_connections()
	for child in _graph.get_children():
		if child is GraphElement:
			_graph.remove_child(child)
			child.queue_free()
	_points.clear()
	if _tree == null:
		return
	_add_box(null)
	for node in _tree.nodes:
		if node:
			_add_box(node)
	for node in _tree.nodes:
		if node == null:
			continue
		for connection in node.connections:
			if connection and (connection.from == null or connection.from in _tree.nodes):
				_graph.connect_node(_name_of(connection.from), 0, _name_of(node), 0)
				if connection.from:
					_add_points(connection, node)
	for box in _boxes():
		box.selected = _node_of(box.name) in selected
	_place_points.call_deferred()


# A box for `node`, or for the Skill itself when null: its icon, its title and its highest Rank.
func _add_box(node: TreeNode) -> void:
	var box := GraphNode.new()
	box.name = _name_of(node)
	box.custom_minimum_size = BOX
	box.position_offset = (node.position if node else Vector2.ZERO) - BOX / 2.0
	var row := HBoxContainer.new()
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(28.0, 28.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var words := Label.new()
	if node == null:
		box.title = _user_names[0] if _user_names else "Skill"
		box.draggable = false # the root stays at the origin (edge case 1)
		words.text = "the Skill · root"
	elif node.is_socket:
		box.title = node.title if node.title else "Socket"
		icon.texture = get_theme_icon(&"RectangleShape2D", &"EditorIcons")
		words.text = "holds one Support"
	else:
		box.title = node.title if node.title else "Untitled"
		icon.texture = node.icon
		words.text = "%d Rank%s" % [node.highest_rank, "" if node.highest_rank == 1 else "s"]
	row.add_child(icon)
	row.add_child(words)
	if node and node.connections.is_empty():
		var warning := TextureRect.new()
		warning.texture = get_theme_icon(&"NodeWarning", &"EditorIcons")
		warning.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		warning.tooltip_text = "No Connection in: the content check fails on it until it has one."
		row.add_child(warning)
	box.add_child(row)
	box.set_slot(0, node != null, 0, Color.WHITE, true, 0, Color.WHITE)
	box.position_offset_changed.connect(_place_points)
	_graph.add_child(box)


# The number halfway along a Connection's line: the points it needs (edge case 2).
func _add_points(connection: Connection, into: TreeNode) -> void:
	var holder := GraphElement.new()
	holder.draggable = false
	holder.selectable = false
	var field := SpinBox.new()
	field.min_value = 1
	field.max_value = maxi(connection.from.highest_rank, connection.points)
	field.value = connection.points
	field.tooltip_text = "Points needed in %s" % (connection.from.title if connection.from.title else "the Node it comes from")
	field.value_changed.connect(_set_points.bind(connection))
	holder.add_child(field)
	holder.custom_minimum_size = field.get_combined_minimum_size()
	_graph.add_child(holder)
	_points.append([holder, connection, into])


func _place_points() -> void:
	for entry: Array in _points:
		var holder := entry[0] as GraphElement
		var connection := entry[1] as Connection
		var from := _graph.get_node_or_null(NodePath(_name_of(connection.from))) as GraphNode
		var into := _graph.get_node_or_null(NodePath(_name_of(entry[2] as TreeNode))) as GraphNode
		if from and into and is_instance_valid(holder):
			# Halfway between the right edge of one box and the left edge of the other: the centres'
			# midpoint, as both boxes are BOX wide. Ports aren't laid out while the tab is hidden.
			holder.position_offset = (from.position_offset + into.position_offset + BOX) / 2.0 - holder.size / 2.0


func _set_points(value: float, connection: Connection) -> void:
	var before := connection.points
	connection.points = int(value) # already shown: committed without doing it again
	undo_redo.create_action("Set a Connection's points", UndoRedo.MERGE_DISABLE, _tree)
	undo_redo.add_do_property(connection, &"points", int(value))
	undo_redo.add_undo_property(connection, &"points", before)
	undo_redo.add_do_method(self, &"_rebuild")
	undo_redo.add_undo_method(self, &"_rebuild")
	undo_redo.commit_action(false)
	_changed = true


func _on_connection_request(from_name: StringName, _from_port: int, to_name: StringName, _to_port: int) -> void:
	var from := _node_of(from_name)
	var into := _node_of(to_name)
	var refusal := _tree.refusal(from, into)
	if refusal:
		EditorInterface.get_editor_toaster().push_toast(refusal, EditorToaster.SEVERITY_WARNING)
		return
	var connection := Connection.new()
	connection.from = from
	var grown := into.connections.duplicate()
	grown.append(connection)
	_commit("Connect Skill tree Nodes", [[into, &"connections", grown]])


func _on_disconnection_request(from_name: StringName, _from_port: int, to_name: StringName, _to_port: int) -> void:
	var into := _node_of(to_name)
	var gone: Array[TreeNode] = [_node_of(from_name)]
	_commit("Remove a Skill tree Connection", [[into, &"connections", _without(into.connections, gone)]])


# Delete removes the selected Nodes, and their Connections in and out with them. The Skill stays.
func _on_delete_request(names: Array[StringName]) -> void:
	var gone: Array[TreeNode] = []
	for name in names:
		if name != SKILL:
			gone.append(_node_of(name))
	if gone.is_empty():
		return
	var kept: Array[TreeNode] = []
	var changes: Array[Array] = []
	for node in _tree.nodes:
		if node in gone:
			continue
		kept.append(node)
		var connections := _without(node.connections, gone)
		if connections.size() != node.connections.size():
			changes.append([node, &"connections", connections])
	changes.append([_tree, &"nodes", kept])
	_commit("Delete Skill tree Nodes", changes)


func _on_moved() -> void:
	var changes: Array[Array] = []
	for box in _boxes():
		var node := _node_of(box.name)
		if node and box.position_offset + BOX / 2.0 != node.position:
			changes.append([node, &"position", box.position_offset + BOX / 2.0])
	if changes:
		_commit("Move Skill tree Nodes", changes)


func _on_selected(box: Node) -> void:
	var node := _node_of(box.name)
	if node:
		EditorInterface.inspect_object(node)


# An edit in the Inspector to the tree or one of its Nodes shows in the boxes.
func _on_property_edited(_property: String) -> void:
	var edited := EditorInterface.get_inspector().get_edited_object()
	if _tree and (edited == _tree or edited in _tree.nodes):
		_changed = true
		_rebuild()


# "+ Node" and "+ Socket": a Node in the middle of the view, with no Connection in.
func _add(socket: bool) -> void:
	if _tree == null:
		return
	var node := TreeNode.new()
	node.position = (_graph.scroll_offset + _graph.size / 2.0) / _graph.zoom
	if socket:
		node.is_socket = true
		node.title = "Support socket"
	var grown := _tree.nodes.duplicate()
	grown.append(node)
	_commit("Add a Skill tree Node", [[_tree, &"nodes", grown]])


# One undoable change: each [object, property, new value], then the boxes drawn again.
func _commit(action: String, changes: Array[Array]) -> void:
	undo_redo.create_action(action, UndoRedo.MERGE_DISABLE, _tree)
	for change in changes:
		var object := change[0] as Object
		var property := change[1] as StringName
		undo_redo.add_do_property(object, property, change[2])
		undo_redo.add_undo_property(object, property, object.get(property))
	undo_redo.add_do_method(self, &"_rebuild")
	undo_redo.add_undo_method(self, &"_rebuild")
	undo_redo.commit_action()
	_changed = true


func _list_trees() -> void:
	var popup := _picker.get_popup()
	popup.clear()
	_listed.clear()
	for path in _files(EditorInterface.get_resource_filesystem().get_filesystem()):
		if _is_tree_file(path):
			popup.add_item(path.trim_prefix("res://"), _listed.size())
			_listed.append(path)
	popup.add_separator()
	popup.add_item("New tree…", NEW_TREE)


func _on_picked(id: int) -> void:
	if id == NEW_TREE:
		_new_dialog.popup_file_dialog()
	else:
		EditorInterface.edit_resource(load(_listed[id]))


# "New tree": a file with the Skill alone, opened in the tab (edge case 7).
func _create(path: String) -> void:
	ResourceSaver.save(SkillTree.new(), path)
	EditorInterface.get_resource_filesystem().update_file(path)
	EditorInterface.edit_resource(load(path))


# The titles of the Skills whose scene sets `tree` on them, from the scenes that depend on its file.
func _users(tree: SkillTree) -> PackedStringArray:
	var names := PackedStringArray()
	if tree == null or tree.resource_path.is_empty():
		return names
	for path in _files(EditorInterface.get_resource_filesystem().get_filesystem()):
		if path.get_extension() != "tscn":
			continue
		for dependency in ResourceLoader.get_dependencies(path):
			if dependency.ends_with(tree.resource_path):
				names.append((load(path) as PackedScene).get_state().get_node_name(0))
				break
	return names


func _is_tree_file(path: String) -> bool:
	var folder := EditorInterface.get_resource_filesystem().get_filesystem_path(path.get_base_dir())
	var index := folder.find_file_index(path.get_file()) if folder else -1
	return index >= 0 and folder.get_file_script_class_name(index) == &"SkillTree"


# Every file under `folder`, in the editor's view of the project.
func _files(folder: EditorFileSystemDirectory) -> PackedStringArray:
	var found := PackedStringArray()
	for index in folder.get_file_count():
		found.append(folder.get_file_path(index))
	for index in folder.get_subdir_count():
		found.append_array(_files(folder.get_subdir(index)))
	return found


func _boxes() -> Array[GraphNode]:
	var boxes: Array[GraphNode] = []
	for child in _graph.get_children():
		if child is GraphNode and not child.is_queued_for_deletion():
			boxes.append(child as GraphNode)
	return boxes


func _name_of(node: TreeNode) -> StringName:
	return SKILL if node == null else StringName("Node%d" % (_tree.nodes.find(node) + 1))


func _node_of(name: StringName) -> TreeNode:
	return null if name == SKILL else _tree.nodes[int(name.trim_prefix("Node")) - 1]


# `connections` less those from a Node in `gone` (null in it: the Skill).
func _without(connections: Array[Connection], gone: Array[TreeNode]) -> Array[Connection]:
	var kept: Array[Connection] = []
	for connection in connections:
		if connection == null or connection.from not in gone:
			kept.append(connection)
	return kept
