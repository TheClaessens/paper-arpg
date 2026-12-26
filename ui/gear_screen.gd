class_name GearScreen
extends Control
## The Gear screen (see GLOSSARY.md), opened from the pause menu's Gear Postal tag, as approved in
## .scratch/fox-gear-mvp2/spec.md. Three columns under a navy header:
## - left, the fox's own Standee in the courtyard, wearing what it wears, over its Stats and what the
##   selected piece would change about them (StatList). A tap on its head, casting paw or tail opens that
##   area;
## - middle, the area between its arrows (the shoulder buttons too), and the area's pieces three
##   across in one scrolling grid: first the piece the fox wears, checked (the bare head or a
##   natural part too), then the area's Spares, pieces of the same kind together, the rarest first.
##   Yellow marks the selected tile. The count of loose Stamps and the player's Gold stay below;
## - right, the selected piece: its art in a stamp, its name, its Rarity with "equipped" or what it
##   replaces, its Stats, a legendary one's power, what the worn piece does instead and its line, which
##   scroll when long, its Sockets, and its action: Equip for a Spare, Remove for worn Gear, none for the
##   bare head or a natural part.
## Pressing a Socket (X for the first empty one) opens it: the grid then shows Stamps, first what the
## Socket holds, then the loose ones, and the arrows go from Socket to Socket. The action sticks a Stamp
## in or takes it out, and three loose ones alike can be pressed (Y). Back returns to the pieces.
## A red dot marks what is new.
## Selecting only browses. Equip puts the piece on: the Standee rocks, paper scraps fly from the
## part, the grid goes back to its top with the new piece checked, and the Confirmation stamp
## holds the result until another tile is selected. Remove puts the bare head or the natural part
## back. Opening the screen or changing area selects the first tile, or on opening a new piece.
## Focus stays in the grid, and moving it selects. A acts on the selected tile; Back, Esc, Start
## and B go to the pause menu, which hears those and asks back() first.

## Back was pressed.
signal back_pressed

const TileScene := preload("res://ui/gear_tile.tscn")
## The areas' headings, by GearPiece.Area.
const HEADINGS: Array[String] = ["Headwear", "Casting paw", "Back"]
## The bare head is no GearPiece, so the screen keeps its name and line.
const BARE_HEAD := "Bare head"
const EMPTY_SOCKET := "Empty socket"
const EMPTY_SOCKET_LINE := "A stamp here helps every skill while you wear this."
const NO_STAMPS_LINE := "A stamp here helps every skill while you wear this. Get stamps from enemies and chests."
## The side of a Socket under the piece, in HUD units.
const SOCKET_SIDE := 76.0
const BARE_HEAD_LINE := "The wind has a clear run between your ears."
## The grid's column, as wide as three tiles need; the fox's column takes this share of the rest.
const GRID_WIDTH := 350.0
const FOX_SHARE := 180.0 / 395.0
## The grid's tiles across, how far one tile's place is from the next, both ways, and the gap in that, in HUD
## units.
const COLUMNS := 3
const TILE_STEP := 106.0
const TILE_GAP := 16.0
## How many rows above and below those in view have their tiles too.
const ROWS_READY := 3
## The navy header, down from the safe area's margin, and the count's footer, up from it.
const HEADER := 73.0
const FOOTER := 83.0
## How far from the middle of the fox's head, paw or tail a tap still opens that area. The nearest
## part wins, so the areas never overlap.
const TAP_REACH := 160.0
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
var _pieces: Array[Gear] = [] # the area's, in the grid's order: null first for a bare head or a natural part
var _shown: Dictionary[int, GearTile] = {} # the tiles there are, by their piece's place in _pieces
var _settling := false # the grid has yet to get its new length, and then scrolls to the selected tile
var _open: Gear # the piece whose Socket is open: the grid shows Stamps; null: it shows pieces
var _socket := 0 # which Socket of that piece
var _was: GearPiece # what the fox wore before the last Equip, while the Confirmation stamp shows
var _stamped := false # the Confirmation stamp shows
var _dragging := false # a finger drags the grid
var _focus_before_press: Control # what had focus before the last touch or click landed

@onready var _fox: StandeePicture = $Fox
@onready var _stats: StatList = $Stats
@onready var _tray: ScrollContainer = %Tray
@onready var _tiles: Control = %Tiles
@onready var _hints: ControllerHints = %Hints


func _ready() -> void:
	($Back as Button).pressed.connect(back_pressed.emit)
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
	_layout()


## Dresses the picture's Standee in `appearance`, and keeps the screen up with changes made
## elsewhere (the Console's `gear`). Before it is ready (see StandeePicture.show_fox()).
func show_fox(appearance: Appearance) -> void:
	($Fox as StandeePicture).show_fox(appearance)
	appearance.printed.connect(_follow_appearance)


## Opens on the area last shown, its first tile selected. With `hidden` (opened by a tap or a
## click), focus doesn't show until a controller or key press.
func open(hidden: bool) -> void:
	_dragging = false
	for item in player.satchel.unseen:
		if item is Gear:
			area = (item as Gear).piece.area
	_show_area(hidden)
	for index in _pieces.size():
		if _pieces[index] and _pieces[index] in player.satchel.unseen:
			_fill_grid(index)
			_go_to(_shown[index], hidden)
			break


## Closes the open Socket. False if there is none: then the screen itself closes.
func back() -> bool:
	if _open == null:
		return false
	_show_area(not _selected.has_focus(true), _open)
	return true


## Shows the Controller hints while a controller is the device in use. Handed by the pause menu.
func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER


## What leads to a Spare being worn: its tile, and Equip once it is selected; or the arrow to the next area
## when none is shown.
func ways_to_wear() -> Array[Control]:
	if _open or _stamped:
		return []
	if not _worn():
		return [%Equip as Control]
	return [_tiles.get_child(1) as Control if _tiles.get_child_count() > 1 else $AreaBar/Next as Control]


## What leads to a Stamp in a Socket: a piece's first empty Socket, then a loose Stamp, then Stick in; or the
## arrow to the next area when the selected piece has no empty Socket.
func ways_to_stick() -> Array[Control]:
	if _open:
		return [%Equip as Control if not _worn() else _tiles.get_child(-1) as Control]
	var empty := _selected.gear.stamps.find(null) if _selected.gear else -1
	return [%Sockets.get_child(empty) as Control if empty >= 0 else $AreaBar/Next as Control]


# The area's tiles afresh, the worn piece first, then its Spares in the body's order, the rarest of a kind
# first and then the one with the most Sockets; `chosen` or else the first selected, the grid at its top.
func _show_area(hidden: bool, chosen: Gear = null) -> void:
	_open = null
	(%Heading as Label).text = HEADINGS[area]
	_clear()
	_show_arrows()
	var spares: Dictionary[GearPiece, Array] = {} # by what they are, in one pass over the Satchel
	for gear in player.satchel.gear:
		if gear.piece.area == area and not player.satchel.is_worn(gear):
			(spares.get_or_add(gear.piece, []) as Array).append(gear)
	_pieces = [player.satchel.worn(area)]
	for piece in player.appearance.body.pieces_for(area):
		var alike: Array = spares.get(piece, [])
		alike.sort_custom(func(a: Gear, b: Gear) -> bool:
			return a.rarity > b.rarity or (a.rarity == b.rarity and a.stamps.size() > b.stamps.size()))
		_pieces.append_array(alike)
	_make_room(_pieces.size())
	_fill_grid(maxi(0, _pieces.find(chosen)))
	_start_on(func(tile: GearTile) -> bool: return chosen != null and tile.gear == chosen, hidden)


# The Stamps for Socket `socket` of `gear`: first what it holds, then each kind of loose one, higher
# grades first. `chosen`, or else the first, selected.
func _open_socket(gear: Gear, socket: int, hidden: bool, chosen: Stamp = null) -> void:
	_open = gear
	_socket = socket
	var held := gear.stamps
	(%Heading as Label).text = "Socket %d" % (socket + 1) if held.size() > 1 else "Socket"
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
	_start_on(func(tile: GearTile) -> bool: return chosen != null and tile.stamp == chosen, hidden)


func _clear() -> void:
	_show_count()
	for old in _tiles.get_children():
		_tiles.remove_child(old)
		old.queue_free()
	_pieces = []
	_shown.clear()
	_tray.scroll_vertical = 0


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
		tile.show_gear(gear, _art(gear), index == 0)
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
	_select(tile)
	tile.grab_focus(hidden)
	_show_selected()


# Scrolls down as far as shows the selected tile. The tray does that for the focus by itself, but as a longer
# area opens it still has the last one's length, so this runs again until the scroll bar has the new one.
func _show_selected() -> void:
	_tray.scroll_vertical = maxi(0, ceili(_selected.position.y + TILE_STEP - _tray.size.y))
	_settling = _tray.get_v_scroll_bar().max_value < _tiles.custom_minimum_size.y


func _new_tile() -> GearTile:
	var tile: GearTile = TileScene.instantiate()
	_tiles.add_child(tile)
	_place(tile, tile.get_index())
	tile.focus_entered.connect(_choose.bind(tile))
	tile.pressed.connect(_press_tile.bind(tile))
	return tile


# The arrows go to the next area, with a dot when something new is there, or to the next Socket.
func _show_arrows() -> void:
	for by: int in [-1, 1]:
		var arrow := $AreaBar/Previous if by < 0 else $AreaBar/Next as Button
		var there := posmod(area + by, HEADINGS.size())
		(arrow.get_node(^"New") as Control).visible = _open == null and player.satchel.unseen.any(
				func(item: Resource) -> bool: return item is Gear and (item as Gear).piece.area == there)
		var leads := _open == null or _open.stamps.size() > 1
		arrow.disabled = not leads
		arrow.modulate.a = 1.0 if leads else 0.0
	_hints.set_word("RB", "Area" if _open == null else "Socket" if _open.stamps.size() > 1 else "")


# A piece's illustration. Without Gear that of the area's natural part, or for the bare head the fox's own
# head, from its Portrait.
func _art(gear: Gear) -> Texture2D:
	var piece := _piece(gear)
	return piece.texture if piece else player.appearance.body.portrait.neutral


# What `gear` is, or without it the area's natural part, or null for the bare head.
func _piece(gear: Gear) -> GearPiece:
	if gear:
		return gear.piece
	for piece in player.appearance.body.pieces_for(area):
		if piece.is_natural():
			return piece
	return null


# How many Stamps sit in no Socket and how much Gold there is, under the grid.
func _show_count() -> void:
	var loose := player.satchel.stamps.size()
	(%Count as Label).text = "1 stamp" if loose == 1 else "%d stamps" % loose
	(%Gold as Label).text = str(player.satchel.gold)


# A worn piece changed while the screen shows, not by it: the area afresh. The count follows any
# change. After the screen's own Equip the first tile is already the worn piece, so its
# Confirmation stamp stays.
func _follow_appearance() -> void:
	if not is_visible_in_tree():
		return
	_show_count()
	if _open == null and (_tiles.get_child(0) as GearTile).gear != player.satchel.worn(area):
		_show_area(not _selected.has_focus(true))


# Focus moved here by a press: that selects. Not while a finger is down: it may yet drag the
# grid, which gives focus back; a tap selects as it lets go (_press_tile()).
func _choose(tile: GearTile) -> void:
	if not _dragging and _focus_before_press == null and tile != _selected:
		_stamped = false
		_select(tile)


# A tap that didn't drag selects; A, its focus showing, acts.
func _press_tile(tile: GearTile) -> void:
	if _dragging:
		return
	if tile != _selected:
		_stamped = false
		_select(tile)
	if tile.has_focus(true) and _can_act():
		_act()
	else:
		Sounds.play(press_sound)


func _select(tile: GearTile) -> void:
	if tile.get_index() < COLUMNS:
		_tray.scroll_vertical = 0 # the top row: the tray's inset above it too, not just the row
	_selected = tile
	for each: GearTile in _tiles.get_children():
		each.select(each == tile)
	tile.mark(false)
	if tile.gear:
		player.satchel.see(tile.gear)
	if tile.stamp:
		player.satchel.see(tile.stamp)
	_show_details()


func _worn() -> bool:
	return _selected.get_index() == 0


# The selected piece's or Stamp's art, name, subtitle, lines and action, and the hints' words.
func _show_details() -> void:
	if _open:
		_show_stamp()
	else:
		_show_piece()
	(%About as ScrollContainer).scroll_vertical = 0
	var acts := _can_act()
	(%Equip as Control).visible = acts and not _worn()
	(%Remove as Control).visible = acts and _worn()
	(%Stamp as Control).visible = _stamped
	var does := "" if not acts else ("Take out" if _worn() else "Stick in") if _open else "Remove" if _worn() else "Equip"
	(%Equip.get_node(^"Word") as Label).text = "Stick in" if _open else "Equip"
	(%Remove.get_node(^"Word") as Label).text = "Take out" if _open else "Remove"
	(%Stamp.get_node(^"Word") as Label).text = "Stuck in" if _open else "Equipped"
	_hints.set_word("A", does)


func _show_piece() -> void:
	var gear := _selected.gear
	var piece := _piece(gear)
	var now := player.satchel.worn(area)
	var worn := _piece(now)
	(%Art as TextureRect).texture = _art(gear)
	(%Rarity as RarityMark).visible = gear != null
	if gear:
		(%Rarity as RarityMark).rarity = gear.rarity
	(%Name as Label).text = gear.title() if gear else _title(piece)
	(%Stars as GradeStars).grade = 0
	(%Tick as Control).visible = _worn() and not _stamped
	if _stamped:
		_say("Was %s" % _title(_was), true)
	elif _worn():
		_say(_with_rarity(gear, "equipped"), true)
	elif worn == piece:
		_say(_with_rarity(gear, "replaces your %s one" % Rarity.WORDS[now.rarity]), false)
	else:
		_say(_with_rarity(gear, "replaces %s" % _title(worn)), false)
	var other := now.piece.power_line if now and now != gear and now.has_power() else ""
	(%Stats as Label).text = "\n".join(gear.stat_lines()) if gear else ""
	(%Stats as Label).visible = gear != null and not gear.affixes.is_empty()
	_stats.show_stats(player.satchel, gear)
	_describe(piece.power_line if gear and gear.has_power() else "", "Worn now: %s" % other if other else "",
			piece.description if piece else BARE_HEAD_LINE)
	(%Press as Control).hide()
	_hints.set_word("Y", "")
	_show_sockets(gear)


func _show_stamp() -> void:
	var stamp := _selected.stamp
	var loose := player.satchel.stamps.count(stamp)
	(%Art as TextureRect).texture = stamp.texture if stamp else GearTile.EMPTY
	(%Name as Label).text = stamp.title if stamp else EMPTY_SOCKET
	(%Stars as GradeStars).grade = stamp.grade if stamp else 0
	(%Tick as Control).visible = false
	(%Rarity as Control).visible = false
	(%Stats as Label).visible = false
	_stats.show_stats(player.satchel, null)
	_say("In %s" % _open.title() if _worn() else "%d loose" % loose, _worn())
	var hint := EMPTY_SOCKET_LINE if player.satchel.stamps else NO_STAMPS_LINE
	_describe(stamp.line if stamp else "", "", "" if stamp else hint)
	var presses := stamp != null and not _worn() and player.satchel.can_press(stamp)
	(%Press as Control).visible = presses
	if presses:
		(%Press.get_node(^"Word") as Label).text = "Press %d for an upgrade" % Satchel.PRESSED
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
func _describe(power: String, instead: String, line: String) -> void:
	for each: Array in [[%Power, power], [%Instead, instead], [%Description, line]]:
		(each[0] as Label).text = each[1]
		(each[0] as Label).visible = not (each[1] as String).is_empty()


# `gear`'s Sockets under it. The first empty one has a dot while there is a loose Stamp for it.
func _show_sockets(gear: Gear) -> void:
	for old in %Sockets.get_children():
		%Sockets.remove_child(old)
		old.queue_free()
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
	if Console.is_open():
		return
	Sounds.play(press_sound)
	var gear := _selected.gear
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
	if not _can_act():
		return
	var hidden := not _selected.has_focus(true)
	if _open:
		_act_on_stamp(_selected.stamp, hidden)
		return
	if _worn():
		if player.satchel.take_off(area).is_empty():
			Sounds.play(take_off_sound)
			_show_area(hidden)
		return
	var was := _piece(player.satchel.worn(area))
	if not player.satchel.wear(_selected.gear).is_empty():
		return
	Sounds.play(equip_sound)
	_show_area(hidden)
	_was = was
	_confirm()
	_celebrate()


func _act_on_stamp(stamp: Stamp, hidden: bool) -> void:
	if _worn():
		if player.satchel.take_out(_open, _socket).is_empty():
			Sounds.play(take_off_sound)
			_open_socket(_open, _socket, hidden)
	elif player.satchel.stick(_open, stamp, _socket).is_empty():
		Sounds.play(stick_sound)
		_open_socket(_open, _socket, hidden)
		_confirm()
		if player.satchel.is_worn(_open):
			_celebrate()


# The Confirmation stamp over the action, until another tile is selected.
func _confirm() -> void:
	_stamped = true
	_show_details()


# Three of the selected Stamp become one of the next grade, which is then selected.
func _press_three() -> void:
	if Console.is_open() or _open == null or _selected.stamp == null:
		return
	var better := _selected.stamp.next()
	if player.satchel.press(_selected.stamp).is_empty():
		Sounds.play(stick_sound)
		_open_socket(_open, _socket, not _selected.has_focus(true), better)


# The Standee rocks forward as it does on a release, its print unchanged, and paper scraps burst
# from the part that changed.
func _celebrate() -> void:
	var standee := _fox.standee
	standee.release(&"idle")
	_fox.burst(standee.print_point(_middle(area)))
	_fox.play(EQUIP_SECONDS)


# Where `of` shows on the idle print, in texture pixels from the foot.
func _middle(of: GearPiece.Area) -> Vector2:
	var body := player.appearance.body
	return GearPrint.middle(body, 0, of, player.appearance.worn(of)) * body.resolution


func _step(by: int) -> void:
	if Console.is_open(): # LB and RB would take focus from its field
		return
	if _open:
		_open_socket(_open, posmod(_socket + by, _open.stamps.size()), not _selected.has_focus(true))
		return
	area = posmod(area + by, HEADINGS.size()) as GearPiece.Area
	_show_area(not _selected.has_focus(true))


# A tap or a click on the fox opens the area of the part nearest it, if it is near enough.
func _tap_fox(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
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
		area = nearest as GearPiece.Area
		_show_area(true)


# Godot focuses the tile a finger lands on; a drag gives focus back to where it was. The tray doesn't follow
# it there: it would jump away from the finger, and end the drag.
func _start_drag() -> void:
	_dragging = true
	if is_instance_valid(_focus_before_press) and _focus_before_press != get_viewport().gui_get_focus_owner():
		_tray.follow_focus = false
		_focus_before_press.grab_focus(true)
		_tray.follow_focus = true


# Runs before the GUI: remembers what had focus while a touch or click is down. A touch comes as a click
# first, which moves the focus, and then as itself: too late to ask.
func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventMouseButton:
		_focus_before_press = get_viewport().gui_get_focus_owner() if event.is_pressed() else null


# The navy header and grid column under the fox, with an airmail stripe under the header, along
# the top of the details' paper (drawn behind this) and over the count, and the paper the tiles lie
# on.
func _draw() -> void:
	var details := ($Paper as Control).position.x
	var tray := _tray.get_rect()
	var header := tray.position.y - 10.0
	draw_rect(Rect2(0, 0, details, size.y), get_theme_color(&"ink", &"Sticker"))
	draw_rect(tray, get_theme_color(&"ground", &"Sticker"))
	MenuGround.airmail(self, Rect2(0, header, details, 10.0))
	MenuGround.airmail(self, Rect2(details, 0, size.x - details, 10.0))
	MenuGround.airmail(self, Rect2(tray.position.x - 8.0, tray.end.y, tray.size.x + 16.0, 10.0))


# Columns across the safe area: the fox's from the screen's left edge, the grid's, then the
# details' to the right edge; the fox and the paper reach the screen's edges, the controls stay
# inside the margin.
func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	var grid := roundf(inside.position.x + (inside.size.x - GRID_WIDTH) * FOX_SHARE)
	var details := grid + GRID_WIDTH
	var header := inside.position.y + HEADER
	var footer := inside.end.y - FOOTER
	var paper := $Paper as Control
	paper.position = Vector2(details, 0)
	paper.size = Vector2(size.x - details, size.y)
	var stats := StatList.height_for(grid)
	_fox.position = Vector2(0, header + 10.0)
	_fox.size = Vector2(grid, size.y - header - 10.0 - stats)
	_stats.position = Vector2(0, size.y - stats)
	_stats.size = Vector2(grid, stats)
	($Back as Control).position = inside.position
	($Title as Control).position = inside.position + Vector2(92, -4)
	var bar := $AreaBar as Control
	# The arrows' hit areas reach a little past the column, so the heading has room between them.
	bar.position = Vector2(grid - 4.0, inside.position.y)
	bar.size = Vector2(GRID_WIDTH + 8.0, 72.0)
	_tray.position = Vector2(grid + 8.0, header + 10.0)
	_tray.size = Vector2(GRID_WIDTH - 16.0, footer - header - 20.0)
	var count := $Footer as Control
	count.position = Vector2(grid, footer)
	count.size = Vector2(GRID_WIDTH, inside.end.y - footer)
	var column := $Details as Control
	column.position = Vector2(details + 28.0, inside.position.y)
	column.size = Vector2(inside.end.x - details - 28.0, inside.size.y)
	_fill_grid()
	queue_redraw()
