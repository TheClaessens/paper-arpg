class_name DungeonLayout
extends RefCounted
## The Dungeon's layout: what a Seed and the tuning values turn into, as plain data, before any node
## exists (.scratch/dungeon/spec.md, rules 1–13). Set the tuning, call lay_out(), then read the
## result. A cell is a GridMap cell (x, z) as Vector2i(x, z). A point in metres is Vector2(x, z),
## and cell (x, z) covers [x, x+1] × [z, z+1].

## A room, Pack or Enemy that can't be placed is tried this many times (rule 13).
const ATTEMPTS := 60
## After this many restarts the layout gives up, with an error naming the Seed (rule 13).
const RESTARTS := 100
## The four sides of a room, as the step out of it: east, south, west, north.
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

# The tuning (rule 12), set by the Dungeon from its exports. A range is Vector2i(least, most).
var main_path_rooms := Vector2i(4, 7)
var side_rooms := Vector2i(2, 5)
## A room's floor, in cells a side.
var room_size := Vector2i(5, 9)
## How many cells lie between two rooms' floors, at least.
var room_gap := 2
var corridor_width := 2
var corridor_length := Vector2i(2, 6)
## The chance that a floor cell is cracked floor.
var cracked_chance := 1.0 / 8.0
var packs_per_room := Vector2i(0, 2)
var enemies_per_pack := Vector2i(3, 6)
## How far from its Pack's centre an Enemy starts, at most, in metres.
var pack_radius := 1.5
## How far inside its room's floor an Enemy starts, at least, in metres.
var pack_inset := 0.4
## How far apart two Packs' centres are, at least, in metres.
var pack_spacing := 3.0
## How far from the Entrance every Enemy starts, at least, in metres: the zombie's Aggro radius.
var safe_radius := 6.0
## How far from the stairs cell every Enemy starts, at least, in metres.
var exit_clearance := 1.5

# The result.
## Every floor cell but the stairs, and whether it is cracked floor.
var floor_cells: Dictionary[Vector2i, bool] = {}
## Every wall cell, and whether it is a half wall (rule 5).
var wall_cells: Dictionary[Vector2i, bool] = {}
## Room 0 is the Entrance room and room main_path_length - 1 the Exit room; the main path runs
## through the rooms between them in order, and the side rooms come after it.
var rooms: Array[Rect2i] = []
var main_path_length := 0
## corridors[i] joins rooms[i + 1] to the earlier room it hangs off.
var corridors: Array[Rect2i] = []
## The centre of the Entrance room, in metres.
var entrance := Vector2.ZERO
## The stairs fill this cell of the Exit room, against its wall.
var stairs := Vector2i.ZERO
## The side the stairs climb toward: the step from the stairs cell into that wall.
var stairs_toward := Vector2i.ZERO
var packs: Array[Pack] = []

var _rng := RandomNumberGenerator.new()


## Enemies that start together, around a centre, in one room.
class Pack:
	var room: int
	var centre: Vector2
	## Each Enemy's starting point, in metres.
	var enemies := PackedVector2Array()


## Lays out the Dungeon of `seed`, drawing every number from one RandomNumberGenerator (rule 1).
func lay_out(seed: int) -> void:
	_rng.seed = seed
	for restart in RESTARTS:
		# A restart goes on with the generator's next numbers, so the Seed still decides the result.
		if _place_rooms():
			_lay_floor()
			_place_stairs()
			wall_cells = _walls()
			if _place_packs():
				# The message is built even when the check holds, so it doesn't call problems() again.
				assert(problems().is_empty(), "Seed %d breaks a rule: problems() names it" % seed)
				return
	push_error("The Dungeon's layout gave up after %d restarts, Seed %d" % [RESTARTS, seed])


## Every rule of 2–11 the result breaks, in words, or none (rule 6's chance can't be checked on one
## layout).
func problems() -> PackedStringArray:
	var found := PackedStringArray()
	var exit_room := main_path_length - 1
	if not _within(main_path_length, main_path_rooms):
		found.append("a main path of %d rooms" % main_path_length)
	if not _within(rooms.size() - main_path_length, side_rooms):
		found.append("%d side rooms" % (rooms.size() - main_path_length))
	if exit_room < 1 or exit_room >= rooms.size() or corridors.size() != rooms.size() - 1:
		found.append("%d rooms, %d corridors and a main path of %d can't be checked further"
				% [rooms.size(), corridors.size(), main_path_length])
		return found

	for i in rooms.size():
		var room := rooms[i]
		if not (_within(room.size.x, room_size) and _within(room.size.y, room_size)):
			found.append("room %d is %s cells" % [i, room.size])
		for j in i:
			if rooms[j].grow(room_gap).intersects(room):
				found.append("rooms %d and %d are too close" % [j, i])

	for i in corridors.size():
		var corridor := corridors[i]
		var size := corridor.size
		if not (size.x == corridor_width and _within(size.y, corridor_length)
				or size.y == corridor_width and _within(size.x, corridor_length)):
			found.append("corridor %d is %s cells" % [i, size])
		var touched: Array[int] = []
		for j in rooms.size():
			if _touches(corridor, rooms[j]):
				touched.append(j)
		var room := i + 1
		if touched.size() != 2 or touched[1] != room:
			found.append("corridor %d touches rooms %s, not room %d and one earlier room" % [i, touched, room])
		elif room < main_path_length and touched[0] != room - 1:
			found.append("main path room %d hangs off room %d" % [room, touched[0]])
		elif room > exit_room and touched[0] == exit_room:
			found.append("side room %d hangs off the Exit room" % room)
		for j in i:
			if _touches(corridor, corridors[j]):
				found.append("corridors %d and %d touch" % [j, i])

	if not _floor_is_connected():
		found.append("the floor is not connected")
	var walls := _walls()
	for cell in walls:
		if wall_cells.get(cell) != walls[cell]:
			found.append("the wall at %s should be a %s wall" % [cell, "half" if walls[cell] else "full"])
	if wall_cells.size() != walls.size():
		found.append("%d walls where rule 5 gives %d" % [wall_cells.size(), walls.size()])

	if entrance != _centre(rooms[0]):
		found.append("the Entrance is at %s, not the Entrance room's centre" % entrance)
	if stairs_toward != _far_side() or stairs != _stairs_cell():
		found.append("the stairs are at %s, toward %s" % [stairs, stairs_toward])

	var counts := PackedInt32Array()
	counts.resize(rooms.size())
	for i in packs.size():
		var pack := packs[i]
		if pack.room < 1 or pack.room >= rooms.size():
			found.append("Pack %d is in room %d" % [i, pack.room])
			continue
		counts[pack.room] += 1
		if not _within(pack.enemies.size(), enemies_per_pack):
			found.append("Pack %d has %d Enemies" % [i, pack.enemies.size()])
		for j in i:
			if packs[j].centre.distance_to(pack.centre) < pack_spacing:
				found.append("Packs %d and %d are too close" % [j, i])
		for enemy in pack.enemies:
			if enemy.distance_to(pack.centre) > pack_radius:
				found.append("an Enemy of Pack %d is too far from its centre" % i)
			if not _inside(rooms[pack.room]).has_point(enemy):
				found.append("an Enemy of Pack %d is not inside its room" % i)
			if enemy.distance_to(entrance) < safe_radius:
				found.append("an Enemy of Pack %d is too close to the Entrance" % i)
			if _from_stairs(enemy) < exit_clearance:
				found.append("an Enemy of Pack %d is too close to the stairs" % i)
	for room in range(1, rooms.size()):
		if not _within(counts[room], packs_per_room):
			found.append("room %d has %d Packs" % [room, counts[room]])
	if counts[exit_room] == 0:
		found.append("the Exit room has no Pack")
	return found


## Places the main path, then the side rooms. False when a room still can't be placed.
func _place_rooms() -> bool:
	rooms.clear()
	corridors.clear()
	main_path_length = _rng.randi_range(main_path_rooms.x, main_path_rooms.y)
	var side_count := _rng.randi_range(side_rooms.x, side_rooms.y)
	var width := _rng.randi_range(room_size.x, room_size.y)
	var height := _rng.randi_range(room_size.x, room_size.y)
	rooms.append(Rect2i(0, 0, width, height))
	for room in range(1, main_path_length):
		if not _attach(room - 1):
			return false
	for i in side_count:
		# Any room but the Exit room, which is the last one of the main path.
		var parent := _rng.randi_range(0, rooms.size() - 2)
		if parent >= main_path_length - 1:
			parent += 1
		if not _attach(parent):
			return false
	return true


## Tries a new room, with its corridor, on a random side of rooms[parent].
func _attach(parent: int) -> bool:
	var from := rooms[parent]
	for attempt in ATTEMPTS:
		var side := SIDES[_rng.randi_range(0, 3)]
		var size := Vector2i(_rng.randi_range(room_size.x, room_size.y), _rng.randi_range(room_size.x, room_size.y))
		var length := _rng.randi_range(corridor_length.x, corridor_length.y)
		# The corridor runs along one axis and is corridor_width cells across the other.
		var along := 0 if side.x != 0 else 1
		var across := 1 - along
		var room := Rect2i(Vector2i.ZERO, size)
		# The two rooms share at least corridor_width cells across, for the corridor to fit.
		room.position[across] = _rng.randi_range(
				from.position[across] - size[across] + corridor_width, from.end[across] - corridor_width)
		room.position[along] = from.end[along] + length if side[along] > 0 else from.position[along] - length - size[along]
		var corridor := Rect2i()
		corridor.position[across] = _rng.randi_range(maxi(from.position[across], room.position[across]),
				mini(from.end[across], room.end[across]) - corridor_width)
		corridor.position[along] = from.end[along] if side[along] > 0 else room.end[along]
		corridor.size[along] = length
		corridor.size[across] = corridor_width
		if _fits(room, corridor, parent):
			rooms.append(room)
			corridors.append(corridor)
			return true
	return false


## Whether a new room and its corridor keep clear of everything placed so far (rules 3 and 4).
func _fits(room: Rect2i, corridor: Rect2i, parent: int) -> bool:
	for i in rooms.size():
		if rooms[i].grow(room_gap).intersects(room) or i != parent and _touches(corridor, rooms[i]):
			return false
	for other in corridors:
		if _touches(room, other) or _touches(corridor, other):
			return false
	return true


func _lay_floor() -> void:
	floor_cells.clear()
	for area: Rect2i in rooms + corridors:
		for x in range(area.position.x, area.end.x):
			for z in range(area.position.y, area.end.y):
				floor_cells[Vector2i(x, z)] = _rng.randf() < cracked_chance


## Puts the stairs in the middle of the Exit room's side farthest from its corridor (rule 9).
func _place_stairs() -> void:
	stairs_toward = _far_side()
	stairs = _stairs_cell()
	floor_cells.erase(stairs)


func _far_side() -> Vector2i:
	var room := rooms[main_path_length - 1]
	var corridor := corridors[main_path_length - 2]
	if corridor.end.x <= room.position.x:
		return Vector2i.RIGHT
	if corridor.position.x >= room.end.x:
		return Vector2i.LEFT
	if corridor.end.y <= room.position.y:
		return Vector2i.DOWN
	return Vector2i.UP


func _stairs_cell() -> Vector2i:
	var room := rooms[main_path_length - 1]
	# From the room's middle, out past the far side, then back onto the room's last row there.
	return (room.position + room.size / 2 + stairs_toward * room.size).clamp(room.position, room.end - Vector2i.ONE)


## The walls rule 5 gives around the floor and the stairs.
func _walls() -> Dictionary[Vector2i, bool]:
	var walls: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in floor_cells.keys() + [stairs]:
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var wall := cell + Vector2i(dx, dz)
				if not walls.has(wall) and not _is_ground(wall):
					# Floor west, north or north-west of it puts the wall between that floor and the camera.
					walls[wall] = (_is_ground(wall + Vector2i(-1, 0)) or _is_ground(wall + Vector2i(0, -1))
							or _is_ground(wall + Vector2i(-1, -1)))
	return walls


## Floor or the stairs: what walls stand around.
func _is_ground(cell: Vector2i) -> bool:
	return floor_cells.has(cell) or cell == stairs


## Whether every floor cell and the stairs can be reached from the Entrance room, step by step.
func _floor_is_connected() -> bool:
	var reached: Dictionary[Vector2i, bool] = {rooms[0].position: true}
	var todo: Array[Vector2i] = [rooms[0].position]
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		for side in SIDES:
			var next := cell + side
			if _is_ground(next) and not reached.has(next):
				reached[next] = true
				todo.append(next)
	return reached.size() == floor_cells.size() + 1


## Places each room's Packs. False when the Exit room ends up with none.
func _place_packs() -> bool:
	packs.clear()
	entrance = _centre(rooms[0])
	var exit_room := main_path_length - 1
	for room in range(1, rooms.size()):
		var count := _rng.randi_range(packs_per_room.x, packs_per_room.y)
		if room == exit_room:
			count = maxi(count, 1)
		for i in count:
			var pack := _place_pack(room)
			if pack != null:
				packs.append(pack)
			elif room == exit_room and i == 0:
				return false
	return true


## A Pack in `room`, or null if none fits. A Pack that doesn't fit is left out (rule 8 allows 0).
func _place_pack(room: int) -> Pack:
	var inside := _inside(rooms[room])
	for attempt in ATTEMPTS:
		var pack := Pack.new()
		pack.room = room
		pack.centre = inside.position + Vector2(_rng.randf(), _rng.randf()) * inside.size
		if _is_near_a_pack(pack.centre):
			continue
		var size := _rng.randi_range(enemies_per_pack.x, enemies_per_pack.y)
		while pack.enemies.size() < size and _add_enemy(pack, inside):
			pass
		if pack.enemies.size() == size:
			return pack
	return null


## Adds an Enemy to `pack`, inside `inside` and clear of the Entrance and the stairs.
func _add_enemy(pack: Pack, inside: Rect2) -> bool:
	for attempt in ATTEMPTS:
		var enemy := pack.centre + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * pack_radius
		if inside.has_point(enemy) and enemy.distance_to(entrance) >= safe_radius \
				and _from_stairs(enemy) >= exit_clearance:
			pack.enemies.append(enemy)
			return true
	return false


func _is_near_a_pack(centre: Vector2) -> bool:
	for pack in packs:
		if pack.centre.distance_to(centre) < pack_spacing:
			return true
	return false


## How far `point` is from the stairs cell, in metres.
func _from_stairs(point: Vector2) -> float:
	var cell := Vector2(stairs)
	return point.distance_to(point.clamp(cell, cell + Vector2.ONE))


## Where an Enemy may start in `room`: its floor, pack_inset in from the walls.
func _inside(room: Rect2i) -> Rect2:
	return Rect2(room).grow(-pack_inset)


static func _centre(room: Rect2i) -> Vector2:
	return Vector2(room.position) + Vector2(room.size) / 2.0


## Whether two areas overlap or share an edge or a corner.
static func _touches(a: Rect2i, b: Rect2i) -> bool:
	return a.grow(1).intersects(b)


static func _within(value: int, bounds: Vector2i) -> bool:
	return value >= bounds.x and value <= bounds.y
