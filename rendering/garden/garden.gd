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
@export_group("Place and hour")
## Sheets laid out as garden.png and abbey.png, for another place in the garden; null keeps those.
@export var plants_sheet: Texture2D
@export var wall_sheet: Texture2D
## The light of the hour: the sun's, and what fills its shadows.
@export var sun_color := Color(1.0, 0.95, 0.84)
@export var sun_energy := 0.9
@export var sky_color := Color(0.86, 0.88, 1.0)
@export var sky_energy := 0.62
## What the hour does to the scenery's prints and the leaves below, which no light reaches.
@export var print_tint := Color.WHITE

@onready var _canopy: MeshInstance3D = $Canopy
@onready var _plants: SceneryPrints = $Plants
@onready var _abbey: SceneryPrints = $Abbey


func _ready() -> void:
	_light()
	# A Dungeon sets its tiles in its own _ready, after ours.
	_plant.call_deferred()


# The scene's materials and light are shared by every Garden, so this one changes copies.
func _light() -> void:
	_dress(_plants, plants_sheet)
	_dress(_abbey, wall_sheet)
	var leaves := _canopy.mesh.surface_get_material(0).duplicate() as ShaderMaterial
	leaves.set_shader_parameter(&"tint", print_tint)
	_canopy.material_override = leaves
	var sun := $Sun as DirectionalLight3D
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	var environment := $WorldEnvironment as WorldEnvironment
	environment.environment = environment.environment.duplicate() as Environment
	environment.environment.ambient_light_color = sky_color
	environment.environment.ambient_light_energy = sky_energy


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

	var reserved: Array[Vector3i] = []
	for cell in stairs:
		reserved.append_array(_abbey.frame_exit(tiles, cell, ARCH, _abbey if postbox_at_exit else null))
	for cell in walls:
		if cell in reserved:
			continue
		var centre := tiles.map_to_local(cell)
		var full := tiles.get_cell_item(cell) == Dungeon.FULL_WALL
		var front := SceneryPrints.wall_front(tiles, cell, 5) if full else Vector3.ZERO
		if front != Vector3.ZERO:
			_abbey.place(WINDOW, centre + Vector3.UP * 0.53, front, 2.15)
		_plants_on_wall(cell, centre, full)
	for cell in cracks:
		if hash(cell) % 3 == 0:
			# A small fern grows from the seam beside a chipped tile.
			var sprig := tiles.map_to_local(cell) + Vector3(0.5, 0.0, 0.5)
			_plants.place(_crop(4), sprig, VIEW, 0.18 + 0.02 * (hash(cell) % 5))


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
