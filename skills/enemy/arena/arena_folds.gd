class_name ArenaFolds
extends RefCounted
## One locked sequence of folds. Each mark and the Hit it warns about read the very same rectangle.
## A closed frame keeps hurting anyone who stays outside. A lane can hit each Character only once.

const FLOOR := Rect2(1, 1, 13, 16)
const CLOSE := 1.8
const STRIKE := 0.30

class Lane:
	var rect: Rect2
	var at: float
	var row: bool
	var struck: Dictionary[int, bool] = {}


var lanes: Array[Lane] = []
var field := FLOOR
var opens := 0.0
var rest := 0.0
var _mirrored := false
var _mirror_rows := false
var _binder := false
var _next_clamp: Dictionary[int, float] = {}


## The Cutter marks three parallel lanes. The Binder alternates rows and columns.
func mark(target: Vector2, mirrored: bool, binder: bool, velocity: Vector2) -> void:
	_binder = binder
	var home := target.clamp(FLOOR.position + Vector2.ONE, FLOOR.end - Vector2.ONE)
	var step := (FLOOR.get_center() - home).sign()
	if step.x == 0:
		step.x = 1
	if step.y == 0:
		step.y = 1
	var row := not mirrored
	var width := 1.8 if binder else 1.6
	_lane(row, home, width, 1.08 if binder else 1.04)
	if binder:
		_lane(not row, home, width, 1.73)
		_retreat(lanes[0], velocity, 2.38)
		_retreat(lanes[1], velocity, 3.03)
	else:
		_lane(row, home + step * 2.0, width, 1.75)
		# Against a wall the third lane goes beyond the second. Keep the first safe once spent.
		var third := home - step * 1.9
		var inset := FLOOR.grow(-width * 0.5)
		if not inset.has_point(Vector2(home.x, third.y) if row else Vector2(third.x, home.y)):
			third = home + step * 4.0
		_lane(row, third, width, 2.46)
	rest = 1.6 if binder else 1.5


# Close the side the fox was running into when marked, leaving the spent lane
# clear to cross back through. At rest or against a wall close the wider side.
func _retreat(first: Lane, velocity: Vector2, at: float) -> void:
	var axis := Vector2.AXIS_Y if first.row else Vector2.AXIS_X
	var before := first.rect.position[axis] - field.position[axis]
	var after := field.end[axis] - first.rect.end[axis]
	var forward := velocity[axis] > 0.0
	if absf(velocity[axis]) < 0.5 or minf(before, after) < 1.8:
		forward = after >= before
	_lane(first.row, field.end if forward else field.position, after if forward else before, at)


func press(target: Vector2, mirrored: bool, phase: int) -> void:
	_mirrored = mirrored
	# Behind the corner pillars, a fox on foot can't both sidestep the column and
	# clear a near row in time on Express. Start the rows at the opposite wall.
	_mirror_rows = mirrored
	if target.y < FLOOR.position.y + 3.0:
		_mirror_rows = true
	elif target.y > FLOOR.end.y - 3.0:
		_mirror_rows = false
	if phase == 1:
		_lane(false, target, 2.0, 0.96)
		_strip(true, 0, 1.67)
		_strip(true, 1, 2.40)
		_strip(true, 2, 3.13)
		rest = 1.76
		return
	var size := Vector2(8.5, 9.0) if phase == 2 else Vector2(7.5, 7.5)
	var centre := FLOOR.get_center() + Vector2(-0.9 if mirrored else 0.9, 0.0)
	field = Rect2(centre - size * 0.5, size)
	if phase == 2:
		_strip(true, 0, 2.38)
		_strip(true, 1, 2.99)
		_strip(true, 2, 3.60)
		_lane(false, target, 2.25, 4.24)
		rest = 1.91
	else:
		_strip(true, 0, 2.32)
		_strip(false, 2, 2.83)
		_strip(true, 1, 3.34)
		_strip(false, 1, 3.85)
		_strip(true, 2, 4.36)
		_strip(false, 0, 4.87)
		rest = 2.09


func floodgate(target: Vector2, row: bool) -> void:
	lanes.clear()
	_lane(row, target, 2.0, 1.32)


func _strip(row: bool, order: int, at: float) -> void:
	var reverse := _mirror_rows if row else _mirrored
	var part := 2 - order if reverse else order
	var point := field.position + field.size * ((part + 0.5) / 3.0)
	_lane(row, point, (field.size.y if row else field.size.x) / 3.0, at)


func _lane(row: bool, point: Vector2, width: float, at: float) -> void:
	var lane := Lane.new()
	lane.rect = field
	if row:
		lane.rect.position.y = clampf(point.y - width * 0.5, field.position.y, field.end.y - width)
		lane.rect.size.y = width
	else:
		lane.rect.position.x = clampf(point.x - width * 0.5, field.position.x, field.end.x - width)
		lane.rect.size.x = width
	lane.row = row
	lane.at = at
	lanes.append(lane)
	opens = at + STRIKE


func clamps(previous: float, age: float) -> bool:
	return field != FLOOR and previous < CLOSE and age >= CLOSE


func strikes(previous: float, age: float) -> bool:
	for lane in lanes:
		if previous < lane.at and age >= lane.at:
			return true
	return false


func hits(id: int, position: Vector2, age: float) -> bool:
	if age >= opens:
		return false
	if field != FLOOR and age >= CLOSE and not field.has_point(position):
		if age >= _next_clamp.get(id, 0.0):
			_next_clamp[id] = age + 0.8
			return true
	for lane in lanes:
		if age >= lane.at and age < lane.at + STRIKE and lane.rect.has_point(position) and id not in lane.struck:
			lane.struck[id] = true
			return true
	return false


func draw(marks: ArenaMarks, age: float) -> void:
	if age >= opens:
		return
	if field != FLOOR:
		_clamp_marks(marks, age)
	# A spent lane never paints green over the next warning at a crossing.
	var next := 0
	for lane in lanes:
		if age >= lane.at:
			next += 1
		if age >= lane.at + STRIKE:
			marks.box(lane.rect, Color(ArenaMarks.MINT, 0.14), ArenaMarks.MINT)
	# Show the next two folds, even while the last one lands. A six-way grid
	# of warnings makes the safe crossing look as dangerous as the strike.
	for i in range(mini(next + 1, lanes.size() - 1), -1, -1):
		var lane := lanes[i]
		if age >= lane.at + STRIKE:
			continue
		var time := age - lane.at
		var edge := ArenaMarks.RED
		var fill := Color(edge, 0.16)
		if time >= 0.0:
			fill = Color(edge, 0.88)
		elif time >= -0.34:
			fill = Color(edge, 0.5)
		marks.box(lane.rect, fill, edge)
		var along := Vector2.RIGHT if lane.row else Vector2.DOWN
		var middle := lane.rect.get_center()
		# Keep row numbers on the sides and column numbers at the top and bottom,
		# clear of one another even in the corners of the final six strikes.
		var offset := along * (lane.rect.size.dot(along) * 0.5 - 0.24)
		if time >= 0.0:
			marks.line(middle - offset, middle + offset, 0.12, ArenaMarks.GOLD)
		elif time > -0.5:
			# The two creases meet in the middle when the strike lands.
			var across := along.orthogonal()
			var side := across * absf(lane.rect.size.dot(across)) * -time
			marks.line(middle - offset + side, middle + offset + side, 0.09, ArenaMarks.CREAM)
			marks.line(middle - offset - side, middle + offset - side, 0.09, ArenaMarks.CREAM)
		var number := str(i + (1 if field == FLOOR else 2))
		var colour := ArenaMarks.GOLD if time > -0.34 else ArenaMarks.CREAM
		if _binder:
			# The camera foreshortens opposite corners. Move the numbers off the
			# corner within their own lanes, leaving the creases on the centre line.
			var axis := Vector2.AXIS_Y if lane.row else Vector2.AXIS_X
			middle[axis] = clampf(middle[axis], field.position[axis] + 1.4, field.end[axis] - 1.4)
		marks.label(middle + offset, number, colour)
		marks.label(middle - offset, number, colour)


func _clamp_marks(marks: ArenaMarks, age: float) -> void:
	var red := ArenaMarks.RED
	var fill := Color(red, 0.74 if age >= CLOSE else 0.24)
	var a := field.position
	var b := field.end
	marks.box(Rect2(FLOOR.position, Vector2(a.x - FLOOR.position.x, FLOOR.size.y)), fill, red)
	marks.box(Rect2(b.x, FLOOR.position.y, FLOOR.end.x - b.x, FLOOR.size.y), fill, red)
	marks.box(Rect2(a.x, FLOOR.position.y, field.size.x, a.y - FLOOR.position.y), fill, red)
	marks.box(Rect2(a.x, b.y, field.size.x, FLOOR.end.y - b.y), fill, red)
	if age < CLOSE:
		marks.box(field, Color(ArenaMarks.MINT, 0.10), ArenaMarks.MINT)
		for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var edge := field.get_center() + direction * field.size * 0.5
			# The four moving creases touch the fixed frame exactly at the clamp.
			var wall := FLOOR.get_center() + direction * FLOOR.size * 0.5
			var crease := edge + direction * (wall - edge).dot(direction) * (1.0 - age / CLOSE)
			var along := direction.orthogonal() * field.size * 0.5
			marks.line(crease - along, crease + along, 0.11, ArenaMarks.CREAM)
			marks.arrow(crease, -direction, ArenaMarks.CREAM)
			if direction.y != 0.0:
				marks.label(edge + direction * 0.95, "1", ArenaMarks.GOLD)
