class_name SkillBarView
extends Control
## The Skill bar view (see GLOSSARY.md): a Menu screen, opened from the pause menu's Skill bar tile,
## with Back, "SKILL BAR", the five Skill slots in a row on the tray, and under it the Skill drawer,
## always open for the chosen slot (Q31): its tiles in rows of five, all in view, and the page
## button at the right of its head line, clear of every tile. The chosen slot sits in a Well with a
## white tag, and a white pointer joins it to the drawer. It opens with the main slot chosen.
## Choosing a slot (a tap, or A) moves the drawer to it, and focus to the tile of what is in it: its
## Skill's tile, or the Empty tile for an empty slot. Choosing a tile puts that Skill in the slot,
## or empties it, and the drawer stays open. Each Skill's tile shows its Skill level (Q33); the tile
## of what is in the slot is white with "IN SLOT" (Q34). The page button follows the focused tile:
## after a tap, the tile just tapped. It opens that Skill's Skill page, as Y does, and is hidden on
## the Empty tile, where Y does nothing (Q35). Back, Esc, Start and B return to the pause menu in
## one step: the pause menu hears those. On a controller its Controller hints show: A "Pick", B
## "Back", Y "<Skill> page".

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

## Whose Skill bar it changes. The pause menu hands it its own.
var player: Player
## The slot the drawer is open for.
var chosen_slot := 0

var _page_skill: Skill # the Skill the page button opens; null while it is hidden

@onready var _content: Control = %Content
@onready var _drawer_title: Label = %DrawerTitle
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
	tile.pressed.connect(_pick.bind(skill))
	tile.focus_entered.connect(_show_page.bind(skill))


func _tile_of(skill: Skill) -> SkillTile:
	for tile: SkillTile in _tiles.get_children():
		if tile.skill == skill:
			return tile
	return null


func _choose_slot(chosen: int, hidden: bool) -> void:
	chosen_slot = chosen
	_refresh()
	_tile_of(player.skill_bar.skill_in(chosen_slot)).grab_focus(hidden)


# A tap leaves focus on the tile it hit, which Godot gives it, and A leaves it where it is.
func _pick(skill: Skill) -> void:
	player.skill_bar.set_skill(chosen_slot, skill)
	_refresh()


# Draws the tray, the drawer's head, the tiles and the page button from the Skill bar as it stands.
func _refresh() -> void:
	for i in SkillBar.SLOTS:
		var cell := _cell(i)
		var skill := player.skill_bar.skill_in(i)
		var chosen := i == chosen_slot
		var button := cell.get_node("Slot") as SkillSlotButton
		button.show_skill(skill)
		button.on_dark = chosen # an empty slot in the dark Well
		var title := cell.get_node("Title") as Label
		title.text = skill.title if skill else "Empty"
		title.theme_type_variation = &"TrayTitleEmpty" if skill == null and not chosen else &"TrayTitle"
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
		(%Page/Sticker as Sticker).paint_skill(skill)


# The pointer under the chosen slot: a white triangle from the drawer's edge up into the slot's Well.
func _draw_pointer(pointer: Control) -> void:
	var area := pointer.size
	pointer.draw_colored_polygon(PackedVector2Array([Vector2(0.0, area.y), area, Vector2(area.x / 2.0, 0.0)]),
			get_theme_color(&"cut_edge", &"Sticker"))


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_content.position = inside.position
	_content.size = inside.size
