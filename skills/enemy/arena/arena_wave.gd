class_name ArenaWave
extends RefCounted
## An expanding wave stays where it started, even after the Crab starts another.
## A Character passes its front once, including if it Burrows through it.

const THICKNESS := 0.54

var centre: Vector2
var warning: float
var core: float
var radius: float
var gap: float
var half_gap: float
var age := 0.0
var _speed: float
var _drift: float
var _last_radius: float
var _passed: Dictionary[int, bool] = {}


func _init(at: Vector2, target: Vector2, velocity: Vector2, phase: int, side: float, second: bool) -> void:
	centre = at
	var room := ArenaFolds.FLOOR
	var furthest := (centre - room.position).max(room.end - centre)
	_last_radius = furthest.length() + THICKNESS * 0.5
	var delta := target - at
	var bearing := delta.angle()
	if phase == 0: # Breakwater teaches how to cross a wide, moving gap.
		core = 1.0
		warning = 1.03
		_speed = 6.4
		half_gap = 0.46
		gap = bearing + side * 0.5
		_drift = side * 0.68
	else:
		core = 1.9
		warning = 0.76 if second else 0.84
		_speed = 9.0 + phase * 0.5
		var distance := maxf(3.0, delta.length())
		half_gap = minf(0.40, (1.5 - phase * 0.1) / distance)
		var offset := (2.05 + phase * 0.14) / distance
		# Ask a runner to reverse, unless the other side gives a gap clear of the walls.
		var cross := delta.normalized().cross(velocity)
		if absf(cross) > 0.35:
			side = -signf(cross)
		var floor := ArenaFolds.FLOOR.grow(-0.9)
		var preferred := at + Vector2.from_angle(bearing + side * offset) * distance
		var other := at + Vector2.from_angle(bearing - side * offset) * distance
		if not floor.has_point(preferred) and floor.has_point(other):
			side = -side
		_drift = side * 0.95 / distance
		gap = bearing + side * offset - _drift * (distance - core) / _speed
	radius = core


func advance(delta: float) -> void:
	age += delta
	var step := clampf(age - warning, 0.0, delta)
	radius += step * _speed
	gap += step * _drift


func has_left_room() -> bool:
	return radius > _last_radius


func hits(id: int, position: Vector2) -> bool:
	var relative := position - centre
	if age < warning or id in _passed or relative.length() > radius + THICKNESS * 0.5:
		return false
	_passed[id] = true
	return relative.length() < core or absf(angle_difference(gap, relative.angle())) > half_gap


func draw(marks: ArenaMarks) -> void:
	var charging := age < warning
	if charging:
		marks.disc(centre, core, Color(ArenaMarks.RED, 0.32))
		marks.ring(centre, core - 0.13, 0.08, ArenaMarks.CREAM, 0.0, TAU * age / warning)
	var width := 0.22 if charging else THICKNESS
	var a := gap + half_gap
	var b := gap + TAU - half_gap
	marks.ring(centre, radius, width + 0.10, ArenaMarks.CREAM, a, b)
	marks.ring(centre, radius, width, ArenaMarks.RED, a, b)
	marks.ring(centre, radius, 0.27, ArenaMarks.INK, gap - half_gap, gap + half_gap)
	marks.ring(centre, radius, 0.17, ArenaMarks.MINT, gap - half_gap, gap + half_gap)
	marks.ring(centre, radius + 5.0, 10.0, Color("168e8055"), gap - half_gap, gap + half_gap)
	for angle: float in [a, b]:
		var way := Vector2.from_angle(angle)
		var start := centre + way * radius
		var end := centre + way * (radius + 12.0)
		marks.line(start, end, 0.13, ArenaMarks.INK)
		marks.line(start, end, 0.07, ArenaMarks.MINT)
	var direction := Vector2.from_angle(gap)
	for i in 6:
		marks.arrow(centre + direction * (radius + 0.5 + i * 0.85), direction, ArenaMarks.MINT)
