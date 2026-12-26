class_name LandingSpot
## The Landing spot (see GLOSSARY.md): where a movement Skill puts its Character.
## Every such Skill shares the rule, so it lives here.

## How far the line steps while it measures an obstacle, looks for floor or backs up, in world units.
const STEP := 0.05
## How far the Character's centre lands from an obstacle or an Enemy's body: the navmesh's agent
## radius, so the Character lands where it could have walked.
const CLEARANCE := 0.3
## How far past the end the line looks for where an obstacle ends. A longer obstacle has no floor
## past it.
const FARTHEST := 10.0
## How far past an obstacle, or past an end beside one, the line looks for floor: far enough for a
## line that meets a wall at 12° (CLEARANCE / sin 12°).
const LOOK_PAST := 1.5
## How near the navmesh a spot must be to count as floor the Character could walk on: on it, give
## or take rounding, so a spot on the floor keeps the navmesh's clearance from walls.
const ON_FLOOR := 0.01
## How high above the ground the line runs: below the top of the lowest prop, a table 0.31 high.
const HEIGHT := 0.25
## How far off the navmesh the line may start and still be moved onto it, in world units: a body that
## touches a wall stands a little nearer it than the navmesh goes.
const TOUCHING := 0.1
## The `enemy` physics layer: Enemies' bodies.
const ENEMIES := 1 << 2


## The Landing spot for a line from `from` to `to`, on the ground at `from`'s height, read from
## `world`'s physics space and navigation map. If `to` falls inside an obstacle, it is measured
## along the line: an end short of its middle lands before it, an end at or past the middle lands
## on the floor just past it, unless there is none within LOOK_PAST, or another obstacle comes
## first. An end off the floor beside an obstacle lands on the nearer floor, past it or before it;
## an end in the void, on the floor's edge. Floor is the navmesh, which keeps a body's width from
## every wall; a line from a `from` that touches a wall is first moved off it, so it can run along the
## wall. Last, the spot backs along the line, onto floor only, until it is clear of Enemies.
static func find(from: Vector3, to: Vector3, world: World3D) -> Vector3:
	var space := world.direct_space_state
	if on_floor(world, from, TOUCHING):
		var nearest := NavigationServer3D.map_get_closest_point(world.navigation_map, from)
		var off_the_wall := Vector3(nearest.x - from.x, 0.0, nearest.z - from.z)
		from += off_the_wall
		to += off_the_wall
	var direction := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	var end := Vector3(to.x, from.y, to.z)
	var blocked := func(spot: Vector3) -> bool: return in_obstacle(space, spot)
	var off_floor := func(spot: Vector3) -> bool: return not _standable(world, spot)
	# Ahead to floor, stopping at an obstacle, not past LOOK_PAST.
	var floor_ahead := func(spot: Vector3) -> Vector3: return _step_while(spot, direction, LOOK_PAST,
			func(at: Vector3) -> bool: return not on_floor(world, at) and not in_obstacle(space, at))
	var spot := end
	if in_obstacle(space, end):
		var enters := _step_while(end, -direction, _ahead_of(from, end, direction), blocked)
		var leaves := _step_while(end, direction, FARTHEST, blocked)
		if end.distance_to(enters) >= end.distance_to(leaves): # at or past its middle
			var past: Vector3 = floor_ahead.call(leaves)
			if _standable(world, past):
				spot = past
	elif not _standable(world, end): # beside an obstacle, or in the void
		var past: Vector3 = floor_ahead.call(end)
		var before := _step_while(end, -direction, _ahead_of(from, end, direction), off_floor)
		if _standable(world, past) and end.distance_to(past) < end.distance_to(before):
			spot = past
	# Back along the line, through any obstacle, to floor clear of Enemies.
	return _step_while(spot, -direction, _ahead_of(from, spot, direction),
			func(at: Vector3) -> bool: return not _standable(world, at) or _overlaps_enemy(space, at))


## Steps `spot` along `direction`, STEP at a time, while `keep_going` says so of where it is, at most
## `limit` far. Where it stops.
static func _step_while(spot: Vector3, direction: Vector3, limit: float, keep_going: Callable) -> Vector3:
	var walked := 0.0
	while walked < limit and keep_going.call(spot):
		spot += direction * STEP
		walked += STEP
	return spot


## How far `spot` is ahead of `from` along `direction`: as far as the line can back up.
static func _ahead_of(from: Vector3, spot: Vector3, direction: Vector3) -> float:
	return (spot - from).dot(direction)


## Whether the Character could stand on `spot`: on the floor, not inside an obstacle.
static func _standable(world: World3D, spot: Vector3) -> bool:
	return on_floor(world, spot) and not in_obstacle(world.direct_space_state, spot)


## Whether `spot` on the ground is inside something that blocks walking.
static func in_obstacle(space: PhysicsDirectSpaceState3D, spot: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = spot + Vector3.UP * HEIGHT
	query.collision_mask = Hurtbox.WORLD
	return not space.intersect_point(query, 1).is_empty()


## Whether the Character's body, standing on `spot`, would overlap an Enemy's.
static func _overlaps_enemy(space: PhysicsDirectSpaceState3D, spot: Vector3) -> bool:
	var body := SphereShape3D.new()
	body.radius = CLEARANCE
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * HEIGHT)
	query.collision_mask = ENEMIES
	return not space.intersect_shape(query, 1).is_empty()


## Whether there is open ground at `spot`: floor, up to the foot of the walls and props the navmesh
## keeps clear of, but not inside one.
static func on_open_ground(world: World3D, spot: Vector3) -> bool:
	return on_floor(world, spot, CLEARANCE * 1.5) and not in_obstacle(world.direct_space_state, spot)


## `spot` if there is open ground there, or else the floor nearest to it, at `spot`'s height.
static func nearest_open_ground(world: World3D, spot: Vector3) -> Vector3:
	if on_open_ground(world, spot):
		return spot
	var nearest := NavigationServer3D.map_get_closest_point(world.navigation_map, spot)
	return Vector3(nearest.x, spot.y, nearest.z)


## `spot`, or the first open ground on the way from there to `middle`, or `middle` itself.
static func open_ground_toward(world: World3D, spot: Vector3, middle: Vector3) -> Vector3:
	while spot != middle and not on_open_ground(world, spot):
		spot = spot.move_toward(middle, STEP)
	return spot


## Whether `spot` is on floor the Character could walk on: no farther than `within` from the navmesh,
## seen from above. The one rule for floor, tests included.
static func on_floor(world: World3D, spot: Vector3, within := ON_FLOOR) -> bool:
	var nearest := NavigationServer3D.map_get_closest_point(world.navigation_map, spot)
	return Vector2(nearest.x - spot.x, nearest.z - spot.z).length() <= within
