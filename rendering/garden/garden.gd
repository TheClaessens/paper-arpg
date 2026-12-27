class_name Garden
extends Node3D
## Printed scenery for the Dungeon and the sandbox. The prints have no collisions.
## The two sheets each draw as one MultiMesh. Each print carries its own crop and placement.

const WINDOW := Rect2(25, 34, 740, 640)
const ARCH := Rect2(790, 28, 744, 642)
# The six square panels on garden.png. Vines hang over stone. Flowers grow on top.
const VINES: Array[int] = [0, 3, 5]
const FLOWERS: Array[int] = [1, 2, 4]
const VIEW := SceneryPrints.VIEW

@export var tiles: GridMap
## Whether a postbox stands beside each Exit, as scenery. Not where Postboxes are to be used.
@export var postbox_at_exit := true
## Cells (x, z) whose walls carry no prints, for where a Level puts scenery of its own there.
@export var bare: Array[Rect2i] = []
@export_group("Place and hour")
## Sheets laid out as garden.png and abbey.png, for another place in the garden; null keeps those.
@export var plants_sheet: Texture2D
@export var wall_sheet: Texture2D
## Folded scenery on the caps of the walls, or null for plants and windows alone.
@export var wall_pieces: PackedScene
## The light of the hour: the sun's, and what fills its shadows.
@export var sun_color := Color(1.0, 0.95, 0.84)
@export var sun_energy := 0.9
@export var sky_color := Color(0.86, 0.88, 1.0)
@export var sky_energy := 0.62
## What the hour does to the scenery's prints and the leaves below, which no light reaches.
@export var print_tint := Color.WHITE

# The tile library in the paving it was last made in, for the next Level with the same.
static var _paved: MeshLibrary
static var _paved_in: Texture2D

var _pieces: WallPieces
var _paving: Texture2D
var _leaves: Texture2D

@onready var _canopy: MeshInstance3D = $Canopy
@onready var _plants: SceneryPrints = $Plants
@onready var _abbey: SceneryPrints = $Abbey


func _ready() -> void:
	if wall_pieces:
		_pieces = wall_pieces.instantiate() as WallPieces
		add_child(_pieces)
	_light()
	# A Dungeon sets its tiles in its own _ready, after ours.
	_plant.call_deferred()


## Takes on `look`, all of it. Before it enters the tree.
func wear(look: GardenLook) -> void:
	assert(not is_node_ready(), "wear() comes before the Garden is ready")
	plants_sheet = look.plants_sheet
	wall_sheet = look.wall_sheet
	wall_pieces = look.wall_pieces
	_paving = look.paving
	_leaves = look.canopy
	sun_color = look.sun_color
	sun_energy = look.sun_energy
	sky_color = look.sky_color
	sky_energy = look.sky_energy
	print_tint = look.print_tint


# The scene's materials and light are shared by every Garden, so this one changes copies.
func _light() -> void:
	_dress(_plants, plants_sheet)
	_dress(_abbey, wall_sheet)
	var leaves := _canopy.mesh.surface_get_material(0).duplicate() as ShaderMaterial
	leaves.set_shader_parameter(&"tint", print_tint)
	if _leaves:
		leaves.set_shader_parameter(&"leaves", _leaves)
	if _paving:
		tiles.mesh_library = _in_paving(tiles.mesh_library, _paving)
	_canopy.material_override = leaves
	var sun := $Sun as DirectionalLight3D
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	var environment := $WorldEnvironment as WorldEnvironment
	environment.environment = environment.environment.duplicate() as Environment
	environment.environment.ambient_light_color = sky_color
	environment.environment.ambient_light_energy = sky_energy


# `library` with `paving` on every tile. Its meshes are shared by every Level, so this one gets copies.
static func _in_paving(library: MeshLibrary, paving: Texture2D) -> MeshLibrary:
	if paving == _paved_in:
		return _paved
	var paved := library.duplicate() as MeshLibrary
	var copies: Dictionary[Material, ShaderMaterial] = {}
	for item in paved.get_item_list():
		var mesh := paved.get_item_mesh(item).duplicate() as Mesh
		for surface in mesh.get_surface_count():
			var stone := mesh.surface_get_material(surface)
			if stone not in copies:
				copies[stone] = stone.duplicate() as ShaderMaterial
				copies[stone].set_shader_parameter(&"paper", paving)
			mesh.surface_set_material(surface, copies[stone])
		paved.set_item_mesh(item, mesh)
	_paved = paved
	_paved_in = paving
	return paved


func _dress(prints: SceneryPrints, sheet: Texture2D) -> void:
	var material := prints.material_override.duplicate() as ShaderMaterial
	material.set_shader_parameter(&"tint", print_tint)
	if sheet:
		material.set_shader_parameter(&"sheet", sheet)
	prints.material_override = material


func _plant() -> void:
	if not is_inside_tree():
		return
	var cells := tiles.get_used_cells()
	if cells.is_empty():
		return
	var bounds := Rect2i(Vector2i(cells[0].x, cells[0].z), Vector2i.ONE)
	for cell in cells:
		bounds = bounds.expand(Vector2i(cell.x, cell.z))
	_canopy.position = Vector3(bounds.get_center().x, -1.2, bounds.get_center().y)
	_canopy.scale = Vector3(bounds.size.x + 40, 1.0, bounds.size.y + 40)

	var walls := tiles.get_used_cells_by_item(Dungeon.FULL_WALL)
	var stairs := tiles.get_used_cells_by_item(Dungeon.STAIRS)
	var cracks := tiles.get_used_cells_by_item(Dungeon.CRACKED_FLOOR)
	# Reserve space once. Only full walls can have windows. The stairs have two prints.
	_abbey.reserve(walls.size() + stairs.size() * 2)
	walls.append_array(tiles.get_used_cells_by_item(Dungeon.HALF_WALL))
	walls.append_array(tiles.get_used_cells_by_item(Dungeon.CORNER_HALF_WALL))
	_plants.reserve(walls.size() * 2 + cracks.size())

	if _pieces:
		_pieces.reserve(walls.size())
	var reserved: Array[Vector3i] = []
	for cell in stairs:
		reserved.append_array(_abbey.frame_exit(tiles, cell, ARCH, _abbey if postbox_at_exit else null))
	for cell in walls:
		if cell in reserved or _is_bare(cell):
			continue
		var centre := tiles.map_to_local(cell)
		var full := tiles.get_cell_item(cell) == Dungeon.FULL_WALL
		var front := SceneryPrints.wall_front(tiles, cell, 5) if full else Vector3.ZERO
		if _pieces and _pieces.place(cell, centre, front, full):
			continue
		if front != Vector3.ZERO:
			_abbey.place(WINDOW, centre + Vector3.UP * 0.53, front, 2.15)
		_plants_on_wall(cell, centre, full)
	for cell in cracks:
		if hash(cell) % 3 == 0:
			# A small fern grows from the seam beside a chipped tile.
			var sprig := tiles.map_to_local(cell) + Vector3(0.5, 0.0, 0.5)
			_plants.place(_crop(4), sprig, VIEW, 0.18 + 0.02 * (hash(cell) % 5))


func _is_bare(cell: Vector3i) -> bool:
	return bare.any(func(area: Rect2i) -> bool: return area.has_point(Vector2i(cell.x, cell.z)))


## Flowers sit on the cap. A second, almost vertical print can hang over an exposed face.
## Use the cell coordinates so a garden always grows back the same without any random draws.
func _plants_on_wall(cell: Vector3i, centre: Vector3, full: bool) -> void:
	var sample := hash(cell)
	var top := 0.68 if full else 0.34
	var size := (1.35 if full else 0.8) * (0.8 + (sample % 9) * 0.055)
	if sample % 5 > 1:
		var patch := FLOWERS[(sample >> 8) % FLOWERS.size()]
		var offset := 0.18 + 0.05 * ((sample >> 4) % 8)
		var base := centre + Vector3.UP * (top - 0.095) + VIEW * offset
		_plants.place(_crop(patch), base, VIEW + Vector3.UP * 0.85, size)
	if (sample >> 12) % 3 == 0:
		return
	var front := Vector3(SceneryPrints.exposed_side(tiles, cell))
	if front != Vector3.ZERO:
		var patch := VINES[(sample >> 16) % VINES.size()]
		var foot := centre + front * 0.65 + Vector3.UP * (top * 0.03)
		_plants.place(_crop(patch), foot, front + Vector3.UP * 0.11, size)


static func _crop(panel: int) -> Rect2:
	return Rect2((panel % 3) * 512, (panel / 3) * 512, 512, 512)
