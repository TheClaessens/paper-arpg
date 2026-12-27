@tool
class_name Pond
extends StaticBody3D
## Water in a Level: nobody walks on it, but everyone sees and throws over it, and Burrow goes under it.
## Its cells are those of the Level's tiles, which have a gap there. It makes its water and its colliders
## from them.

## How high the colliders stand: over LandingSpot.HEIGHT, so nobody pops up in the water, and below where
## balls fly and Characters look.
const BANK := 0.28
## Where the water lies: a little below the floor.
const DEPTH := -0.08
## How finely each cell is cut, for the light edge at the bank.
const CUTS := 4
## The cells around a cell.
const AROUND: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0),
	Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

## The cells it covers, by their x and z.
@export var cells: Array[Vector2i] = []


func _ready() -> void:
	if visible: # At the quay the sea shows through the gaps. The banks still stop walking.
		($Water as MeshInstance3D).mesh = _water()
	for cell in cells:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.0, BANK, 1.0)
		shape.shape = box
		shape.position = Vector3(cell.x + 0.5, BANK / 2.0, cell.y + 0.5)
		add_child(shape)


# One flat mesh. The colour of a corner says how near the bank it is. Its corners hold what those of
# pond_water.tres in the scene hold, which stands in for it so that WarmUp gets the right thing ready.
# It is made as the Level comes in, so the corners of one cell are worked out once and moved to each cell.
func _water() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if cells.is_empty():
		return mesh
	var covered: Dictionary[Vector2i, bool] = {} # a Dictionary, as searching an Array this often is slow
	for cell in cells:
		covered[cell] = true
	var one_cell := _corners()
	var colours_by_banks: Dictionary[Array, PackedColorArray] = {} # many cells have the same banks
	var corners := PackedVector3Array()
	var colours := PackedColorArray()
	for cell in cells:
		var banks: Array[Vector2i] = []
		for side in AROUND:
			if not covered.has(cell + side):
				banks.append(side)
		if not colours_by_banks.has(banks):
			colours_by_banks[banks] = _colours(one_cell, banks)
		corners.append_array(Transform3D(Basis.IDENTITY, Vector3(cell.x, 0.0, cell.y)) * one_cell)
		colours.append_array(colours_by_banks[banks])
	var normals := PackedVector3Array()
	normals.resize(corners.size())
	normals.fill(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# The corners of the triangles of the cell at 0, 0: two for each square it is cut into.
func _corners() -> PackedVector3Array:
	var corners := PackedVector3Array()
	for z in CUTS:
		for x in CUTS:
			for step: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				corners.append(Vector3((x + step.x) / CUTS, DEPTH, (z + step.y) / CUTS))
	return corners


# For each of `corners`, of the cell at 0, 0: 1 on the bank, falling to 0 half a cell into the water. `banks`
# are the cells around it that are not water.
func _colours(corners: PackedVector3Array, banks: Array[Vector2i]) -> PackedColorArray:
	var colours := PackedColorArray()
	for corner in corners:
		var at := Vector2(corner.x, corner.z)
		var nearest := 0.5
		for bank in banks:
			nearest = minf(nearest, at.distance_to(at.clamp(bank, bank + Vector2i.ONE)))
		colours.append(Color(1.0 - nearest * 2.0, 0.0, 0.0))
	return colours
