class_name ArenaMarks
extends MeshInstance3D
## Ground warnings for a sequence of strikes. Everything is drawn in the Level's x,z coordinates,
## including when the Enemy walks across them. All the moving marks share a single mesh.

const INK := Color("162f51")
const CREAM := Color("fff3d3")
const RED := Color("c42341")
const MINT := Color("8affe0")
const GOLD := Color("ffbe51")
const FONT := preload("res://assets/fonts/lilita-one/LilitaOne-Regular.ttf")

var _paper := ImmediateMesh.new()
var _labels: Array[Label3D] = []
var _used := 0
var _drawing := false


func _ready() -> void:
	mesh = _paper
	top_level = true
	global_position = Vector3.UP * GroundMark.HEIGHT


func clear() -> void:
	_paper.clear_surfaces()
	_used = 0


func finish() -> void:
	for index in range(_used, _labels.size()):
		_labels[index].hide()
	if _drawing:
		_paper.surface_end()
		_drawing = false


## Reuse the labels. The number needed changes with the attack and its phase.
func label(at: Vector2, text: String, colour: Color, height := 0.2) -> void:
	if _used == _labels.size():
		var created := Label3D.new()
		created.font = FONT
		created.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		created.font_size = 60
		created.outline_size = 20
		created.outline_modulate = INK
		created.pixel_size = 0.009
		created.no_depth_test = true
		created.render_priority = 21
		created.outline_render_priority = 20
		add_child(created)
		_labels.append(created)
	var mark := _labels[_used]
	_used += 1
	mark.position = Vector3(at.x, height, at.y)
	mark.modulate = colour
	mark.text = text
	mark.show()


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, colour: Color) -> void:
	if not _drawing:
		_paper.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_drawing = true
	_paper.surface_set_color(colour)
	_paper.surface_add_vertex(Vector3(a.x, 0, a.y))
	_paper.surface_add_vertex(Vector3(b.x, 0, b.y))
	_paper.surface_add_vertex(Vector3(c.x, 0, c.y))
	_paper.surface_add_vertex(Vector3(c.x, 0, c.y))
	_paper.surface_add_vertex(Vector3(d.x, 0, d.y))
	_paper.surface_add_vertex(Vector3(a.x, 0, a.y))


func line(a: Vector2, b: Vector2, width: float, colour: Color) -> void:
	var side := (b - a).normalized().orthogonal() * width * 0.5
	_quad(a - side, a + side, b + side, b - side, colour)


func ring(at: Vector2, radius: float, width: float, colour: Color, start := 0.0, end := TAU) -> void:
	var steps := clampi(ceili((end - start) * radius * 4.0), 16, 120)
	var inner := maxf(radius - width * 0.5, 0.0)
	var outer := radius + width * 0.5
	var last := Vector2.from_angle(start)
	for index in range(1, steps + 1):
		var next := Vector2.from_angle(lerpf(start, end, float(index) / steps))
		_quad(at + last * inner, at + last * outer, at + next * outer, at + next * inner, colour)
		last = next


func disc(at: Vector2, radius: float, colour: Color) -> void:
	ring(at, radius * 0.5, radius, colour)


func border(a: Vector2, b: Vector2, colour: Color) -> void:
	line(a, b, 0.13, CREAM)
	line(a, b, 0.065, colour)


func box(rect: Rect2, fill: Color, edge: Color) -> void:
	var a := rect.position
	var c := rect.end
	var b := Vector2(c.x, a.y)
	var d := Vector2(a.x, c.y)
	_quad(a, b, c, d, fill)
	border(a, b, edge)
	border(b, c, edge)
	border(c, d, edge)
	border(d, a, edge)


func arrow(at: Vector2, way: Vector2, colour: Color) -> void:
	var side := way.orthogonal() * 0.16
	line(at - way * 0.16 + side, at, 0.085, colour)
	line(at - way * 0.16 - side, at, 0.085, colour)
