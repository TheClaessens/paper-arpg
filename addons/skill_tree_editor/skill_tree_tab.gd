@tool
class_name SkillTreeTab
extends VBoxContainer
## The Skill tree tab (.scratch/skill-tree-authoring/spec.md): one Skill tree file drawn as plain
## editor boxes, the Skill first and fixed at the origin. Dragging places a Node, dragging from a
## right edge to a left edge adds a Connection, and the number on a line sets its points. Every
## change goes through the editor's undo history; the Inspector edits the rest of a Node.

## Every box's width, and the least height. A Node's `position` is its box's centre, as the Skill
## page draws it.
const BOX := Vector2(200.0, 72.0)
## The tab draws a tree this much further apart than the Skill page does: editor boxes are bigger
## than the page's, and a line across needs room for its number.
const SPREAD := Vector2(2.0, 1.6)
const SKILL := &"Skill" # the root box's name
const NEW_TREE := 1_000_000 # the picker's "New tree…", past any tree file's id


## One property set in an undoable change.
class PropertyChange:
	var object: Object
	var property: StringName
	var value: Variant

	func _init(on: Object, named: StringName, to: Variant) -> void:
		object = on
		property = named
		value = to


## The number field halfway along a Connection's line, and what it stands between.
class LineNumber:
	var holder: GraphElement
	var connection: Connection
	var into: TreeNode


## The editor's undo history, handed over by the plugin.
var undo_redo: EditorUndoRedoManager

var _tree: SkillTree
var _user_names := PackedStringArray() # the Skills whose `tree` is this file
var _changed: Dictionary[SkillTree, bool] = {}
var _drawn: Dictionary[StringName, TreeNode] = {}
var _rebuilding := false # the boxes selected now were selected before
var _keep_boxes := false # the next history change is a points field's own, already shown
var _listed: Array[String] = [] # the picker's tree files, by item id
var _numbers: Array[LineNumber] = []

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
	# A tree file and its Nodes are in no scene, so their changes go to the editor's global history.
	undo_redo.get_history_undo_redo(EditorUndoRedoManager.GLOBAL_HISTORY).version_changed.connect(_on_history_changed)


func open(tree: SkillTree) -> void:
	var other := tree != _tree
	if other:
		save()
	_tree = tree
	_picker.text = "%s ▾" % tree.resource_path.get_file()
	_user_names = _users(tree)
	_used_by.text = "used by %s" % ", ".join(_user_names) if _user_names else "used by no Skill"
	_rebuild()
	if other:
		_frame.call_deferred()


# Scrolls so the tree's top left corner shows, a little in from the view's.
func _frame() -> void:
	var corner := Vector2.INF
	for box in _boxes():
		corner = corner.min(box.position_offset)
	_graph.scroll_offset = (corner - Vector2(40.0, 40.0)) * _graph.zoom


## Undo can change a tree after the tab has opened a different one.
func save() -> void:
	for tree: SkillTree in _changed.keys():
		if tree.resource_path and ResourceSaver.save(tree) == OK:
			_changed.erase(tree)


func _mark_changed(tree: SkillTree) -> void:
	_changed[tree] = true


# Any change, undo or redo, the tab's own or the Inspector's, may change the open tree. Telling
# them apart costs more than saving an unchanged file and drawing it again; the drawing waits for
# the end of the frame, out of GraphEdit's own handling of the drag or click that made the change.
func _on_history_changed() -> void:
	if _tree == null:
		return
	_mark_changed(_tree)
	if _keep_boxes:
		_keep_boxes = false
	else:
		_rebuild.call_deferred()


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
	_numbers.clear()
	_drawn.clear()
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
					_add_number(connection, node)
	_rebuilding = true
	for box in _boxes():
		box.selected = _node_of(box.name) in selected
	_rebuilding = false
	_place_numbers.call_deferred()


# A box for `node`, or for the Skill itself when null: its icon, its title and its highest Rank.
func _add_box(node: TreeNode) -> void:
	var box := GraphNode.new()
	box.name = _name_of(node)
	_drawn[box.name] = node
	box.custom_minimum_size = BOX
	box.position_offset = (node.position if node else Vector2.ZERO) * SPREAD - BOX / 2.0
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
		box.title = _title_of(node, "Socket")
		icon.texture = get_theme_icon(&"RectangleShape2D", &"EditorIcons")
		words.text = "holds one Support"
	else:
		box.title = _title_of(node, "Untitled")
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
	# Plain white ports: the tab is drawn in the editor's theme, not the game's (the Theme rule).
	box.set_slot(0, node != null, 0, Color.WHITE, true, 0, Color.WHITE)
	box.position_offset_changed.connect(_place_numbers)
	_graph.add_child(box)


# The number halfway along a Connection's line: the points it needs (edge case 2).
func _add_number(connection: Connection, into: TreeNode) -> void:
	var number := LineNumber.new()
	number.holder = GraphElement.new()
	number.holder.draggable = false
	number.holder.selectable = false
	number.connection = connection
	number.into = into
	var field := SpinBox.new()
	field.min_value = 1
	# Up to the highest Rank, unless the file already asks more: shown as it is, so the content
	# check's complaint matches what the tab shows.
	field.max_value = maxi(connection.from.highest_rank, connection.points)
	field.value = connection.points
	field.get_line_edit().add_theme_constant_override(&"minimum_character_width", 2) # points fit in two
	field.tooltip_text = "Points needed in %s" % _title_of(connection.from, "the Node it comes from")
	field.value_changed.connect(_set_points.bind(connection))
	number.holder.add_child(field)
	number.holder.custom_minimum_size = field.get_combined_minimum_size()
	_graph.add_child(number.holder)
	_numbers.append(number)


func _place_numbers() -> void:
	for number in _numbers:
		var from := _graph.get_node_or_null(NodePath(_name_of(number.connection.from))) as GraphNode
		var into := _graph.get_node_or_null(NodePath(_name_of(number.into))) as GraphNode
		if from and into and is_instance_valid(number.holder):
			# Halfway between the right edge of one box and the left edge of the other, from the
			# boxes' own size: ports aren't laid out while the tab is hidden.
			var from_size := from.get_combined_minimum_size()
			var into_size := into.get_combined_minimum_size()
			var halfway := Vector2(
					(from.position_offset.x + from_size.x + into.position_offset.x) / 2.0,
					(from.position_offset.y + from_size.y / 2.0 + into.position_offset.y + into_size.y / 2.0) / 2.0)
			number.holder.position_offset = halfway - number.holder.size / 2.0


# The field already shows the new value, so the change is made here and committed without being
# done again, and the boxes stay: drawing them again would take the field from under the cursor.
func _set_points(value: float, connection: Connection) -> void:
	var change := PropertyChange.new(connection, &"points", int(value))
	_keep_boxes = true
	_commit("Set a Connection's points", [change], false)


func _on_connection_request(from_name: StringName, _from_port: int, to_name: StringName, _to_port: int) -> void:
	var from := _node_of(from_name)
	var into := _node_of(to_name)
	var refusal := _tree.refusal(from, into)
	if refusal:
		EditorInterface.get_editor_toaster().push_toast(refusal, EditorToaster.SEVERITY_WARNING)
		return
	var connection := Connection.new()
	connection.from = from
	connection.resource_path = _new_path()
	var grown := into.connections.duplicate()
	grown.append(connection)
	_commit("Connect Skill tree Nodes", [PropertyChange.new(into, &"connections", grown)])


func _on_disconnection_request(from_name: StringName, _from_port: int, to_name: StringName, _to_port: int) -> void:
	var into := _node_of(to_name)
	var gone: Array[TreeNode] = [_node_of(from_name)]
	var kept := SkillTree.without(into.connections, gone)
	_commit("Remove a Skill tree Connection", [PropertyChange.new(into, &"connections", kept)])


# Delete removes the selected Nodes, and their Connections in and out with them. The Skill stays.
func _on_delete_request(names: Array[StringName]) -> void:
	var gone: Array[TreeNode] = []
	for name in names:
		if name != SKILL:
			gone.append(_node_of(name))
	if gone.is_empty():
		return
	var kept: Array[TreeNode] = []
	var changes: Array[PropertyChange] = []
	for node in _tree.nodes:
		if node == null or node in gone:
			continue
		kept.append(node)
		var connections := SkillTree.without(node.connections, gone)
		if connections.size() != node.connections.size():
			changes.append(PropertyChange.new(node, &"connections", connections))
	changes.append(PropertyChange.new(_tree, &"nodes", kept))
	_commit("Delete Skill tree Nodes", changes)


func _on_moved() -> void:
	var changes: Array[PropertyChange] = []
	for box in _boxes():
		var node := _node_of(box.name)
		var placed := ((box.position_offset + BOX / 2.0) / SPREAD).round()
		if node and placed != node.position:
			changes.append(PropertyChange.new(node, &"position", placed))
	if changes:
		_commit("Move Skill tree Nodes", changes)


# Not for a box drawn again: the Inspector may show something else by now.
func _on_selected(box: Node) -> void:
	var node := _node_of(box.name)
	if node and not _rebuilding:
		EditorInterface.inspect_object(node)


# "+ Node" and "+ Socket": a Node in the middle of the view, with no Connection in.
func _add(socket: bool) -> void:
	if _tree == null:
		return
	var node := TreeNode.new()
	node.position = ((_graph.scroll_offset + _graph.size / 2.0) / _graph.zoom / SPREAD).round()
	node.is_socket = socket
	node.resource_path = _new_path()
	var grown := _tree.nodes.duplicate()
	grown.append(node)
	_commit("Add a Skill tree Node", [PropertyChange.new(_tree, &"nodes", grown)])


# Makes a new Node or Connection part of the tree's file from the start, or the Inspector's changes to it
# go to another undo history, which this tab doesn't hear.
func _new_path() -> String:
	return "%s::%s" % [_tree.resource_path, Resource.generate_scene_unique_id()]


# One undoable change. With `redo_now` false the changes are made here, and the commit doesn't
# make them again.
func _commit(action: String, changes: Array[PropertyChange], redo_now := true) -> void:
	undo_redo.create_action(action, UndoRedo.MERGE_DISABLE, _tree)
	for change in changes:
		undo_redo.add_do_property(change.object, change.property, change.value)
		undo_redo.add_undo_property(change.object, change.property, change.object.get(change.property))
	if not redo_now:
		for change in changes:
			change.object.set(change.property, change.value)
	undo_redo.add_do_method(self, &"_mark_changed", _tree)
	undo_redo.add_undo_method(self, &"_mark_changed", _tree)
	undo_redo.commit_action(redo_now)


func _list_trees() -> void:
	var popup := _picker.get_popup()
	popup.clear()
	_listed.clear()
	for path in _project_files():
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
	var tree := load(path) as SkillTree if ResourceLoader.exists(path) else null
	if tree: # emptied and not replaced: an open scene may hold it, and would save the old one inside itself
		tree.nodes = []
	else:
		tree = SkillTree.new()
		tree.take_over_path(path)
	ResourceSaver.save(tree, path)
	EditorInterface.get_resource_filesystem().update_file(path)
	EditorInterface.edit_resource(tree)


# The titles of the Skills whose `tree` is `tree`, in any scene that sets it: the Skill's own, or
# one that holds it and sets its tree there. A scene that sets it depends on its file.
func _users(tree: SkillTree) -> PackedStringArray:
	var names := PackedStringArray()
	if tree == null or tree.resource_path.is_empty():
		return names
	for path in _project_files():
		if path.get_extension() != "tscn" or not _depends_on(path, tree.resource_path):
			continue
		var scene := (load(path) as PackedScene).get_state()
		for node in scene.get_node_count():
			var title := ""
			var uses := false
			for property in scene.get_node_property_count(node):
				var value: Variant = scene.get_node_property_value(node, property)
				match scene.get_node_property_name(node, property):
					&"tree":
						uses = value is SkillTree and (value as SkillTree).resource_path == tree.resource_path
					&"title":
						title = str(value)
			if uses:
				names.append(title if title else String(scene.get_node_name(node)))
	return names


func _depends_on(path: String, file: String) -> bool:
	for dependency in ResourceLoader.get_dependencies(path):
		if dependency.ends_with(file):
			return true
	return false


# A tree file's first line names its class, so one line is read rather than the whole file.
func _is_tree_file(path: String) -> bool:
	if path.get_extension() != "tres":
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_line().contains('script_class="SkillTree"')


# Every file of the project, in the editor's view of it.
func _project_files() -> PackedStringArray:
	return _files(EditorInterface.get_resource_filesystem().get_filesystem())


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


# A TreeNode is a stand-in in the editor (its script isn't a tool), so the tab reads its title here.
func _title_of(node: TreeNode, untitled: String) -> String:
	return node.title if node.title else untitled


func _name_of(node: TreeNode) -> StringName:
	return SKILL if node == null else StringName("Node%d" % (_tree.nodes.find(node) + 1))


func _node_of(name: StringName) -> TreeNode:
	return _drawn.get(name) as TreeNode
