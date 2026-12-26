class_name SkillPage
extends Control
## The Skill page (see GLOSSARY.md): a Menu screen for one of the player's Skills, opened from the Skill
## bar view's page button (see PauseMenu). It draws the Skill's tree as a map the player drags (rule 19):
## the Skill at its root, each Node where the developer set it (TreeNode.position), and the Connections
## between them, lit in the Skill colour between Nodes that hold points. The header shows the title, the
## Character level, the Experience toward the next and the points left (.scratch/shared-points/spec.md).
## Pressing a Node glides it to the left, rings it, and opens its panel on the right (rules 21 to 23):
## what it does, its Rank, its numbers before and after the next point, what it needs while it is not
## open, and two buttons, Invest and a smaller Take back, each shown while it applies to the Node (rule
## 22). A Socket's panel holds the Socket picker once its point is in. The Skill's own panel shows its
## numbers as built now in wells (case 1). A Node with a Preview shows it in place of its icon. Pressing
## another Node switches the panel; dragging the tree, its close button, or Back closes it (rule 24). The
## Read-out line says why a change was refused or what it cleared (case 4). On a controller focus starts on
## the Skill or the Node last inspected, and a direction moves it to the nearest Node that way, scrolling
## the tree to keep it in view; the Controller hints say what A and B do here (case 3).

## Back was pressed.
signal back_pressed

const NodeScene := preload("res://ui/skill_node_button.tscn")
const PillScene := preload("res://ui/pill.tscn")
const RowScene := preload("res://ui/support_row.tscn")
const WellScene := preload("res://ui/number_well.tscn")
## The unit each of the Skill's numbers is written with in its well, where it has one.
const UNITS: Dictionary[StringName, String] = {Skill.COOLDOWN: " s"}
## How a button that refuses is faded, as a Socket picker row is.
const DIM := SupportRow.DIM
## Where a pressed Node's centre glides to: this far from the map's left edge, at its mid-height.
const PRESSED_LEFT := 150.0
## How long the glide takes, in seconds.
const GLIDE := 0.25
## How much room a focused Node keeps from the map's edges, and from the panel, when the tree scrolls.
const IN_VIEW := 96.0
## How much room the opening keeps between the map's edges and the Nodes it shows whole.
const OPENING_MARGIN := 16.0
## The width of a Connection in the Skill colour.
const LINE := 5.0
## How far a finger or the mouse moves before it drags the tree rather than pressing a Node.
const DRAG_SLOP := 12.0

## The Sounds of a Node pressed, of a point put in one, of something taken out again, of a Support put in
## a Socket, and of a change refused.
@export var press_sound: AudioStream
@export var invest_sound: AudioStream
@export var take_back_sound: AudioStream
@export var socket_sound: AudioStream
@export var refuse_sound: AudioStream

## Whose Skills it shows. The pause menu hands it its own.
var player: Player

var _skill: Skill # the Skill it shows
var _root: SkillNodeButton # the Skill itself
var _buttons: Dictionary[TreeNode, SkillNodeButton] = {}
var _shown: SkillNodeButton # whose panel is open, or null
var _said := "" # what the Read-out line says of the last change
var _last: Dictionary[Skill, TreeNode] = {} # the Node last inspected on each Skill's page; null for the Skill
var _by_pointer := false # the last press was a tap or a click, as the pause menu tracks it
var _glide: Tween # the tree gliding a pressed Node to the left
var _moved := 0.0 # how far the pointer has moved since it went down

@onready var _content: Control = %Content
@onready var _map: Control = %Map
@onready var _tree: Control = %Tree
@onready var _lines: Control = %Lines
@onready var _name: Label = %SkillName
@onready var _character_level: Label = %CharacterLevel
@onready var _bar: Control = %Bar
@onready var _fill: Control = %Fill
@onready var _experience: Label = %Experience
@onready var _points: Label = %Points
@onready var _seal: Control = %Seal
@onready var _panel: Control = %Panel
@onready var _preview: Preview = %Preview
@onready var _title: Label = %Title
@onready var _rank: Label = %Rank/Margin/Text
@onready var _does: Label = %Does
@onready var _numbers: HFlowContainer = %Numbers
@onready var _needs: Control = %Needs
@onready var _needs_said: Label = %NeedsSaid
@onready var _stats: Control = %Stats
@onready var _picker: Control = %Picker
@onready var _rows: Control = %Rows
@onready var _spacer: Control = %Spacer
@onready var _buttons_row: Control = %Buttons
@onready var _invest: Button = %Invest
@onready var _take_back: Button = %TakeBack
@onready var _readout: Control = %Readout
@onready var _readout_said: Label = %Said
@onready var _hints: ControllerHints = %Hints


func _ready() -> void:
	(%Back as Button).pressed.connect(_leave) # in one go: the panel has its own close button
	_invest.pressed.connect(func() -> void: _answer(player.build.invest(_skill, _shown.node), invest_sound))
	_take_back.pressed.connect(func() -> void: _answer(player.build.take_back(_skill, _shown.node), take_back_sound))
	(%Close as Button).pressed.connect(back)
	_map.gui_input.connect(_drag)
	_lines.draw.connect(_draw_lines)
	_seal.draw.connect(_draw_tape)
	_tree.item_rect_changed.connect(_show_labels) # each time the tree moves
	var ink := get_theme_color(&"ink", &"Sticker") # the icons are white
	(%Needs/Margin/Row/Lock as Control).self_modulate = ink
	(%Invest/Row/Lock as Control).self_modulate = get_theme_color(&"text", &"Sticker")
	get_viewport().size_changed.connect(_layout)
	_layout()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_by_pointer = true
		if event.is_pressed():
			_moved = 0.0
	elif event is InputEventKey or event is InputEventJoypadButton:
		_by_pointer = false
		_moved = 0.0


## Shows `skill` with its panel closed, its tree placed so the Skill, or the Node last inspected on
## its page, is in view and has focus (edge case 3).
func show_skill(skill: Skill) -> void:
	_skill = skill
	_said = ""
	_build_tree()
	_close_panel()
	var last: TreeNode = _last.get(skill)
	_tree.position = Vector2(PRESSED_LEFT, _map.size.y / 2.0) - _spot(last) if last else _opening()
	(_buttons[last] if last else _root).grab_focus(_by_pointer)
	_show_labels() # the tree may stand where it stood, so it sent no move


## Shows the Controller hints while a controller is the device in use. Handed by the pause menu.
func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER
	# The panel and the map stop above the hints, so no piece of the tree shows beside them.
	var above := -_hints.get_combined_minimum_size().y - get_theme_constant(&"space_m", &"Sticker") if _hints.visible else 0.0
	_panel.offset_bottom = above
	_map.offset_bottom = above
	_show_labels()


## Where a point can go: Invest once a Node's panel is open and it can, and every Node that can with no
## panel open.
func places_for_a_point() -> Array[Control]:
	var places: Array[Control] = []
	if _shown:
		if _shown.node and player.build.why_not_invested(_skill, _shown.node).is_empty():
			places.append(_invest)
		return places
	for node in _buttons:
		if player.build.why_not_invested(_skill, node).is_empty():
			places.append(_buttons[node])
	return places


## The header's back arrow leaves the page even with a panel open, closing it first.
func _leave() -> void:
	_close_panel()
	back_pressed.emit()


## Closes the open panel, returning focus to its Node. Whether there was one to close.
func back() -> bool:
	if not _shown:
		return false
	var node := _shown
	_close_panel()
	node.grab_focus(_by_pointer)
	return true


## A button for the Skill and for each Node, where the developer set it, and a pill on each
## Connection from a Node saying how many points it asks.
func _build_tree() -> void:
	for child in _tree.get_children():
		if child != _lines:
			_tree.remove_child(child)
			child.queue_free()
	_buttons.clear()
	_root = _add_button()
	_root.show_root(_skill)
	for node in _skill.tree_nodes():
		var button := _add_button()
		button.show_node(_skill, node)
		_buttons[node] = button
		for connection in node.connections:
			if connection.from:
				var pill: Control = PillScene.instantiate()
				(pill.get_node(^"Margin/Text") as Label).text = "%d PT%s" % [connection.points, "S" if connection.points > 1 else ""]
				_tree.add_child(pill)
				pill.position = _curve(connection.from.position, node.position).sample(0, 0.5) - pill.get_combined_minimum_size() / 2.0
	for node in _buttons: # over the pills
		_tree.move_child(_buttons[node], -1)
	_tree.move_child(_root, -1)
	for button: SkillNodeButton in _buttons.values() + [_root]:
		button.position = _spot(button.node) - button.size / 2.0
	# The lines' rect covers the tree, as a Control off screen is not drawn; they draw in the tree's space.
	var area := _area()
	_lines.position = area.position
	_lines.size = area.size


func _add_button() -> SkillNodeButton:
	var button: SkillNodeButton = NodeScene.instantiate()
	_tree.add_child(button)
	button.pressed.connect(_press.bind(button))
	button.focus_entered.connect(_keep_in_view.bind(button))
	button.gui_input.connect(_drag) # a drag can start on a Node
	return button


## Shows everything as the Skill stands now: the header, each Node, the lines, the panel and the
## Read-out line.
func _refresh() -> void:
	var level := player.character_level
	_name.text = _skill.title
	_character_level.text = "Character level %d" % level.current
	_experience.text = "%d / %d" % [level.experience, level.needed()]
	_fill.offset_right = _bar.size.x * level.experience / level.needed()
	_points.text = str(player.build.points)
	_root.show_root(_skill)
	for node in _buttons:
		_buttons[node].show_node(_skill, node)
	_lines.queue_redraw()
	if _shown:
		_show_panel()
	_readout_said.text = _said
	_readout.visible = _said != ""
	_hints.set_word("A", "Inspect" if not _shown else "Choose" if _shown.node else "") # the Skill's panel has no button
	_hints.set_word("B", "Close" if _shown else "Back")


## Opens the panel of `button`'s Node, gliding it to the left; focus goes to Invest, else Take back.
func _press(button: SkillNodeButton) -> void:
	if _moved > DRAG_SLOP: # the press ended a drag that started on it
		return
	Sounds.play(press_sound)
	if _shown:
		_shown.inspected = false
	_shown = button
	button.inspected = true
	_last[_skill] = button.node
	_said = ""
	_refresh()
	var target := Vector2(PRESSED_LEFT, _map.size.y / 2.0) - _spot(button.node)
	_glide = create_tween()
	_glide.tween_property(_tree, ^"position", target, GLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_first_shown([_invest, _take_back], button).grab_focus(_by_pointer)


## Fills the panel for the open Node: the Skill's own (case 1), a Socket's (rule 23) or a Node's
## (rule 22), with the needed Connection named while it is not open (case 2).
func _show_panel() -> void:
	_fill_panel()
	_preview.show_film(_shown.node.preview if _shown.node else null, _rank.text)
	_seal.visible = not _preview.visible # the panel hasn't room for both
	# The Preview takes the room left over, but for what the focus ring around the buttons needs.
	_spacer.size_flags_vertical = SIZE_FILL if _preview.visible else SIZE_EXPAND_FILL
	(%Rank as Control).visible = _rank.text != "" and not _preview.visible # a Skill without Nodes holds no points
	_does.visible = _does.text != ""
	_numbers.visible = _numbers.get_child_count() > 0
	_needs.visible = _needs_said.text != ""
	_stats.visible = _stats.get_child_count() > 0


func _fill_panel() -> void:
	_panel.visible = true
	var node := _shown.node
	(%Seal/Sticker as Sticker).paint_skill(_skill)
	(%Seal/Picture as SkillPicture).texture = node.icon if node and node.icon else _skill.icon
	_picker.visible = false
	_needs_said.text = ""
	for old: Control in _stats.get_children() + _numbers.get_children():
		old.get_parent().remove_child(old)
		old.queue_free()
	if not node:
		_title.text = _skill.title
		_rank.text = SkillTile.held(_skill).to_upper()
		_does.text = ""
		_add_wells()
		_buttons_row.visible = false
		_spacer.visible = true
		return
	var rank := _skill.rank(node)
	_title.text = node.title
	_rank.text = "RANK %d / %d" % [rank, node.highest_rank]
	if node.is_socket:
		var held: Modifier = _skill.socketed.get(node)
		_does.text = "" if rank > 0 else "Empty" # with its point in, the picker shows what it holds
		_picker.visible = rank > 0
		if rank > 0:
			_fill_picker(node)
	else:
		var point := mini(rank, node.highest_rank - 1) # the next point's, or the last one's at the highest Rank
		var effect: Modifier = node.modifiers[point] if point < node.modifiers.size() else null
		var synergy: Modifier = node.synergies[point] if point < node.synergies.size() else null
		var does: PackedStringArray = []
		if effect:
			does.append(effect.title)
		if synergy:
			does.append("Synergy: " + synergy.title)
		_does.text = "\n".join(does)
		if rank < node.highest_rank:
			_add_numbers(effect)
	if not _skill.is_open(node):
		_needs_said.text = player.build.why_not_invested(_skill, node)
	_spacer.visible = not _picker.visible
	# Invest below the highest Rank, Take back above 0 (rule 22). Invest is drawn locked
	# while the Node is not open, and faded while refused; a press still says why (rule 25).
	_buttons_row.visible = true
	_invest.visible = rank < node.highest_rank
	_take_back.visible = rank > 0
	(_invest.get_node(^"Row/Lock") as Control).visible = not _skill.is_open(node)
	_invest.modulate = DIM if player.build.why_not_invested(_skill, node) != "" else Color.WHITE
	# Focus stays in the panel while it is open: up from the buttons reaches the picker's last row.
	var up: Control = _rows.get_child(-1) if _picker.visible and _rows.get_child_count() > 0 else null
	for button: Button in [_invest, _take_back]:
		button.focus_neighbor_top = button.get_path_to(up) if up else ^"."


## A well for each of the Skill's numbers as built now, with its Nodes and Supports, that the player
## can act on: one a Node of its tree or a Support that fits it changes, or that only the page names (see
## Skill.shown_numbers()), and that is not 0.
func _add_wells() -> void:
	var now := _skill.shown_numbers()
	var numbers := _skill.numbers()
	var changed: Array[StringName] = []
	var changers: Array[Modifier] = _skill.socketed.values()
	changers.append_array(player.build.collection.filter(func(support: Modifier) -> bool: return _skill.fits(support).is_empty()))
	for node in _skill.tree_nodes():
		changers.append_array(node.modifiers + node.synergies)
	for changer in changers:
		for change in changer.number_changes if changer else []:
			changed.append(change.number)
	for name in now:
		if is_zero_approx(now[name]) or (name in numbers and name not in changed):
			continue
		var well: Control = WellScene.instantiate()
		(well.get_node(^"Margin/Words/Number") as Label).text = _number(now[name]) + UNITS.get(name, "")
		(well.get_node(^"Margin/Words/Name") as Label).text = name
		well.size_flags_horizontal = SIZE_EXPAND_FILL
		_stats.add_child(well)


## Each number `effect` changes, before and after it: "Range 12 → 13". They stand side by side, as a line each
## leaves a Preview no room on a phone. Each is a Label of its own: in one text, the phone broke a line inside
## a number, even at spaces made not to break.
func _add_numbers(effect: Modifier) -> void:
	if not effect:
		return
	var before := _skill.shown_numbers()
	var after := _skill.shown_numbers([effect])
	for name in after:
		var was: float = before.get(name, 0.0)
		if not is_equal_approx(was, after[name]):
			var said := Label.new()
			said.theme_type_variation = &"CaptionInk"
			said.text = "%s %s → %s" % [name, _number(was), _number(after[name])]
			_numbers.add_child(said)


## `value` with at most two decimals and none trailing: "25", "0.5".
func _number(value: float) -> String:
	return ("%.2f" % value).rstrip("0").trim_suffix(".")


## The Socket picker in Socket `socket`'s panel: the Support in it, those in the Skill's other
## Sockets, then each one in the Collection once, those that fit before those that don't, then each
## one on another Skill.
func _fill_picker(socket: TreeNode) -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	var held: Modifier = _skill.socketed.get(socket)
	_add_row(socket, null, held == null, "The Socket keeps its point" if held else "", held != null)
	var listed: Array[Modifier] = []
	for at: TreeNode in _skill.socketed:
		var support := _skill.socketed[at]
		listed.append(support)
		_add_row(socket, support, at == socket, "" if at == socket else "In another Socket of %s" % _skill.title, true)
	var unfit: Array[Modifier] = []
	for support in player.build.collection:
		if support not in listed:
			listed.append(support)
			if _skill.fits(support).is_empty():
				_add_row(socket, support, false, "", true)
			else:
				unfit.append(support)
	for support in unfit:
		_add_row(socket, support, false, "Not %s" % ", ".join(_skill.fits(support)), false)
	var elsewhere := player.build.socketed_elsewhere(_skill)
	for other in elsewhere:
		for support: Modifier in elsewhere[other]:
			_add_row(socket, support, false, "On %s" % other.title, false, other)


# `on` is the other Skill that holds this copy: a press then says so and changes nothing.
func _add_row(socket: TreeNode, support: Modifier, in_socket: bool, state: String, fits: bool, on: Skill = null) -> void:
	var row: SupportRow = RowScene.instantiate()
	_rows.add_child(row)
	row.show_support(_skill, support, in_socket, state, fits)
	if on:
		row.pressed.connect(_say_where.bind(support, on, row.get_index()))
	else:
		row.pressed.connect(_choose.bind(socket, support))
	row.focus_neighbor_left = ^"." # focus stays in the panel
	row.focus_neighbor_right = ^"."
	if row.get_index() == 0:
		row.focus_neighbor_top = ^"."


## Puts `support` in `socket`, or takes it out when it is the one there. A refusal says why.
func _choose(socket: TreeNode, support: Modifier) -> void:
	var taking_out: bool = support == null or _skill.socketed.get(socket) == support
	if taking_out:
		_answer(player.build.unsocket_support(_skill, socket), take_back_sound)
	else:
		_answer(player.build.socket_support(_skill, socket, support), socket_sound)
	for row: SupportRow in _rows.get_children(): # the rows are new: focus stays on the chosen one
		if row.support == support:
			row.grab_focus(_by_pointer)
			break


# Says that `support` sits on another Skill, and keeps focus on its row, the `row`th.
func _say_where(support: Modifier, on: Skill, row: int) -> void:
	_answer(Build.Answer.new("%s is on %s" % [support.title, on.title]), socket_sound)
	(_rows.get_child(row) as SupportRow).grab_focus(_by_pointer)


## Shows the Skill after a change, and on the Read-out line why it was refused, or what it cleared.
## Focus on a button the change hid moves to the other, or to the Node.
func _answer(answer: Build.Answer, sound: AudioStream) -> void:
	Sounds.play(refuse_sound if answer.refusal != "" else sound)
	_said = answer.refusal if answer.refusal != "" else Build.took_out(answer)
	var focused := get_viewport().gui_get_focus_owner() # before: a button that hides loses focus
	_refresh()
	if _shown and focused in [_invest, _take_back] and not focused.visible:
		_first_shown([_invest, _take_back], _shown).grab_focus(_by_pointer)


## The first of `buttons` that shows, else `otherwise`.
func _first_shown(buttons: Array[Button], otherwise: Control) -> Control:
	for button in buttons:
		if button.is_visible_in_tree():
			return button
	return otherwise


func _close_panel() -> void:
	if _shown:
		_shown.inspected = false
	_shown = null
	_panel.visible = false
	_refresh() # the Controller hints


## Drags the tree once the pointer has moved past DRAG_SLOP, closing the panel (rule 24) with focus
## back on its Node, as far as keeps the map's middle on the tree, or no further out than it stands:
## a glide to a far Node puts it past that, and the tree must not jump. A touch drags as the mouse does.
func _drag(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if not motion or not motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		return
	_moved += motion.relative.length()
	if _moved <= DRAG_SLOP:
		return
	if _shown:
		back()
	if _glide:
		_glide.kill()
	var area := _area()
	var middle := _map.size / 2.0
	var at := _tree.position
	_tree.position = (at + motion.relative).clamp((middle - area.end).min(at), (middle - area.position).max(at))


## Scrolls the tree just enough to keep `button` in view, clear of the panel while it is open.
func _keep_in_view(button: SkillNodeButton) -> void:
	if _glide:
		_glide.kill()
	var view := Rect2(Vector2.ZERO, _map.size).grow(-IN_VIEW)
	if _panel.visible:
		view.end.x -= _panel.size.x
	var at := _tree.position + _spot(button.node)
	_tree.position += at.clamp(view.position, view.end) - at


## Shows the labels of the pieces in view on the map and hides the others'.
func _show_labels() -> void:
	var view := Rect2(Vector2.ZERO, _map.size)
	for button: SkillNodeButton in _buttons.values():
		button.show_labels(view.intersects(Rect2(_tree.position + button.position, button.size)))


## Where the tree opens with no Node inspected yet: the Skill at PRESSED_LEFT, and up and down the whole
## tree with its labels centred in the map. When that is taller than the map, the Skill with the Nodes its
## own Connections lead to is centred, or, when they are taller too, the highest of them is just inside its
## top edge. Either way the Skill itself stays fully in view.
func _opening() -> Vector2:
	var whole := _root.get_rect()
	for node in _buttons:
		whole = whole.merge(_buttons[node].labelled_rect())
	if whole.size.y <= _map.size.y:
		return Vector2(PRESSED_LEFT, _map.size.y / 2.0 - whole.get_center().y)
	var ring := _root.get_rect()
	for node in _buttons:
		if node.connections.any(func(connection: Connection) -> bool: return not connection.from):
			ring = ring.merge(_buttons[node].get_rect())
	var room := _map.size.y - 2.0 * OPENING_MARGIN
	var y := _map.size.y / 2.0 - ring.get_center().y if ring.size.y <= room else OPENING_MARGIN - ring.position.y
	var skill := _root.get_rect()
	y = clampf(y, OPENING_MARGIN - skill.position.y, _map.size.y - OPENING_MARGIN - skill.end.y)
	return Vector2(PRESSED_LEFT, y)


## Where the whole tree stands within itself: every button's rect.
func _area() -> Rect2:
	var area := _root.get_rect()
	for node in _buttons:
		area = area.merge(_buttons[node].get_rect())
	return area


## Where `node`'s centre stands in the tree: its position, or the origin for the Skill (null).
func _spot(node: TreeNode) -> Vector2:
	return node.position if node else Vector2.ZERO


## The curve of a Connection from `from` to `to`, leaving and arriving level.
func _curve(from: Vector2, to: Vector2) -> Curve2D:
	var curve := Curve2D.new()
	var reach := Vector2((to.x - from.x) / 2.0, 0.0)
	curve.add_point(from, Vector2.ZERO, reach)
	curve.add_point(to, -reach)
	return curve


# Printed across the centre of the Skill's seal behind its disc.
func _draw_tape() -> void:
	MenuGround.airmail(_seal, Rect2(0, _seal.size.y / 2.0 - 4.0, _seal.size.x, 8.0))


## Print each Connection on a strip of paper. A solid Skill colour joins Nodes that hold points,
## a dashed route marks every other Connection.
func _draw_lines() -> void:
	_lines.draw_set_transform(-_lines.position)
	var paper := get_theme_color(&"cut_edge", &"Sticker")
	var ink := get_theme_color(&"tile", &"Sticker")
	for node in _skill.tree_nodes():
		for connection in node.connections:
			var line := _curve(_spot(connection.from), node.position)
			var path := line.get_baked_points()
			_lines.draw_polyline(path, paper, LINE + 7.0, true)
			if _skill.rank(node) > 0 and (not connection.from or _skill.rank(connection.from) > 0):
				_lines.draw_polyline(path, _skill.colour(), LINE, true)
			else:
				for distance in range(0, floori(line.get_baked_length()), 14):
					var start := line.sample_baked(distance)
					_lines.draw_line(start, line.sample_baked(distance + 7), ink, 3.0, true)


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_content.position = inside.position
	_content.size = inside.size
	_show_labels()
