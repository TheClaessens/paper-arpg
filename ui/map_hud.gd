class_name MapHud
extends Control
## The maps of a Dungeon (see GLOSSARY.md): the Minimap at the HUD's top right, the Map button and
## the Map. The Map button shows while touch is the device in use, with the Minimap to its left; on
## a controller a "BACK Map" hint takes the button's place under the Minimap, which moves into the
## corner. In any other Level nothing shows. It keeps which cells are Explored: every floor and wall
## cell within Map reach of the player's Character, checked each time the Character enters a new
## cell; and which are the current room's, which both maps draw lighter.
## The Map is a Menu screen on its own grid ground, over the whole HUD: Back, "MAP", the Seed, the
## legend and the Controller hint B "Back". The pause menu opens and closes it, and pauses the game
## while it shows (Q12): this only asks for it, from the Map button or `toggle_map`, and passes on
## its Back.

## The Map button or `toggle_map` was pressed in play: the pause menu opens the Map.
signal map_pressed
## The Map's Back was pressed: the pause menu steps back from the Map.
signal back_pressed

## How far the Minimap's box runs under the Map button, on touch: the frame's map fades out 16
## short of the button, and the box's faded end tucks under it.
const UNDER_BUTTON := 36.0
## The Map's ground grid: white lines GRID_WIDTH wide and GRID_STEP apart, along the two ground
## diagonals of the frame, GRID_ANGLE degrees either side of across. A tint, so see-through white.
const GRID_ALPHA := 0.035
const GRID_WIDTH := 2.0
const GRID_STEP := 48.0
const GRID_ANGLE := 26.565
## The legend's arrow and dot, in viewport units: the length or width, and the Ink line.
const LEGEND_MARK := 18.0
const LEGEND_LINE := 3.0

## How far from the Character cells become Explored, and the Minimap draws, in metres.
@export var reach := 12.0
## The player's Character, and the camera the maps turn with. Handed by the game scene.
@export var player: Player
@export var camera: Camera3D

## The Explored floor and wall cells of the Dungeon.
var explored: Dictionary[Vector2i, bool] = {}
## The cells of the room the Character is in, or of the corridor: both maps draw them lighter (Q17).
var current: Dictionary[Vector2i, bool] = {}

var _layout: DungeonLayout
var _device := InputDevice.Device.TOUCH
var _cell := Vector2i.MAX # the cell the Character was last in; MAX before the first check

@onready var _minimap: MapView = $Minimap
@onready var _button: Button = $MapButton
@onready var _hint: Control = $MapHint
@onready var _touch: TouchScreenButton = %Touch
@onready var _screen: Control = %Screen
@onready var _ground: Control = %Ground
@onready var _map: MapView = %Map
@onready var _content: Control = %Content
@onready var _seed: Label = %Seed
@onready var _you: Control = %You
@onready var _enemy: Control = %Enemy
@onready var _hints: Control = %Hints


func _ready() -> void:
	for view: MapView in [_minimap, _map]:
		view.player = player
		view.camera = camera
		view.reach = reach
		view.explored = explored # the same dictionaries, so the maps see them change
		view.current = current
	_touch.pressed.connect(map_pressed.emit)
	(%Back as Button).pressed.connect(back_pressed.emit)
	_ground.draw.connect(_draw_ground)
	_you.draw.connect(_draw_you)
	_enemy.draw.connect(_draw_enemy)
	get_viewport().size_changed.connect(_place)
	_hint.resized.connect(_place) # its size is known only once it is laid out
	_place()
	show_level(null)


## Shows the Map button while touch is the device in use, or the "BACK Map" hint on a controller,
## and moves the Minimap to fit; the Map shows its Controller hints on a controller. Handed by the
## game scene.
func show_device(device: InputDevice.Device) -> void:
	_device = device
	_show_button()
	_hints.visible = device == InputDevice.Device.CONTROLLER
	_place()


## Hands the maps the game's new Level: a Dungeon, or null (any other Level) to show nothing.
## The Explored cells start empty.
func show_level(level: Node3D) -> void:
	var dungeon := level as Dungeon
	_layout = dungeon.layout if dungeon else null
	_minimap.dungeon = dungeon
	_map.dungeon = dungeon
	_seed.text = "Seed %d" % dungeon.seed if dungeon else ""
	explored.clear()
	current.clear()
	_cell = Vector2i.MAX
	visible = _layout != null
	set_process(_layout != null)
	_show_button()
	if _layout:
		_process(0.0)


## Shows the Map, or hides it. Handed by the pause menu, which pauses the game while it shows.
func show_map(on: bool) -> void:
	_screen.visible = on
	if on:
		_map.build_fog() # the Explored cells only change in play, while it is hidden


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_map") and _layout:
		get_viewport().set_input_as_handled()
		map_pressed.emit()


func _show_button() -> void:
	_button.visible = _device == InputDevice.Device.TOUCH
	_hint.visible = _device == InputDevice.Device.CONTROLLER


func _process(_delta: float) -> void:
	var cell := Vector2i(floori(player.global_position.x), floori(player.global_position.z))
	if cell == _cell:
		return
	_cell = cell
	current.clear()
	var areas := _layout.areas_at(cell) # the room or corridor the Character is in comes first
	if not areas.is_empty():
		for x in range(areas[0].position.x, areas[0].end.x):
			for z in range(areas[0].position.y, areas[0].end.y):
				current[Vector2i(x, z)] = true
	var at := Vector2(player.global_position.x, player.global_position.z)
	var span := ceili(reach)
	for x in range(cell.x - span, cell.x + span + 1):
		for z in range(cell.y - span, cell.y + span + 1):
			var near := Vector2i(x, z)
			if _layout.is_mapped(near) and Vector2(x + 0.5, z + 0.5).distance_to(at) <= reach:
				explored[near] = true


# The Map button is a touch-target square in the top-right corner on the safe-area margins, as
# Pause is at the top left. The Minimap's box has its top on the margin; on touch it runs
# UNDER_BUTTON under the button, on a controller its right side is on the margin, with the hint's
# lower right on the box's. The Map's content fills the safe area, less its margin.
func _place() -> void:
	var inside := SafeArea.within_margin(self)
	_button.position = Vector2(inside.end.x - _button.size.x, inside.position.y)
	var right := _button.position.x + UNDER_BUTTON if _device == InputDevice.Device.TOUCH else inside.end.x
	_minimap.position = Vector2(right - _minimap.size.x, inside.position.y)
	_hint.position = _minimap.get_rect().end - _hint.size
	_content.position = inside.position
	_content.size = inside.size


# The Map's ground: the Theme's map ground, under a faint grid of white lines.
func _draw_ground() -> void:
	_ground.draw_rect(Rect2(Vector2.ZERO, _ground.size), get_theme_color(&"map_ground", &"Sticker"))
	var line := Color(get_theme_color(&"cut_edge", &"Sticker"), GRID_ALPHA)
	var far := _ground.size.length() / 2.0 # from the centre to a corner, so the turned lines cover it all
	for angle: float in [GRID_ANGLE, -GRID_ANGLE]:
		_ground.draw_set_transform(_ground.size / 2.0, deg_to_rad(angle))
		var y := -far
		while y < far:
			_ground.draw_line(Vector2(-far, y), Vector2(far, y), line, GRID_WIDTH)
			y += GRID_STEP
	_ground.draw_set_transform(Vector2.ZERO)


# The legend's two marks, drawn as the maps draw them: the arrow pointing up and right, the dot.
func _draw_you() -> void:
	MapView.draw_arrow(_you, _you.size / 2.0, Vector2(1.0, -1.0), LEGEND_MARK, LEGEND_LINE,
			get_theme_color(&"ink", &"Sticker"), get_theme_color(&"cut_edge", &"Sticker"))


func _draw_enemy() -> void:
	MapView.draw_dot(_enemy, _enemy.size / 2.0, LEGEND_MARK, LEGEND_LINE,
			get_theme_color(&"ink", &"Sticker"), get_theme_color(&"red", &"Sticker"))
