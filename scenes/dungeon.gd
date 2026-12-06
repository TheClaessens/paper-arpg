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
## The numbers its layout is laid out by (rule 12).
@export var tuning: DungeonTuning

## What it is built from: its floor and wall cells, for the maps to read. Set in _ready.
var layout: DungeonLayout

@onready var _region: NavigationRegion3D = $NavigationRegion3D
@onready var _tiles: GridMap = $NavigationRegion3D/Tiles
@onready var _entrance: Marker3D = $Entrance
@onready var _exit: Area3D = $Exit
@onready var _packs: Node3D = $Packs


func _ready() -> void:
	layout = DungeonLayout.new(tuning)
	if not layout.lay_out(seed):
		return # an empty Dungeon after the layout's error: nothing to build from
	_set_tiles()
	_entrance.position = _metres(layout.entrance)
	# The Exit area masks only the `player` layer, so whatever enters it is the player's Character.
	_exit.position = _metres(Vector2(layout.stairs) + Vector2(0.5, 0.5))
	_exit.body_entered.connect(func(_body: Node3D) -> void: exit_reached.emit(), CONNECT_ONE_SHOT)
	_bake()
	_place_packs()


func _set_tiles() -> void:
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
func _bake() -> void:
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


func _place_packs() -> void:
	for pack in layout.packs:
		for spot in pack.spots:
			var enemy := enemy_kind.instantiate() as Node3D
			enemy.position = _metres(spot)
			_packs.add_child(enemy)


## Its living Enemies: a dead one is gone, though it is still sinking through the floor.
func enemies() -> Array[Enemy]:
	var living: Array[Enemy] = []
	for child in _packs.get_children():
		var enemy := child as Enemy
		if enemy and not enemy.health.is_dead() and not enemy.is_queued_for_deletion():
			living.append(enemy)
	return living


## A point of the layout, in metres on the ground.
static func _metres(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)
