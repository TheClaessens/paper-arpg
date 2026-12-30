class_name DungeonPlan
extends RefCounted
## The layout and navmesh for a Dungeon. The same Seed and tuning give the same plan.

var seed: int
var layout: DungeonLayout
var navmesh: NavigationMesh
## Keep only the Exit room and its approach (see Dungeon.exit_room_only).
var exit_room_only := false
## Whether the layout is whole: false when it gave up (.scratch/dungeon/spec.md, rule 13).
var is_laid_out := false


## `empty_navmesh` is baked into, by the numbers it holds.
func _init(of_seed: int, tuning: DungeonTuning, empty_navmesh: NavigationMesh) -> void:
	seed = of_seed
	layout = DungeonLayout.new(tuning)
	navmesh = empty_navmesh


## Makes it now.
func make() -> void:
	is_laid_out = layout.lay_out(seed)
	if not is_laid_out:
		return
	if exit_room_only:
		layout.keep_exit_room()
	_bake()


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
	NavigationServer3D.bake_from_source_geometry_data(navmesh, source)
	print_verbose("Dungeon %d: navmesh baked in %.1f ms" % [seed, (Time.get_ticks_usec() - started) / 1000.0])
