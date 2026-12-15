class_name SkillBarView
extends Control
## The Skill bar view (see GLOSSARY.md): a Menu screen, opened from the pause menu's Skill bar tile,
## with Back, "SKILL BAR", the five Skill slots in a row on the tray, and under it the Skill drawer,
## always open for the chosen slot (Q31): its tiles in rows of five with two rows in view, scrolling
## a row at a time to follow focus (.scratch/skill-drawer-room/spec.md), and the page button at the
## top right of the screen. The chosen slot sits in a Well with an ivory tag and an ivory pointer
## joins it to the drawer. It opens with the main slot chosen.
## Choosing a slot (a tap, or A) moves the drawer to it, and focus to the tile of what is in it: its
## Skill's tile, or the Empty tile for an empty slot. Choosing a tile puts that Skill in the slot,
## or empties it, and the drawer stays open. Each Skill's tile shows its Skill level (Q33); the tile
## of what is in the slot is ivory with "IN SLOT" (Q34). The page button follows the focused tile:
## after a tap, the tile just tapped. It opens that Skill's Skill page, as Y does, and is hidden on
## the Empty tile, where Y does nothing (Q35). Back, Esc, Start and B return to the pause menu in
## one step: the pause menu hears those. On a controller its Controller hints show: A "Pick", B
## "Back", Y "<Skill> page".
## A slot or tile whose Skill has points left shows them in the Points badge; tapping or clicking a
## tile's badge opens that Skill's page instead of picking the tile (cases 7 and 10 of
## .scratch/skill-tree-nodes/spec.md).

## Back was pressed.
signal back_pressed
## The page button, or Y, asks for `skill`'s Skill page.
signal page_chosen(skill: Skill)

const SkillTileScene := preload("res://ui/skill_tile.tscn")
## The tiles' tilts, in turn, so the grid looks laid by hand: between −1.4° and +1.6°.
const TILE_TILTS: Array[float] = [-1.0, 1.6, -1.4, 0.8]
## A tag's tilt, turned the other way on every other slot.
const TAG_TILT := 2.5
## How far down its cell a slot's centre sits, and the main slot's touch area and diamond: the
## diamond is smaller than in play, so the title fits under it.
const SLOT_Y := 80.0
const MAIN_AREA := 136.0
const MAIN_DIAMOND := 92.0
const SMALL := 88.0
## How many rows the drawer shows at once: as many as its plate holds.
const ROWS_IN_VIEW := 2

## Seconds the drawer takes to scroll to a row; it jumps when the device asks for less motion.
@export var scroll_seconds := 0.16

## Whose Skill bar it changes. The pause menu hands it its own.
var player: Player
## The slot the drawer is open for.
var chosen_slot := 0

var _page_skill: Skill # the Skill the page button opens; null while it is hidden
var _top_row := 0 # the drawer's upper row in view
var _dragging := false # a finger drags the drawer
var _focus_before_press: Control # what had focus before the last touch or click landed
var _tween: Tween # the drawer scrolling to _top_row

@onready var _content: Control = %Content
@onready var _drawer_title: Label = %DrawerTitle
@onready var _scroll: ScrollContainer = %Scroll
@onready var _tiles: GridContainer = %Tiles
@onready var _page: Button = %Page
@onready var _page_title: Label = %PageTitle
@onready var _page_level: Label = %PageLevel
@onready var _hints: ControllerHints = %Hints


func _ready() -> void:
	(%Back as Button).pressed.connect(back_pressed.emit)
	_page.pressed.connect(func() -> void: page_chosen.emit(_page_skill))
	(%Arrow as TextureRect).self_modulate = get_theme_color(&"ink", &"Sticker") # the icon is white
	for i in SkillBar.SLOTS:
		var cell := _cell(i)
		# Hidden focus after a tap stays hidden on the tile it moves to; after A it shows.
		cell.pressed.connect(func() -> void: _choose_slot(i, not cell.has_focus(true)))
		(cell.get_node("Tag/Margin/Name") as Label).text = slot_tag(i)
		(cell.get_node("Tag/Sticker") as Sticker).tilt = TAG_TILT if i % 2 else -TAG_TILT
		var button := cell.get_node("Slot") as SkillSlotButton
		var at := Vector2(cell.size.x / 2.0, SLOT_Y)
		if button.diamond:
			button.place(at, MAIN_AREA, MAIN_DIAMOND)
		else:
			button.place(at, SMALL)
		var pointer := cell.get_node("Pointer") as Control
		pointer.draw.connect(_draw_pointer.bind(pointer))
	var track := _scroll.get_v_scroll_bar()
	track.theme_type_variation = &"DrawerTrack"
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE # a mark, not a control
	track.changed.connect(_settle) # the grid's height changed: keep _top_row in view
	_scroll.scroll_started.connect(_start_drag)
	_scroll.scroll_ended.connect(_end_drag)
	_scroll.gui_input.connect(_wheel_by_rows)
	get_viewport().size_changed.connect(_layout)
	_layout()


## A slot's name: "Main slot", or Slot 2 to Slot 5 in fan order from the lowest up, as the Console's
## `bar` command numbers them.
static func slot_name(of: int) -> String:
	return "Main slot" if of == 0 else "Slot %d" % (of + 1)


## A slot's tag on the tray and the Skill page's slot chip: its name's short form in capitals,
## "MAIN", "SLOT 2" (Q32).
static func slot_tag(of: int) -> String:
	return slot_name(of).trim_suffix(" slot").to_upper()


## Opens on the main slot (Q31), with a tile for each Skill the player has now. With `hidden`
## (opened by a tap or a click), focus doesn't show until a controller or key press.
func open(hidden: bool) -> void:
	for old in _tiles.get_children():
		_tiles.remove_child(old) # now, so the new tiles get the same names
		old.queue_free()
	_add_tile(null)
	for skill in player.skills:
		_add_tile(skill)
	# Down from a tile with none below goes to the last tile, on a last row short of five.
	var last := _tiles.get_child(-1) as Control
	for i in range(maxi(0, last.get_index() - _tiles.columns + 1), _row(last) * _tiles.columns):
		var above := _tiles.get_child(i) as Control
		above.focus_neighbor_bottom = above.get_path_to(last)
	_choose_slot(0, hidden)


## Shows the view again after the Skill page: the same slot, every Skill level as it is now, and
## focus on the tile of the Skill whose page was open.
func come_back(hidden: bool) -> void:
	_refresh()
	_tile_of(_page_skill).grab_focus(hidden)


## Shows the Controller hints while a controller is the device in use. Handed by the pause menu.
func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER


func _cell(of: int) -> Button:
	return get_node("%%Content/Tray/Cell%d" % of) as Button


func _add_tile(skill: Skill) -> void:
	var tile: SkillTile = SkillTileScene.instantiate()
	tile.name = skill.title if skill else "Empty"
	tile.tooltip_text = tile.name
	tile.tilt = TILE_TILTS[_tiles.get_child_count() % TILE_TILTS.size()]
	_tiles.add_child(tile)
	tile.show_skill(skill, false)
	tile.pressed.connect(_press_tile.bind(tile))
	tile.focus_entered.connect(_show_page.bind(skill))
	tile.focus_entered.connect(_follow.bind(tile))


func _tile_of(skill: Skill) -> SkillTile:
	for tile: SkillTile in _tiles.get_children():
		if tile.skill == skill:
			return tile
	return null


func _choose_slot(chosen: int, hidden: bool) -> void:
	chosen_slot = chosen
	_refresh()
	var tile := _tile_of(player.skill_bar.skill_in(chosen_slot))
	_scroll_to(_row(tile), false) # its row in view, as low as the last two rows allow
	tile.grab_focus(hidden)


# A tap leaves focus on the tile it hit, which Godot gives it, and A leaves it where it is. The
# finger that lifts from a drag lands on a tile too: that picks nothing.
func _pick(skill: Skill) -> void:
	if _dragging:
		return
	player.skill_bar.set_skill(chosen_slot, skill)
	_refresh()


# A tap on the tile's Points badge opens its Skill's page, as the page button does for the tile
# just tapped, and puts nothing in the slot; anything else picks the tile.
func _press_tile(tile: SkillTile) -> void:
	if tile.take_badge_tap():
		if not _dragging:
			page_chosen.emit(tile.skill)
	else:
		_pick(tile.skill)


# Draws the tray, the drawer's head, the tiles and the page button from the Skill bar as it stands.
func _refresh() -> void:
	for i in SkillBar.SLOTS:
		var cell := _cell(i)
		var skill := player.skill_bar.skill_in(i)
		var chosen := i == chosen_slot
		var button := cell.get_node("Slot") as SkillSlotButton
		button.show_skill(skill)
		button.on_dark = chosen # an empty slot in the dark Well
		var badge := cell.get_node("Points") as PointsBadge
		badge.show_points(skill.points if skill else 0)
		# Its lower left corner on the face's upper right edge, off the face and clear of the tag:
		# that edge's middle lies half the face's width times √½ up and right of the slot's centre.
		var face := MAIN_DIAMOND if button.diamond else SMALL
		var rim := Vector2(cell.size.x / 2.0, SLOT_Y) + Vector2(1.0, -1.0) * face / 2.0 * sqrt(0.5)
		badge.place_on(rim, false)
		var title := cell.get_node("Title") as Label
		title.text = skill.title if skill else "Empty"
		title.theme_type_variation = &"TrayTitle" if chosen else &"TrayTitleInk" if skill else &"TrayTitleEmpty"
		(cell.get_node("Well") as Control).visible = chosen
		(cell.get_node("Pointer") as Control).visible = chosen
		(cell.get_node("Tag/Sticker") as Sticker).face = &"cut_edge" if chosen else &"ink"
		(cell.get_node("Tag/Margin/Name") as Label).theme_type_variation = &"PillTagInk" if chosen else &"PillTag"
	_drawer_title.text = slot_name(chosen_slot)
	var current := player.skill_bar.skill_in(chosen_slot)
	for tile: SkillTile in _tiles.get_children():
		tile.show_skill(tile.skill, tile.skill == current)
	_show_page(_page_skill)


# The page button and the Y hint name the focused tile's Skill; on the Empty tile both hide (Q35).
func _show_page(skill: Skill) -> void:
	_page_skill = skill
	_page.visible = skill != null
	_hints.set_word("Y", "%s page" % skill.title if skill else "")
	if skill:
		_page_title.text = "%s page" % skill.title
		_page_level.text = "Skill level %d" % skill.skill_level # as its tile reads (Q33)
		(%Page/Sticker as Sticker).paint_skill(skill, "_light")


# The pointer under the chosen slot: an ivory triangle from the drawer's edge up into the slot's Well.
func _draw_pointer(pointer: Control) -> void:
	var area := pointer.size
	pointer.draw_colored_polygon(PackedVector2Array([Vector2(0.0, area.y), area, Vector2(area.x / 2.0, 0.0)]),
			get_theme_color(&"cut_edge", &"Sticker"))


func _row(tile: Control) -> int:
	return tile.get_index() / _tiles.columns


func _in_view(row: int) -> bool:
	return row >= _top_row and row < _top_row + ROWS_IN_VIEW


# Scrolls a row at a time to keep the focused tile in view: up so its row is the upper row in view,
# down so it is the lower.
func _follow(tile: Control) -> void:
	var row := _row(tile)
	if not _in_view(row):
		_scroll_to(row if row < _top_row else row - ROWS_IN_VIEW + 1, true)


func _scroll_to(row: int, animate: bool) -> void:
	var rows := ceili(_tiles.get_child_count() / float(_tiles.columns))
	_top_row = clampi(row, 0, maxi(0, rows - ROWS_IN_VIEW))
	_aim_slots_down()
	if _tween:
		_tween.kill()
	_tween = null
	# accessibility_should_reduce_animation() says 1 for yes, 0 for no, -1 when it can't tell.
	if animate and scroll_seconds > 0.0 and DisplayServer.accessibility_should_reduce_animation() != 1:
		_show_rows(true)
		_tween = create_tween()
		_tween.tween_property(_scroll, ^"scroll_vertical", _row_offset(), scroll_seconds)
		_tween.finished.connect(_settle)
	else:
		_settle()


# Down from a slot lands on the top row in view, in the slot's column.
func _aim_slots_down() -> void:
	for i in SkillBar.SLOTS:
		var below := _tiles.get_child(mini(_top_row * _tiles.columns + i, _tiles.get_child_count() - 1)) as Control
		_cell(i).focus_neighbor_bottom = _cell(i).get_path_to(below)


# Puts the drawer on _top_row and shows only the rows in view.
func _settle() -> void:
	if _dragging or (_tween and _tween.is_running()):
		return
	_scroll.scroll_vertical = _row_offset()
	_show_rows(false)


func _row_offset() -> int:
	return roundi(_top_row * _row_pitch())


# How far apart the rows lie: a tile's height and the grid's gap.
func _row_pitch() -> float:
	return (_tiles.get_child(0) as Control).get_combined_minimum_size().y + _tiles.get_theme_constant(&"v_separation")


# While the drawer moves, every row shows, clipped to the drawer's plate. At rest nothing is
# clipped, so a tile's focus outline and "IN SLOT" badge show whole, and the rows out of view are
# hidden instead, clear of taps.
func _show_rows(moving: bool) -> void:
	_scroll.clip_contents = moving
	for tile: SkillTile in _tiles.get_children():
		var shown := moving or _in_view(_row(tile))
		tile.modulate.a = 1.0 if shown else 0.0
		tile.mouse_filter = Control.MOUSE_FILTER_PASS if shown else Control.MOUSE_FILTER_IGNORE


# Godot focuses the tile a finger lands on; a drag gives focus back to where it was.
func _start_drag() -> void:
	_dragging = true
	if is_instance_valid(_focus_before_press) and _focus_before_press != get_viewport().gui_get_focus_owner():
		_focus_before_press.grab_focus(true)
	_show_rows(true)


# The finger lifted: the drawer settles on the nearest whole row.
func _end_drag() -> void:
	_dragging = false
	_scroll_to(roundi(_scroll.scroll_vertical / _row_pitch()), true)


# One row per notch of the mouse wheel, in place of the ScrollContainer's own step.
func _wheel_by_rows(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll.accept_event()
		_scroll_to(_top_row + (1 if button.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), true)


# Runs before the GUI. While a touch or click is down: remembers what had focus. The first key or button press
# after a touch shows the hidden focus: scrolls it into view first.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event is InputEventScreenDrag or event is InputEventMouseMotion:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_focus_before_press = focused if event.is_pressed() else null # only while the finger is down
		return
	if not event.is_pressed():
		return
	if focused is SkillTile and focused.get_parent() == _tiles and not focused.has_focus(true):
		_follow(focused)


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_content.position = inside.position
	_content.size = inside.size
