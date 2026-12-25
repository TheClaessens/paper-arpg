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

## The cells it covers, by their x and z.
@export var cells: Array[Vector2i] = []


func _ready() -> void:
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
func _water() -> ArrayMesh:
	var maker := SurfaceTool.new()
	maker.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in cells:
		for i in CUTS * CUTS:
			var corner := Vector2(cell) + Vector2(i % CUTS, floorf(float(i) / CUTS)) / CUTS
			for step: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				var at := corner + step / CUTS
				maker.set_color(Color(_bank(at), 0.0, 0.0))
				maker.set_normal(Vector3.UP)
				maker.add_vertex(Vector3(at.x, DEPTH, at.y))
	return maker.commit()


# 1 on the bank, falling to 0 half a cell into the water.
func _bank(at: Vector2) -> float:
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
