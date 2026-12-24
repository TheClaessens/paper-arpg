class_name GearScreen
extends Control
## The Gear screen (see GLOSSARY.md), opened from the pause menu's Gear Postal tag, as approved in
## .scratch/fox-gear-mvp2/spec.md. Three columns under a navy header:
## - left, the fox's own Standee in the courtyard, wearing what it wears. A tap on its head, casting
##   paw or tail opens that area;
## - middle, the area between its arrows (the shoulder buttons too), and the area's pieces three
##   across in one scrolling grid: first the piece the fox wears, checked (the bare head or a
##   natural part too), then the area's Spares. Gold marks the selected tile. The count of Spares
##   over 30 stays below;
## - right, the selected piece: its art in a stamp, its name, "Equipped" or what it replaces, its
##   line, which scrolls when long, and its action: Equip for a Spare, Remove for worn Gear, none
##   for the bare head or a natural part.
## Selecting only browses. Equip puts the piece on: the Standee rocks, paper scraps fly from the
## part, the grid goes back to its top with the new piece checked, and the Confirmation stamp
## holds the result until another tile is selected. Remove puts the bare head or the natural part
## back. Opening the screen or changing area selects the first tile.
## Focus stays in the grid, and moving it selects. A acts on the selected tile; Back, Esc, Start
## and B return to the pause menu, which hears those.

## Back was pressed.
signal back_pressed

const TileScene := preload("res://ui/gear_tile.tscn")
## The areas' headings, by GearPiece.Area.
const HEADINGS: Array[String] = ["Headwear", "Casting paw", "Back"]
## The bare head is no GearPiece, so the screen keeps its name and line.
const BARE_HEAD := "Bare head"
const BARE_HEAD_LINE := "Nothing but ears, and the wind between them."
## The grid's column, as wide as three tiles need; the fox's column takes this share of the rest.
const GRID_WIDTH := 350.0
const FOX_SHARE := 180.0 / 395.0
## The navy header, down from the safe area's margin, and the count's footer, up from it.
const HEADER := 73.0
const FOOTER := 83.0
## How far from the middle of the fox's head, paw or tail a tap still opens that area. The nearest
## part wins, so the areas never overlap.
const TAP_REACH := 160.0
## How long the picture moves after Equip: the Standee's rock and the paper scraps.
const EQUIP_SECONDS := 0.5

## Whose Appearance it changes. The pause menu hands it its own.
var player: Player
## The area shown.
var area := GearPiece.Area.HEADWEAR

var _selected: GearTile
var _was: GearPiece # what the fox wore before the last Equip, while the Confirmation stamp shows
var _stamped := false # the Confirmation stamp shows
var _dragging := false # a finger drags the grid
var _focus_before_press: Control # what had focus before the last touch or click landed

@onready var _fox: StandeePicture = $Fox
@onready var _tray: ScrollContainer = %Tray
@onready var _tiles: GridContainer = %Tiles
@onready var _hints: ControllerHints = %Hints


func _ready() -> void:
	($Back as Button).pressed.connect(back_pressed.emit)
	($AreaBar/Previous as Button).pressed.connect(_step.bind(-1))
	($AreaBar/Next as Button).pressed.connect(_step.bind(1))
	(%Equip as Button).pressed.connect(_act)
	(%Remove as Button).pressed.connect(_act)
	_fox.gui_input.connect(_tap_fox)
	var track := _tray.get_v_scroll_bar()
	track.theme_type_variation = &"DrawerTrack"
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE # a mark, not a control
	_tray.scroll_started.connect(_start_drag)
	_tray.scroll_ended.connect(func() -> void: _dragging = false)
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
	_show_area(hidden)


## Shows the Controller hints while a controller is the device in use. Handed by the pause menu.
func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER


# The area's tiles afresh, the worn piece first, then its Spares in the body's order; the first
# selected, the grid at its top.
func _show_area(hidden: bool) -> void:
	(%Heading as Label).text = HEADINGS[area]
	_show_count()
	for old in _tiles.get_children():
		_tiles.remove_child(old)
		old.queue_free()
	var worn := player.appearance.worn(area)
	_add_tile(worn, true)
	for piece in player.appearance.body.pieces_for(area):
		if not piece.is_natural() and piece != worn and player.satchel.owns(piece):
			_add_tile(piece, false)
	_stamped = false
	_tray.scroll_vertical = 0
	var first := _tiles.get_child(0) as GearTile
	_select(first)
	first.grab_focus(hidden)


func _add_tile(piece: GearPiece, worn: bool) -> void:
	var tile: GearTile = TileScene.instantiate()
	_tiles.add_child(tile)
	tile.show_piece(piece, _art(piece), worn)
	tile.focus_entered.connect(_choose.bind(tile))
	tile.pressed.connect(_press_tile.bind(tile))


# A piece's illustration; the bare head's is the fox's own head, from its Portrait.
func _art(piece: GearPiece) -> Texture2D:
	return piece.texture if piece else player.appearance.body.portrait.neutral


# How many Stamps sit in no Socket, under the grid.
func _show_count() -> void:
	var loose := player.satchel.stamps.size()
	(%Count as Label).text = "1 stamp" if loose == 1 else "%d stamps" % loose


# A worn piece changed while the screen shows, not by it: the area afresh. The count follows any
# change. After the screen's own Equip the first tile is already the worn piece, so its
# Confirmation stamp stays.
func _follow_appearance() -> void:
	if not is_visible_in_tree():
		return
	_show_count()
	if (_tiles.get_child(0) as GearTile).piece != player.appearance.worn(area):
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
	if tile.has_focus(true):
		_act()


func _select(tile: GearTile) -> void:
	if tile.get_index() < _tiles.columns:
		_tray.scroll_vertical = 0 # the top row: the tray's inset above it too, not just the row
	_selected = tile
	for each: GearTile in _tiles.get_children():
		each.select(each == tile)
	_show_details()


func _worn() -> bool:
	return _selected.get_index() == 0


# The selected piece's stamp, name, subtitle, line and action, and the A hint's word.
func _show_details() -> void:
	var piece := _selected.piece
	var worn := player.appearance.worn(area)
	(%Art as TextureRect).texture = _art(piece)
	(%Name as Label).text = _title(piece)
	var words := %Words as Label
	(%Tick as Control).visible = _worn() and not _stamped
	if _stamped:
		words.text = "Was %s" % _title(_was)
	elif _worn():
		words.text = "Equipped"
	else:
		words.text = "Replaces %s" % _title(worn)
	words.theme_type_variation = &"GearEquipped" if _worn() else &"GearReplaces"
	(%Description as Label).text = piece.description if piece else BARE_HEAD_LINE
	(%Description.get_parent() as ScrollContainer).scroll_vertical = 0
	var removable := _worn() and piece != null and piece.word != &""
	(%Equip as Control).visible = not _worn()
	(%Remove as Control).visible = removable and not _stamped
	(%Stamp as Control).visible = _stamped
	_hints.set_word("A", "Equip" if not _worn() else "Remove" if removable and not _stamped else "")


func _title(piece: GearPiece) -> String:
	return piece.title if piece else BARE_HEAD


# Equip for a Spare, Remove for worn Gear; nothing for a natural part, a bare head, or while the
# Confirmation stamp holds the last Equip.
func _act() -> void:
	var piece := _selected.piece
	if _stamped or piece == null or piece.word == &"":
		return
	var hidden := not _selected.has_focus(true)
	if _worn():
		if player.satchel.take_off(area).is_empty():
			_show_area(hidden)
		return
	var was := player.appearance.worn(area)
	if not player.satchel.wear(piece).is_empty():
		return
	_show_area(hidden)
	_was = was
	_stamped = true
	_show_details()
	_celebrate()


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


# Godot focuses the tile a finger lands on; a drag gives focus back to where it was.
func _start_drag() -> void:
	_dragging = true
	if is_instance_valid(_focus_before_press) and _focus_before_press != get_viewport().gui_get_focus_owner():
		_focus_before_press.grab_focus(true)


# Runs before the GUI: remembers what had focus while a touch or click is down.
func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and (event is InputEventMouseButton or event is InputEventScreenTouch):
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
	_fox.position = Vector2(0, header + 10.0)
	_fox.size = Vector2(grid, size.y - header - 10.0)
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
	queue_redraw()
