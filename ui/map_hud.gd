class_name MapHud
extends Control
## The maps of a Dungeon (see GLOSSARY.md), for now the Minimap in the HUD's top-right corner. In
## any other Level nothing shows. It keeps which cells are Explored: every floor and wall cell
## within Map reach of the player's Character, checked each time the Character enters a new cell.

## How far from the Character cells become Explored, and the Minimap draws, in metres.
@export var reach := 12.0
## The player's Character, and the camera the maps turn with. Handed by the game scene.
@export var player: Player
@export var camera: Camera3D

## The Explored floor and wall cells of the Dungeon.
var explored: Dictionary[Vector2i, bool] = {}
## The cells of the room the Character is in and the corridors that leave it: the Map overlay
## draws them at full strength. If the Character is in a corridor, that corridor and the rooms it
## joins.
var strong: Dictionary[Vector2i, bool] = {}

var _layout: DungeonLayout
var _cell := Vector2i.MAX # the cell the Character was last in; MAX before the first check

@onready var _minimap: MapView = $Minimap
@onready var _overlay: MapView = $Overlay


func _ready() -> void:
	_minimap.player = player
	_minimap.camera = camera
	_minimap.reach = reach
	_overlay.player = player
	_overlay.camera = camera
	_overlay.reach = reach
	_overlay.explored = explored # the same dictionaries, so the overlay sees them change
	_overlay.strong = strong
	get_viewport().size_changed.connect(_layout_minimap)
	_layout_minimap()
	show_level(null)


## Hands the maps the game's new Level: a Dungeon, or null (any other Level) to show nothing.
## The Explored cells start empty.
func show_level(level: Node3D) -> void:
	var dungeon := level as Dungeon
	_layout = dungeon.layout if dungeon else null
	_minimap.layout = _layout
	_minimap.dungeon = dungeon
	_overlay.layout = _layout
	_overlay.dungeon = dungeon
	_overlay.hide()
	_minimap.show()
	explored.clear()
	strong.clear()
	_cell = Vector2i.MAX
	visible = _layout != null
	set_process(_layout != null)
	if _layout:
		_process(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_map") and _layout:
		_overlay.visible = not _overlay.visible
		_minimap.visible = not _overlay.visible
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	var cell := Vector2i(floori(player.global_position.x), floori(player.global_position.z))
	if cell == _cell:
		return
	_cell = cell
	strong.clear()
	for area in _layout.areas_at(cell):
		for x in range(area.position.x, area.end.x):
			for z in range(area.position.y, area.end.y):
				strong[Vector2i(x, z)] = true
	var at := Vector2(player.global_position.x, player.global_position.z)
	var span := ceili(reach)
	for x in range(cell.x - span, cell.x + span + 1):
		for z in range(cell.y - span, cell.y + span + 1):
			var near := Vector2i(x, z)
			var is_cell := _layout.floor_cells.has(near) or _layout.wall_cells.has(near) or near == _layout.stairs
			if is_cell and Vector2(x + 0.5, z + 0.5).distance_to(at) <= reach:
				explored[near] = true
	_overlay.build_fog()


# The Minimap's box: 218 × 137, its top on the safe-area margin and its right side 16 left of
# the Map button's place (the top-right corner on the margins, a touch-target square, as Pause is
# at the top left; the button itself comes later).
func _layout_minimap() -> void:
	var inside := SafeArea.within_margin(self)
	var button := float(get_theme_constant(&"touch_target", &"Paper"))
	var gap := float(get_theme_constant(&"space_m", &"Paper"))
	_minimap.position = Vector2(inside.end.x - button - gap - _minimap.size.x, inside.position.y)
