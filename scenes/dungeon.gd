class_name Dungeon
extends Node3D
## A Dungeon (see GLOSSARY.md): a Level laid out from its Seed. In _ready it lays out from `seed`
## and builds from the layout (.scratch/dungeon/spec.md, rules 14–18).

## The player's Character walked into the stairs. Emitted once, the first time.
signal exit_reached

# The tile library's items (scenes/dungeon_tiles.tres).
const FLOOR := 0
const CRACKED_FLOOR := 1
const FULL_WALL := 2
const HALF_WALL := 3
const STAIRS := 4

## The Seed this Dungeon is laid out from. Set it before the Dungeon enters the tree.
@export var seed := 0
## The Enemy kind every Pack is made of.
@export var enemy_kind: PackedScene

@export_group("Tuning")
# The layout's tuning (rule 12), handed to it as they are. A range is Vector2i(least, most).
@export var main_path_rooms := Vector2i(4, 7)
@export var side_rooms := Vector2i(2, 5)
## A room's floor, in cells a side.
@export var room_size := Vector2i(5, 9)
## How many cells lie between two rooms' floors, at least.
@export var room_gap := 2
@export var corridor_width := 2
@export var corridor_length := Vector2i(2, 6)
## The chance that a floor cell is cracked floor.
@export_range(0.0, 1.0) var cracked_chance := 1.0 / 8.0
@export var packs_per_room := Vector2i(0, 2)
@export var enemies_per_pack := Vector2i(3, 6)
## How far from its Pack's centre an Enemy starts, at most, in metres.
@export var pack_radius := 1.5
## How far inside its room's floor an Enemy starts, at least, in metres.
@export var pack_inset := 0.4
## How far apart two Packs' centres are, at least, in metres.
@export var pack_spacing := 3.0
## How far from the Entrance every Enemy starts, at least, in metres: the zombie's Aggro radius.
@export var safe_radius := 6.0
## How far from the stairs cell every Enemy starts, at least, in metres.
@export var exit_clearance := 1.5

@onready var _region: NavigationRegion3D = $NavigationRegion3D
@onready var _tiles: GridMap = $NavigationRegion3D/Tiles
@onready var _entrance: Marker3D = $Entrance
@onready var _exit: Area3D = $Exit
@onready var _packs: Node3D = $Packs


func _ready() -> void:
	var layout := _lay_out()
	_set_tiles(layout)
	_entrance.position = _metres(layout.entrance)
	# The Exit area masks only the `player` layer, so whatever enters it is the player's Character.
	_exit.position = _metres(Vector2(layout.stairs) + Vector2(0.5, 0.5))
	_exit.body_entered.connect(func(_body: Node3D) -> void: exit_reached.emit(), CONNECT_ONE_SHOT)
	_bake(layout)
	_place_packs(layout)


func _lay_out() -> DungeonLayout:
	var layout := DungeonLayout.new()
	layout.main_path_rooms = main_path_rooms
	layout.side_rooms = side_rooms
	layout.room_size = room_size
	layout.room_gap = room_gap
	layout.corridor_width = corridor_width
	layout.corridor_length = corridor_length
	layout.cracked_chance = cracked_chance
	layout.packs_per_room = packs_per_room
	layout.enemies_per_pack = enemies_per_pack
	layout.pack_radius = pack_radius
	layout.pack_inset = pack_inset
	layout.pack_spacing = pack_spacing
	layout.safe_radius = safe_radius
	layout.exit_clearance = exit_clearance
	layout.lay_out(seed)
	return layout


func _set_tiles(layout: DungeonLayout) -> void:
	for cell in layout.floor_cells:
		_tiles.set_cell_item(Vector3i(cell.x, 0, cell.y), CRACKED_FLOOR if layout.floor_cells[cell] else FLOOR)
	for cell in layout.wall_cells:
		_tiles.set_cell_item(Vector3i(cell.x, 0, cell.y), HALF_WALL if layout.wall_cells[cell] else FULL_WALL)
	# The stairs model climbs toward its own -z, which looking_at() turns toward the wall.
	var climb := Basis.looking_at(Vector3(layout.stairs_toward.x, 0, layout.stairs_toward.y))
	_tiles.set_cell_item(Vector3i(layout.stairs.x, 0, layout.stairs.y), STAIRS,
			_tiles.get_orthogonal_index_from_basis(climb))


## Bakes the navmesh from the layout's floor, two triangles a cell (rule 17), not from the tiles.
## Faces at y 0 bake at y 0.2, as the sandbox's floor does (rule 18).
func _bake(layout: DungeonLayout) -> void:
	var started := Time.get_ticks_usec()
	var faces := PackedVector3Array()
	for cell in layout.floor_cells:
		var a := Vector3(cell.x, 0.0, cell.y)
		var b := a + Vector3.RIGHT
		var c := a + Vector3.RIGHT + Vector3.BACK
		var d := a + Vector3.BACK
		faces.append_array([a, b, c, a, c, d])
	var source := NavigationMeshSourceGeometryData3D.new()
	source.add_faces(faces, Transform3D.IDENTITY)
	NavigationServer3D.bake_from_source_geometry_data(_region.navigation_mesh, source)
	print_verbose("Dungeon %d: navmesh baked in %.1f ms" % [seed, (Time.get_ticks_usec() - started) / 1000.0])


func _place_packs(layout: DungeonLayout) -> void:
	for pack in layout.packs:
		for point in pack.enemies:
			var enemy := enemy_kind.instantiate() as Node3D
			enemy.position = _metres(point)
			_packs.add_child(enemy)


## A point of the layout, in metres on the ground.
static func _metres(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)
