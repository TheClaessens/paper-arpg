class_name GearScreen
extends Control
## Compares exact pieces from the Satchel while the fox stays dressed in its current Appearance.
## The Inventory and the comparison scroll independently. Opening a Gear Socket temporarily
## replaces the Inventory with loose Stamps and preserves the two scroll positions.

signal back_pressed

const TileScene := preload("res://ui/gear_tile.tscn")
## The areas' headings, by GearPiece.Area.
const HEADINGS: Array[String] = ["Headwear", "Casting paw", "Back"]
## The bare head is no GearPiece, so the screen keeps its name.
const BARE_HEAD := "Bare head"
const EMPTY_SOCKET := "Empty socket"
const EMPTY_SOCKET_LINE := "Insert a stamp to use its effect while equipped."
const NO_STAMPS_LINE := "Find stamps in chests and enemy drops."
## The side of a Socket under the piece, in HUD units.
const SOCKET_SIDE := 76.0
## The grid's column, as wide as three tiles need; the fox's column takes this share of the rest.
const GRID_WIDTH := 376.0
const FOX_SHARE := 0.45
## The grid's tiles across, how far one tile's place is from the next, both ways, and the gap in that, in HUD
## units.
const COLUMNS := 3
const TILE_STEP := 106.0
const TILE_GAP := 16.0
## How many rows above and below those in view have their tiles too.
const ROWS_READY := 3
## The navy header, down from the safe area's margin, and the count's footer, up from it.
const HEADER := 73.0
const FOOTER := 32.0
const PARTS_HEIGHT := 118.0
const FOX_TOP := 72.0 # clear the Equipped plaque
## Keep the hat and foot inside the picture even on wide phones with controller hints.
const FOX_VIEW_HEIGHT := 1.4
const COMPARISON_SCROLL_SPEED := 720.0
const TAP_SLOP := 8.0
## How far from the middle of the fox's head, paw or tail a tap still opens that area. The nearest
## part wins, so the areas never overlap.
const TAP_REACH := 96.0
## How long the picture moves after Equip: the Standee's rock and the paper scraps.
const EQUIP_SECONDS := 0.5

## The Sounds of a tile or a Socket pressed, of a piece put on, of a Stamp stuck in or pressed into a better
## one, and of either taken off.
@export var press_sound: AudioStream
@export var equip_sound: AudioStream
@export var stick_sound: AudioStream
@export var take_off_sound: AudioStream

## Whose Appearance it changes. The pause menu hands it its own.
var player: Player
## The area shown.
var area := GearPiece.Area.HEADWEAR

var _selected: GearTile
var _pieces: Array[Gear] = []
var _piece_areas: Array[GearPiece.Area] = [] # distinguishes the three null choices
var _inventory_scroll := 0
var _comparison_scroll := 0
var _scroll_target := -1
var _selecting := false
var _acting := false
var _refresh_pending := false
var _pointer_release := false
var _pointer_at := Vector2.INF
var _pointer_cancelled := false
var _fox_press := Vector2.INF
var _scroll_stick := 0.0
var _shown: Dictionary[int, GearTile] = {} # the tiles there are, by their piece's place in _pieces
var _settling := false # the grid has yet to get its new length, and then scrolls to the selected tile
var _open: Gear # the piece whose Socket is open: the grid shows Stamps; null: it shows pieces
var _socket := 0 # which Socket of that piece
var _was: GearPiece # what the fox wore before the last Equip, while the Confirmation stamp shows
var _stamped := false # the Confirmation stamp shows
var _dragging := false # a finger drags the grid
var _focus_before_press: Control # what had focus before the last touch or click landed

@onready var _fox: StandeePicture = $Fox
@onready var _camera: Camera3D = ($Fox/View as SubViewport).get_camera_3d()
@onready var _view_width := _camera.size
@onready var _stats: StatList = %StatList
@onready var _about: ScrollContainer = %About
@onready var _heading: HBoxContainer = %Head
@onready var _piece_name: Label = %Name
@onready var _selected_piece: MarginContainer = %SelectedPiece
@onready var _tray: ScrollContainer = %Tray
@onready var _tiles: Control = %Tiles
@onready var _hints: ControllerHints = %Hints


func _ready() -> void:
	# The courtyard camera keeps its angle, but the live Standee draws over the arch print.
	_camera.cull_mask = 2
	for child: VisualInstance3D in _fox.standee.find_children("*", "VisualInstance3D", true, false):
		child.layers = 2
	($Fox/View/Scraps as CPUParticles3D).layers = 2
	set_process(false)
	visibility_changed.connect(_reset_pointer)
	Console.closed.connect(_cancel_pointer)
	for hint in _hints.get_children():
		PostPaper.title(hint.get_child(1) as Label, 22, &"post_cream")
	for each: GearPiece.Area in GearPiece.Area.values():
		_part_button(each).pressed.connect(_go_to_worn.bind(each, true))
	($Back as Button).pressed.connect(_leave)
	($AreaBar/Previous as Button).pressed.connect(_step.bind(-1))
	($AreaBar/Next as Button).pressed.connect(_step.bind(1))
	(%Equip as Button).pressed.connect(_act)
	(%Remove as Button).pressed.connect(_act)
	(%Press as Button).pressed.connect(_press_three)
	_fox.gui_input.connect(_tap_fox)
	var track := _tray.get_v_scroll_bar()
	track.theme_type_variation = &"DrawerTrack"
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE # a mark, not a control
	_tray.scroll_started.connect(_start_drag)
	_tray.scroll_ended.connect(func() -> void: _dragging = false)
	track.value_changed.connect(func(_to: float) -> void: _fill_grid())
	track.changed.connect(func() -> void:
		if _settling:
			_show_selected())
	get_viewport().size_changed.connect(_layout)
	# A wrapping Label is tall until it has its width, and the column keeps that height: fit again.
	($Details as Control).minimum_size_changed.connect(_layout)
	_about.get_v_scroll_bar().value_changed.connect(func(_to: float) -> void: _show_selected_piece())
	_heading.item_rect_changed.connect(_show_selected_piece)
	_piece_name.resized.connect(_show_selected_piece)
	_selected_piece.resized.connect(_selected_piece.queue_redraw)
	_selected_piece.draw.connect(_draw_selected_piece)
	PostPaper.back($Back as Button)
	PostPaper.title($Title as Label, 52, &"post_cream")
	PostPaper.title(_piece_name, 36)
	PostPaper.title(%SelectedName as Label, 26)
	PostPaper.title(%Heading as Label, 34, &"post_cream")
	PostPaper.title(%Gold as Label, 30, &"post_gold")
	PostPaper.title(%Owned as Label, 28, &"post_gold")
	PostPaper.title(%Equipped as Label, 27, &"post_cream")
	PostPaper.action(%Equip as Button, true)
	PostPaper.action(%Remove as Button, true)
	PostPaper.action(%Press as Button)
	($Wallet as Control).resized.connect(_layout)
	_layout()


## Dresses the picture's Standee in `appearance`, and keeps the screen up with changes made
## elsewhere (the Console's `gear`). Before it is ready (see StandeePicture.show_fox()).
func show_fox(appearance: Appearance) -> void:
	($Fox as StandeePicture).show_fox(appearance)


## Prefer unseen Gear on entry. Otherwise select what the fox wears in the last area.
func open(hidden: bool) -> void:
	if not player.satchel.changed.is_connected(_satchel_changed):
		player.satchel.changed.connect(_satchel_changed)
	_reset_pointer()
	_refresh_pending = false
	var unseen_area := -1
	for item: Resource in player.satchel.unseen:
		if item is Gear and item in player.satchel.gear:
			unseen_area = (item as Gear).piece.area
	_show_area(hidden, player.satchel.worn(area), unseen_area)


## Closes the open Socket and restores the piece and its two scroll positions.
func back() -> bool:
	if _open == null:
		return false
	var gear := _open
	var hidden := not _selected.has_focus(true)
	_show_area(hidden, gear)
	_restore_scroll(_inventory_scroll, _comparison_scroll)
	return true


func _leave() -> void:
	if _can_use_controls():
		back_pressed.emit()


## Shows the Controller hints while a controller is the device in use. Handed by the pause menu.
func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER
	_layout()


## What leads to a Spare being worn, or to the area where one is held.
func ways_to_wear() -> Array[Control]:
	if _open or _stamped or not is_instance_valid(_selected):
		return []
	if _can_act() and not _worn():
		return [%Equip as Control]
	for index: int in _shown:
		var tile := _shown[index]
		if tile.gear and not player.satchel.is_worn(tile.gear) and _in_tray(tile):
			return [tile]
	return []


## Leads to a visible Gear Socket, then to the loose Stamp or Stick in.
func ways_to_stick() -> Array[Control]:
	if not is_instance_valid(_selected):
		return []
	if _open:
		return [%Equip as Control] if not _worn() else [_tiles.get_child(-1) as Control]
	for child: GearTile in %Sockets.get_children():
		if child.stamp == null and _about.get_global_rect().encloses(child.get_global_rect()):
			return [child]
	for index: int in _shown:
		var tile := _shown[index]
		if tile.gear and tile.gear.stamps.has(null) and _in_tray(tile) and tile != _selected:
			return [tile]
	return []


func _in_tray(tile: GearTile) -> bool:
	return _tray.get_global_rect().encloses(tile.get_global_rect())


# Keep different rolls together by their GearPiece and put rarer rolls first.
func _show_area(hidden: bool, chosen: Gear, unseen_area := -1) -> void:
	_open = null
	_clear()
	(%Heading as Label).text = "Inventory"
	_show_arrows()
	var by_piece: Dictionary[GearPiece, Array] = {}
	for gear: Gear in player.satchel.gear:
		if not gear.piece.is_natural():
			(by_piece.get_or_add(gear.piece, []) as Array).append(gear)
	for place: GearPiece.Area in GearPiece.Area.values():
		if place != GearPiece.Area.HEADWEAR:
			_add_piece(place, null)
		for piece: GearPiece in player.appearance.body.pieces_for(place):
			var alike: Array = by_piece.get(piece, [])
			alike.sort_custom(func(a: Gear, b: Gear) -> bool:
				return a.rarity > b.rarity or (a.rarity == b.rarity and a.stamps.size() > b.stamps.size()))
			for gear: Gear in alike:
				_add_piece(place, gear)
		if place == GearPiece.Area.HEADWEAR:
			_add_piece(place, null)
	var index := _gear_index(area, chosen)
	for each in _pieces.size():
		if _piece_areas[each] == unseen_area and _pieces[each] in player.satchel.unseen:
			index = each
			break
	_make_room(_pieces.size())
	_fill_grid(index)
	_stamped = false
	_go_to(_shown[index], hidden)


func _add_piece(place: GearPiece.Area, gear: Gear) -> void:
	_pieces.append(gear)
	_piece_areas.append(place)


func _gear_index(place: GearPiece.Area, gear: Gear) -> int:
	for index in _pieces.size():
		if _piece_areas[index] == place and _pieces[index] == gear:
			return index
	return _gear_index(place, null)


func _go_to_worn(place: GearPiece.Area, hidden: bool) -> void:
	if _open or not _can_use_controls() or _refresh_if_pending():
		return
	var index := _gear_index(place, player.satchel.worn(place))
	_fill_grid(index)
	_go_to(_shown[index], hidden)


func _part_button(place: GearPiece.Area) -> GearTile:
	return ($Parts as HBoxContainer).get_child(place).get_child(0) as GearTile


# The Stamps for Socket `socket` of `gear`: first what it holds, then each kind of loose one, higher
# grades first. Select `chosen` among the loose copies, or else the Socket's contents.
func _open_socket(gear: Gear, socket: int, hidden: bool, chosen: Stamp = null) -> void:
	_open = gear
	_socket = socket
	var held := gear.stamps
	(%Heading as Label).text = "Stamps"
	_clear()
	_show_arrows()
	_new_tile().show_stamp(held[socket], 1, true)
	# Counted from what the player has: asking for every kind and grade would read the others from disk.
	var copies: Dictionary[Stamp, int] = {}
	for stamp in player.satchel.stamps:
		copies[stamp] = copies.get(stamp, 0) + 1
	var loose := copies.keys()
	loose.sort_custom(func(a: Stamp, b: Stamp) -> bool:
		return a.grade > b.grade if a.kind == b.kind else Stamp.KINDS.find(a.kind) < Stamp.KINDS.find(b.kind))
	for stamp: Stamp in loose:
		var tile := _new_tile()
		tile.show_stamp(stamp, copies[stamp])
		tile.mark(stamp in player.satchel.unseen)
	_make_room(_tiles.get_child_count())
	_start_on(func(tile: GearTile) -> bool:
		return chosen != null and tile.get_index() > 0 and tile.stamp == chosen, hidden)


func _clear() -> void:
	_show_count()
	_retire(_tiles)
	_pieces.clear()
	_piece_areas.clear()
	_scroll_target = -1
	_shown.clear()
	_tray.scroll_vertical = 0


# Frees the tiles in `holder`. They stay in the scene until the frame ends, as one may be handling this press.
func _retire(holder: Control) -> void:
	for old in holder.get_children():
		(old as Control).reparent($Retired, false)
		old.queue_free()


# As large as `count` tiles need, whether or not they are there, so the scroll bar is as long as for all.
func _make_room(count: int) -> void:
	var room := Vector2(COLUMNS, ceili(float(count) / COLUMNS)) * TILE_STEP
	_tiles.custom_minimum_size = room - Vector2.ONE * TILE_GAP


# Gives a tile to each piece in and near the view, and to those around the selected tile, the focused one
# and the piece at `near`, so focus finds its next tile there. Tiles far from all of these move to where one
# is missing, so there are never many, however full the Satchel. The Tab key goes by the children's order and
# around from the first to the last: they stay in the grid's order, and both ends always have their tiles.
func _fill_grid(near := 0) -> void:
	var focused := get_viewport().gui_get_focus_owner() as GearTile
	var wanted: Dictionary[int, bool] = {}
	_want_rows(wanted, 0, 1)
	_want_rows(wanted, (_pieces.size() - 1) / COLUMNS, _pieces.size() / COLUMNS)
	_want_rows(wanted, floori(_tray.scroll_vertical / TILE_STEP) - ROWS_READY,
			ceili((_tray.scroll_vertical + _tray.size.y) / TILE_STEP) + ROWS_READY)
	for index: Variant in [near, _shown.find_key(_selected), _shown.find_key(focused)]:
		if index != null:
			_want_rows(wanted, (index as int) / COLUMNS - 1, (index as int) / COLUMNS + 1)
	if _shown.has_all(wanted.keys()):
		return
	var free := _shown.keys().filter(func(index: int) -> bool: return index not in wanted)
	for index in wanted:
		if index in _shown:
			continue
		var tile: GearTile
		if free.is_empty():
			tile = _new_tile()
		else:
			tile = _shown[free[-1]]
			_shown.erase(free.pop_back())
		_shown[index] = tile
		var gear := _pieces[index]
		_place(tile, index)
		var place := _piece_areas[index]
		tile.show_gear(gear, _art(gear, place), gear == player.satchel.worn(place))
		tile.mark(gear != null and gear in player.satchel.unseen)
	_shown.sort()
	var tiles := _shown.values()
	for index in tiles.size():
		_tiles.move_child(tiles[index] as GearTile, index)


# Adds to `wanted` the places of the pieces in rows `from` to `to`.
func _want_rows(wanted: Dictionary[int, bool], from: int, to: int) -> void:
	for index in range(maxi(0, from * COLUMNS), mini(_pieces.size(), (to + 1) * COLUMNS)):
		wanted[index] = true


func _place(tile: GearTile, index: int) -> void:
	tile.position = Vector2(index % COLUMNS, index / COLUMNS) * TILE_STEP


# Selects the first tile that `fits`, or else the first one.
func _start_on(fits: Callable, hidden: bool) -> void:
	_stamped = false
	var first := _tiles.get_child(0) as GearTile
	for tile: GearTile in _tiles.get_children():
		if fits.call(tile):
			first = tile
			break
	_go_to(first, hidden)


func _go_to(tile: GearTile, hidden: bool) -> void:
	if tile != _selected:
		_stamped = false
		_select(tile)
	tile.grab_focus(hidden)
	_show_selected()


# Reveal the tile with the smallest scroll change. A longer list may need one layout pass.
func _show_selected() -> void:
	var top := _tray.scroll_vertical
	var y := _selected.position.y
	var bottom := y + TILE_STEP
	if _scroll_target >= 0:
		_tray.scroll_vertical = _scroll_target
	elif y < top:
		_tray.scroll_vertical = floori(y)
	elif bottom > top + _tray.size.y:
		_tray.scroll_vertical = ceili(bottom - _tray.size.y)
	_settling = _tray.get_v_scroll_bar().max_value < _tiles.custom_minimum_size.y


func _restore_scroll(inventory: int, comparison: int) -> void:
	_scroll_target = inventory
	_show_selected()
	_finish_restore.call_deferred(inventory, comparison, _selected)


func _finish_restore(inventory: int, comparison: int, tile: GearTile) -> void:
	if tile != _selected or not is_visible_in_tree():
		return
	_tray.scroll_vertical = inventory
	_about.scroll_vertical = comparison
	_scroll_target = -1


func _new_tile() -> GearTile:
	var tile: GearTile = TileScene.instantiate()
	_tiles.add_child(tile)
	_place(tile, tile.get_index())
	tile.focus_entered.connect(_choose.bind(tile))
	tile.pressed.connect(_press_tile.bind(tile))
	return tile


# Shoulder navigation stays available in Inventory. Visible arrows belong to multi-Socket Gear.
func _show_arrows() -> void:
	var sockets := _open != null and _open.stamps.size() > 1
	(%Owned as Control).visible = _open == null
	($AreaBar/Previous as Button).visible = sockets
	($AreaBar/Next as Button).visible = sockets
	_hints.set_word("RB", "Area" if _open == null else "Socket" if sockets else "")


func _art(gear: Gear, place: GearPiece.Area) -> Texture2D:
	var piece := _piece(gear, place)
	return piece.texture if piece else player.appearance.body.portrait.neutral


func _piece(gear: Gear, place: GearPiece.Area) -> GearPiece:
	if gear:
		return gear.piece
	for piece: GearPiece in player.appearance.body.pieces_for(place):
		if piece.is_natural():
			return piece
	return null


func _show_count() -> void:
	var loose := player.satchel.stamps.size()
	(%Count as Label).text = "1 stamp" if loose == 1 else "%d stamps" % loose
	(%Gold as Label).text = str(player.satchel.gold)
	(%Owned as Label).text = str(player.satchel.gear.size())
	for place: GearPiece.Area in GearPiece.Area.values():
		var worn := player.satchel.worn(place)
		var button := _part_button(place)
		button.show_gear(worn, _art(worn, place), false, false)
		button.tooltip_text = worn.title() if worn else _title(_piece(null, place))


# Mutations elsewhere can emit several signals in a row. Refresh once from the complete state.
func _satchel_changed() -> void:
	if is_visible_in_tree() and not _acting and not _selecting and not _refresh_pending:
		_refresh_pending = true
		_refresh_if_pending.call_deferred()


func _refresh_if_pending() -> bool:
	if not _refresh_pending:
		return false
	_refresh_pending = false
	if not is_visible_in_tree() or not is_instance_valid(_selected):
		return false
	_pointer_cancelled = true
	var hidden := not _selected.has_focus(true)
	var gear := _open if _open else _selected.gear
	var confirmed := _open == null and _stamped and player.satchel.is_worn(gear)
	var inventory := _inventory_scroll if _open else _tray.scroll_vertical
	var comparison := _comparison_scroll if _open else _about.scroll_vertical
	if _open and _open in player.satchel.gear and _socket < _open.stamps.size():
		var chosen := null if _worn() else _selected.stamp
		_open_socket(_open, _socket, hidden, chosen)
		return true
	if gear != null and gear not in player.satchel.gear:
		gear = player.satchel.worn(area)
	_show_area(hidden, gear)
	if confirmed:
		_confirm()
	_restore_scroll(inventory, comparison)
	return true


# Focus moved here by a press: that selects. Not while a finger is down: it may yet drag the
# grid, which gives focus back; a tap selects as it lets go (_press_tile()).
func _choose(tile: GearTile) -> void:
	if not _dragging and _pointer_at == Vector2.INF and tile != _selected and not Console.is_open():
		if _refresh_pending:
			return
		_stamped = false
		_select(tile)
		if tile.position.y == 0.0:
			_tray.scroll_vertical = 0


# A tap that didn't drag selects; A, its focus showing, acts.
func _press_tile(tile: GearTile) -> void:
	if _dragging or not _can_use_controls() or _refresh_if_pending():
		return
	if tile != _selected:
		_stamped = false
		_select(tile)
	if not _pointer_release and tile.has_focus(true) and _can_act():
		_act()
	else:
		Sounds.play(press_sound)


func _select(tile: GearTile) -> void:
	_selected = tile
	if _open == null:
		area = _piece_areas[_shown.find_key(tile) as int]
	for each: GearTile in _tiles.get_children():
		each.select(each == tile)
	tile.mark(false)
	_selecting = true
	if tile.gear:
		player.satchel.see(tile.gear)
	if tile.stamp:
		player.satchel.see(tile.stamp)
	_selecting = false
	_show_details()
	_about.scroll_vertical = 0


func _worn() -> bool:
	return _selected.get_index() == 0 if _open else _selected.gear == player.satchel.worn(area)


# The selected piece's or Stamp's art, name, subtitle, lines and action, and the hints' words.
func _show_details() -> void:
	if _open:
		_show_stamp()
	else:
		_show_piece()
	var gear := _selected.gear if _open == null else null
	(%SelectedName as Label).text = _piece_name.text if gear else ""
	if gear:
		(%SelectedRarity as RarityMark).rarity = gear.rarity
	_show_selected_piece()
	var acts := _can_act()
	(%Equip as Control).visible = acts and not _worn()
	(%Remove as Control).visible = acts and _worn()
	(%Stamp as Control).visible = _stamped
	var does := "" if not acts else ("Take out" if _worn() else "Stick in") if _open else "Remove" if _worn() else "Equip"
	(%Equip as Button).text = "Stick in" if _open else "Equip"
	(%Remove as Button).text = "Take out" if _open else "Remove"
	(%Stamp.get_node(^"Word") as Label).text = "Stuck in" if _open else "Equipped"
	_hints.set_word("A", does)


# Leave the strip in the column's layout so the comparison ends above it even at maximum scroll.
func _show_selected_piece() -> void:
	# The name starts at the top of Head. Its Rarity can still be visible on the next line.
	var bottom := _heading.position.y + _piece_name.size.y
	_selected_piece.visible = not (%SelectedName as Label).text.is_empty() and _about.scroll_vertical >= bottom


func _draw_selected_piece() -> void:
	var cream := _selected_piece.get_theme_color(&"post_cream", &"Sticker")
	var border := Color(_selected_piece.get_theme_color(&"post_brown", &"Sticker"), 0.48)
	PostPaper.ticket(_selected_piece, Rect2(Vector2.ONE, _selected_piece.size - Vector2(2, 2)),
			cream, border, 2.0, 7.0)


func _show_piece() -> void:
	var gear := _selected.gear
	var piece := _piece(gear, area)
	var now := player.satchel.worn(area)
	(%Area as Label).text = HEADINGS[area].to_upper()
	(%Art.get_parent() as Control).hide()
	(%Rarity as RarityMark).visible = gear != null
	if gear:
		(%Rarity as RarityMark).rarity = gear.rarity
	_piece_name.text = gear.title() if gear else _title(piece)
	(%Stars as GradeStars).grade = 0
	(%Tick as Control).visible = _worn()
	_say(_with_rarity(gear, "equipped") if _worn() else Rarity.word(gear.rarity) if gear else "", _worn())
	var bonuses := %Stats as Label
	var lines := gear.stat_lines() if gear else PackedStringArray()
	if gear and not gear.ranks.is_empty():
		lines.append("Workbench rank %d" % gear.ranks.size())
	bonuses.text = "\n".join(lines)
	bonuses.visible = not lines.is_empty()
	var other := ""
	if not _worn():
		other = _comparison_for(now, area)
	elif _stamped and _was:
		other = "Previously wore %s" % _was.title
	_stats.show()
	_stats.show_stats(player.satchel, area, gear)
	_describe(piece.power_line if gear and gear.has_power() else "", other, not _worn())
	(%Press as Control).hide()
	_hints.set_word("Y", "")
	_show_sockets(gear)


func _comparison_for(gear: Gear, place: GearPiece.Area) -> String:
	var power_line := gear.piece.power_line if gear and gear.has_power() else "No extra power."
	var name_line := gear.title() if gear else _title(_piece(null, place))
	if gear:
		name_line += " · " + Rarity.word(gear.rarity)
	return "%s\n%s" % [name_line, power_line]


func _show_stamp() -> void:
	(%Area as Label).text = "SOCKET %d · %s" % [_socket + 1, _open.title()]
	(%Art.get_parent() as Control).show()
	var stamp := _selected.stamp
	var loose := player.satchel.stamps.count(stamp)
	(%Art as TextureRect).texture = stamp.texture if stamp else GearTile.EMPTY
	_piece_name.text = stamp.title if stamp else EMPTY_SOCKET
	(%Stars as GradeStars).grade = stamp.grade if stamp else 0
	(%Tick as Control).visible = false
	(%Rarity as Control).visible = false
	(%Stats as Label).visible = false
	_stats.hide()
	_say("In %s" % _open.title() if _worn() else "%d loose" % loose, _worn())
	var hint := EMPTY_SOCKET_LINE if player.satchel.stamps else NO_STAMPS_LINE
	_describe(stamp.line if stamp else hint)
	var presses := stamp != null and not _worn() and player.satchel.can_press(stamp)
	(%Press as Control).visible = presses
	if presses:
		(%Press as Button).text = "Press %d for an upgrade" % Satchel.PRESSED
	_hints.set_word("Y", "Press %d" % Satchel.PRESSED if presses else "")
	(%SocketRow as Control).hide()
	_hints.set_word("X", "")


# `words` after the Rarity of `gear`: "Epic, equipped". Without Gear just the words.
func _with_rarity(gear: Gear, words: String) -> String:
	return "%s, %s" % [Rarity.word(gear.rarity), words] if gear else words[0].to_upper() + words.substr(1)


func _say(words: String, worn: bool) -> void:
	(%Words as Label).text = words
	(%Words as Label).theme_type_variation = &"GearEquipped" if worn else &"GearReplaces"


# The lines under the rule, each hidden when there is nothing to say.
func _describe(power: String, instead := "", replaces := false) -> void:
	(%ReplaceHeading as Label).visible = replaces
	var effect := %Power as Label
	var comparison := %Instead as Label
	effect.text = power
	effect.visible = not power.is_empty()
	comparison.text = instead
	comparison.visible = not instead.is_empty()


# `gear`'s Sockets under it. The first empty one has a dot while there is a loose Stamp for it.
func _show_sockets(gear: Gear) -> void:
	_retire(%Sockets as Control)
	var held: Array[Stamp] = []
	if gear:
		held = gear.stamps
	var first_empty := held.find(null)
	for index in held.size():
		var socket: GearTile = TileScene.instantiate()
		socket.custom_minimum_size = Vector2.ONE * SOCKET_SIDE
		socket.focus_mode = Control.FOCUS_NONE
		%Sockets.add_child(socket)
		socket.show_stamp(held[index])
		socket.mark(index == first_empty and not player.satchel.stamps.is_empty())
		socket.pressed.connect(_press_socket.bind(index))
		if index == maxi(first_empty, 0):
			socket.shortcut = _socket_shortcut()
			socket.shortcut_in_tooltip = false
	(%SocketRow as Control).visible = not held.is_empty()
	(%EmptySocket as Control).visible = held.size() == 1 and first_empty == 0
	_hints.set_word("X", "Stamps" if held else "")


static func _socket_shortcut() -> Shortcut:
	var x := InputEventJoypadButton.new()
	x.button_index = JOY_BUTTON_X
	var shortcut := Shortcut.new()
	shortcut.events = [x]
	return shortcut


# Opens it on its best loose Stamp when it is empty, else on what it holds.
func _press_socket(index: int) -> void:
	if not _can_use_controls() or _refresh_if_pending() or _open:
		return
	var gear := _selected.gear
	if gear == null or gear not in player.satchel.gear or index >= gear.stamps.size():
		return
	Sounds.play(press_sound)
	_inventory_scroll = _tray.scroll_vertical
	_comparison_scroll = _about.scroll_vertical
	var empty := gear.stamps[index] == null
	_open_socket(gear, index, not _selected.has_focus(true))
	if empty and _tiles.get_child_count() > 1:
		(_tiles.get_child(1) as GearTile).grab_focus(not _selected.has_focus(true))
		_select(_tiles.get_child(1) as GearTile)


# Whether the selected tile has an action now: not for a natural part, a bare head or an empty Socket,
# nor while the Confirmation stamp holds the last result.
func _can_act() -> bool:
	if _stamped:
		return false
	return _selected.stamp != null if _open else _selected.gear != null


func _title(piece: GearPiece) -> String:
	return piece.title if piece else BARE_HEAD


# Equip for a Spare, Remove for worn Gear, or stick a Stamp in and take it out.
func _act() -> void:
	if not _can_use_controls() or _refresh_if_pending() or not _can_act():
		return
	var hidden := not _selected.has_focus(true)
	if _open:
		_act_on_stamp(_selected.stamp, hidden)
		return
	var gear := _selected.gear
	if gear not in player.satchel.gear:
		_satchel_changed()
		return
	var removing := _worn()
	var was := _piece(player.satchel.worn(area), area)
	_acting = true
	var refused := player.satchel.take_off(area) if removing else player.satchel.wear(gear)
	_acting = false
	if not refused.is_empty():
		return
	Sounds.play(take_off_sound if removing else equip_sound)
	_show_count()
	for index: int in _shown:
		if _piece_areas[index] == area:
			var tile := _shown[index]
			var each := _pieces[index]
			tile.show_gear(each, _art(each, area), each == player.satchel.worn(area))
			tile.select(tile == _selected)
	if removing:
		_go_to_worn(area, hidden)
		return
	_was = was
	_confirm()
	_celebrate()


func _act_on_stamp(stamp: Stamp, hidden: bool) -> void:
	var removing := _worn()
	_acting = true
	var refused := player.satchel.take_out(_open, _socket) if removing else player.satchel.stick(_open, stamp, _socket)
	_acting = false
	if not refused.is_empty():
		return
	Sounds.play(take_off_sound if removing else stick_sound)
	_open_socket(_open, _socket, hidden)
	if not removing:
		_confirm()
		if player.satchel.is_worn(_open):
			_celebrate()


# The Confirmation stamp over the action, until another tile is selected.
func _confirm() -> void:
	_stamped = true
	_show_details()


# Three of the selected Stamp become one of the next grade, which is then selected.
func _press_three() -> void:
	if not _can_use_controls() or _refresh_if_pending() or _open == null or _worn() or _selected.stamp == null:
		return
	var better := _selected.stamp.next()
	_acting = true
	var refused := player.satchel.press(_selected.stamp)
	_acting = false
	if refused.is_empty():
		Sounds.play(stick_sound)
		_open_socket(_open, _socket, not _selected.has_focus(true), better)


# The Standee rocks forward as it does on a release, its print unchanged, and paper scraps burst
# from the part that changed.
func _celebrate() -> void:
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		return
	var standee := _fox.standee
	standee.release(&"idle")
	_fox.burst(standee.print_point(_middle(area)))
	_fox.play(EQUIP_SECONDS)


# Where `of` shows on the idle print, in texture pixels from the foot.
func _middle(of: GearPiece.Area) -> Vector2:
	var body := player.appearance.body
	return GearPrint.middle(body, 0, of, player.appearance.worn(of)) * body.resolution


func _step(by: int) -> void:
	if not _can_use_controls() or _refresh_if_pending():
		return
	if _open:
		_open_socket(_open, posmod(_socket + by, _open.stamps.size()), not _selected.has_focus(true))
		return
	var there := posmod(area + by, HEADINGS.size()) as GearPiece.Area
	_go_to_worn(there, not _selected.has_focus(true))


# A tap or a click on the fox opens the area of the part nearest it, if it is near enough.
func _tap_fox(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		_fox_press = press.position
		accept_event()
		return
	var was := _fox_press
	_fox_press = Vector2.INF
	if not _can_use_controls() or press.canceled or was.distance_to(press.position) > TAP_SLOP:
		return
	var nearest := -1
	var best := TAP_REACH
	for each in HEADINGS.size():
		var part := _fox.standee.print_point(_middle(each as GearPiece.Area))
		var gap := press.position.distance_to(_fox.shown_at(part))
		if gap < best:
			nearest = each
			best = gap
	if nearest >= 0:
		_go_to_worn(nearest as GearPiece.Area, true)
		accept_event()


# Godot focuses the tile a finger lands on; a drag gives focus back to where it was. The tray doesn't follow
# it there: it would jump away from the finger, and end the drag.
func _start_drag() -> void:
	_dragging = true
	_pointer_cancelled = true
	_restore_pointer_focus()


func _restore_pointer_focus() -> void:
	if (is_instance_valid(_focus_before_press) and _focus_before_press.is_visible_in_tree()
			and _focus_before_press != get_viewport().gui_get_focus_owner()):
		_tray.follow_focus = false
		_focus_before_press.grab_focus(true)
		_tray.follow_focus = true


# Capture the pointer before Godot focuses the tile it lands on.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if Console.is_open():
		_pointer_cancelled = true
		_scroll_stick = 0.0
		set_process(false)
		return
	_track_pointer(event)
	var motion := event as InputEventJoypadMotion
	if motion and motion.axis == JOY_AXIS_RIGHT_Y:
		_scroll_stick = motion.axis_value if absf(motion.axis_value) > 0.22 else 0.0
		set_process(_scroll_stick != 0.0)
	var key := event as InputEventKey
	if key and key.pressed and key.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		var sign := -1.0 if key.keycode == KEY_PAGEUP else 1.0
		_about.scroll_vertical += roundi(sign * _about.size.y * 0.85)
		get_viewport().set_input_as_handled()
	var shoulder := event as InputEventJoypadButton
	if _open == null and shoulder and shoulder.pressed:
		if shoulder.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			_step(-1 if shoulder.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
			get_viewport().set_input_as_handled()


# Follows the press from where it lands: moving too far or a cancelled release takes the tap away.
func _track_pointer(event: InputEvent) -> void:
	var pointer := event as InputEventMouseButton
	if pointer and pointer.button_index == MOUSE_BUTTON_LEFT:
		if pointer.pressed:
			_focus_before_press = get_viewport().gui_get_focus_owner()
			_pointer_at = pointer.position
			_pointer_cancelled = pointer.canceled
			_pointer_release = false
		else:
			var at := pointer.position
			_pointer_cancelled = _pointer_cancelled or pointer.canceled or at.x < 0 or at.y < 0 or at.distance_to(_pointer_at) > TAP_SLOP
			_pointer_at = Vector2.INF
			_pointer_release = true
			if _pointer_cancelled:
				_restore_pointer_focus()
			_focus_before_press = null
			_clear_release.call_deferred()
	elif _pointer_at != Vector2.INF:
		var moved := event as InputEventMouseMotion
		if moved and moved.position.distance_to(_pointer_at) > TAP_SLOP:
			_pointer_cancelled = true
		elif pointer and pointer.pressed:
			_pointer_cancelled = true


func _process(delta: float) -> void:
	if not Console.is_open():
		_about.scroll_vertical += roundi(_scroll_stick * COMPARISON_SCROLL_SPEED * delta)


func _clear_release() -> void:
	_pointer_release = false


func _can_use_controls() -> bool:
	return not Console.is_open() and _pointer_at == Vector2.INF and not (_pointer_release and _pointer_cancelled)


func _reset_pointer() -> void:
	_fox_press = Vector2.INF
	_focus_before_press = null
	_pointer_at = Vector2.INF
	_pointer_cancelled = true
	_pointer_release = false
	_scroll_stick = 0.0
	_dragging = false
	set_process(false)
	if not is_visible_in_tree():
		($Fox/View as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
		_fox.standee.process_mode = Node.PROCESS_MODE_DISABLED


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_node_ready():
		_cancel_pointer()


func _cancel_pointer() -> void:
	_restore_pointer_focus()
	_reset_pointer()


func _draw() -> void:
	var header := _fox.position.y - FOX_TOP
	var panel := ($Details as Control).position.x - 26.0
	var navy := get_theme_color(&"post_navy", &"Sticker")
	draw_rect(Rect2(Vector2.ZERO, size), navy)
	PostPaper.sheet(self, Rect2(panel, header, size.x - panel, size.y - header))
	PostPaper.arch(self, _fox.get_rect().grow_side(SIDE_TOP, FOX_TOP))
	draw_dashed_line(Vector2(_fox.size.x + 8.0, header + 6.0),
			Vector2(_fox.size.x + 8.0, size.y - 6.0), Color(get_theme_color(&"post_cream", &"Sticker"), 0.4), 1.0, 7.0)
	if _hints.visible:
		var y := _hints.position.y - 6.0
		draw_rect(Rect2(0, y, size.x, size.y - y), navy)
	PostPaper.header(self, header)
	PostPaper.ticket(self, ($Wallet as Control).get_rect().grow(10.0),
			get_theme_color(&"post_dark", &"Sticker"), get_theme_color(&"post_gold", &"Sticker"))


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	var grid := roundf(inside.position.x + (inside.size.x - GRID_WIDTH) * FOX_SHARE)
	var details := grid + GRID_WIDTH
	var header := inside.position.y + HEADER
	var bottom := inside.end.y - (52.0 if _hints.visible else 0.0)
	var footer := bottom - FOOTER
	_fox.position = Vector2(0, header + FOX_TOP)
	_fox.size = Vector2(grid, bottom - _fox.position.y - PARTS_HEIGHT)
	_camera.size = maxf(_view_width, FOX_VIEW_HEIGHT * _fox.size.aspect())
	var parts := $Parts as Control
	parts.position = Vector2(inside.position.x, _fox.position.y + _fox.size.y + 12.0)
	parts.size = Vector2(grid - inside.position.x - 12.0, PARTS_HEIGHT - 12.0)
	var equipped := %Equipped as Control
	equipped.position = Vector2((grid - equipped.size.x) * 0.5, header + 12.0)
	($Back as Control).position = inside.position
	($Title as Control).position = inside.position + Vector2(92, -4)
	var gold := $Wallet as Control
	gold.position = Vector2(inside.end.x - gold.size.x, inside.position.y + 8.0)
	var bar := $AreaBar as Control
	bar.position = Vector2(grid + 20.0, header)
	bar.size = Vector2(GRID_WIDTH - 40.0, 72.0)
	_tray.position = Vector2(grid + 18.0, bar.position.y + bar.size.y)
	_tray.size = Vector2(GRID_WIDTH - 36.0, footer - _tray.position.y)
	var count := $Footer as Control
	count.position = Vector2(grid, footer)
	count.size = Vector2(GRID_WIDTH, FOOTER)
	var column := $Details as Control
	column.position = Vector2(details + 26.0, header + 16.0)
	column.size = Vector2(inside.end.x - column.position.x, bottom - column.position.y)
	_hints.position = Vector2(inside.position.x, bottom + 14.0)
	_hints.size = Vector2(inside.size.x, 36.0)
	_fill_grid()
	queue_redraw()
