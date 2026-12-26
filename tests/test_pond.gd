extends GutTest
## The water of a Pond, against a slow and plain way to make the same mesh.

const POND := preload("res://props/pond.tscn")
const MILL_POND := preload("res://scenes/first_act/mill_pond.tscn")

## What each shape is, and its rows: a # is water. The first row and column lie at -2, so some cells are
## below 0.
const SHAPES: Dictionary[String, PackedStringArray] = {
	"one cell": ["#"],
	"a ring with an island": ["####", "#..#", "####"],
	"a ring around one cell": ["###", "#.#", "###"],
	"cells that touch at a corner": ["#.#", ".#.", "#.#"],
	"two waters apart": ["##..#", "##..#"],
	"water with cells in the middle": ["#####", "#####", "#####", "####.", "####."],
	"every way a corner can lie": ["#..##.#", "##.#..#", ".###.##", "#.#.###", "###.#.#"],
}


func _cells(rows: PackedStringArray) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for z in rows.size():
		for x in rows[z].length():
			if rows[z][x] == "#":
				cells.append(Vector2i(x - 2, z - 2))
	return cells


func _pond(cells: Array[Vector2i]) -> Pond:
	var pond: Pond = POND.instantiate()
	pond.cells = cells
	add_child_autofree(pond)
	return pond


func _mesh(pond: Pond) -> ArrayMesh:
	return (pond.get_node("Water") as MeshInstance3D).mesh


# Each corner by itself, looking for the ground around it: what the Pond did before it was made fast.
func _plain_water(cells: Array[Vector2i]) -> ArrayMesh:
	var maker := SurfaceTool.new()
	maker.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in cells:
		for i in Pond.CUTS * Pond.CUTS:
			var square := Vector2(cell) + Vector2(i % Pond.CUTS, floorf(float(i) / Pond.CUTS)) / Pond.CUTS
			for step: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				var at := square + step / Pond.CUTS
				maker.set_color(Color(_plain_bank(at, cells), 0.0, 0.0))
				maker.set_normal(Vector3.UP)
				maker.add_vertex(Vector3(at.x, Pond.DEPTH, at.y))
	return maker.commit()


func _plain_bank(at: Vector2, cells: Array[Vector2i]) -> float:
	var nearest := 0.5
	for x in range(-1, 2):
		for y in range(-1, 2):
			var cell := Vector2i((at + Vector2(x, y) * 0.5).floor())
			if cell in cells:
				continue
			var middle := Vector2(cell) + Vector2.ONE * 0.5
			var off := ((at - middle).abs() - Vector2.ONE * 0.5).max(Vector2.ZERO)
			nearest = minf(nearest, off.length())
	return 1.0 - nearest * 2.0


func _assert_same(mesh: ArrayMesh, plain: ArrayMesh, shape: String) -> void:
	assert_eq(mesh.get_surface_count(), 1, shape)
	assert_eq(mesh.surface_get_primitive_type(0), plain.surface_get_primitive_type(0), shape)
	assert_eq(mesh.surface_get_format(0), plain.surface_get_format(0), shape)
	assert_eq(mesh.get_aabb(), plain.get_aabb(), shape)
	# Compared with ==, as assert_eq would write out thousands of corners.
	var same := mesh.surface_get_arrays(0) == plain.surface_get_arrays(0)
	assert_true(same, "%s: its corners, normals and colours" % shape)


func test_its_water_is_light_at_the_bank_whatever_its_shape() -> void:
	for shape in SHAPES:
		var cells := _cells(SHAPES[shape])
		_assert_same(_mesh(_pond(cells)), _plain_water(cells), shape)


func test_the_mill_ponds_water() -> void:
	var level: Node = autofree(MILL_POND.instantiate())
	var cells := (level.get_node("Pond") as Pond).cells
	_assert_same(_mesh(_pond(cells)), _plain_water(cells), "the Mill pond")


func test_a_pond_without_cells_has_no_water() -> void:
	var pond := _pond([])
	assert_eq(_mesh(pond).get_surface_count(), 0)
	assert_eq(pond.get_child_count(), 1, "only its Water, no colliders")
