class_name LandingSpot
## The Landing spot (see GLOSSARY.md): where a movement Skill puts its Character, or Raise its Ally.
## Every such Skill shares the rule, so it lives here, and calls find() or offset().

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
## The `world` physics layer: what blocks walking.
const WORLD := 1 << 0
## The `enemy` physics layer: Enemies' bodies.
const ENEMIES := 1 << 2


## The Landing spot for a line from `from` to `to`, on the ground at `from`'s height, read from
## `world`'s physics space and navigation map. If `to` falls inside an obstacle, it is measured
## along the line: an end short of its middle lands before it, an end at or past the middle lands
## on the floor just past it, unless there is none within LOOK_PAST, or another obstacle comes
## first. An end off the floor beside an obstacle lands on the nearer floor, past it or before it;
## an end in the void, on the floor's edge. Floor is the navmesh, which keeps a body's width from
## every wall. Last, the spot backs along the line, onto floor only, until it is clear of Enemies.
## The Landing spot of the spot `aimed` (an offset on the ground from `from`), as an offset on the
## ground from `from`: what a Skill aimed at a spot shows and acts on (see Skill.spot_for()).
static func offset(from: Vector3, aimed: Vector3, world: World3D) -> Vector3:
	var landing := find(from, from + aimed, world)
	return Vector3(landing.x - from.x, 0.0, landing.z - from.z)


static func find(from: Vector3, to: Vector3, world: World3D) -> Vector3:
	var space := world.direct_space_state
	var direction := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	var end := Vector3(to.x, from.y, to.z)
	var in_obstacle := func(spot: Vector3) -> bool: return _in_obstacle(space, spot)
	var off_floor := func(spot: Vector3) -> bool: return not _standable(world, spot)
	# Ahead to floor, stopping at an obstacle, not past LOOK_PAST.
	var floor_ahead := func(spot: Vector3) -> Vector3: return _step_while(spot, direction, LOOK_PAST,
			func(at: Vector3) -> bool: return not on_floor(world, at) and not _in_obstacle(space, at))
	var spot := end
	if _in_obstacle(space, end):
		var enters := _step_while(end, -direction, _ahead_of(from, end, direction), in_obstacle)
		var leaves := _step_while(end, direction, FARTHEST, in_obstacle)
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
	return on_floor(world, spot) and not _in_obstacle(world.direct_space_state, spot)


## Whether `spot` on the ground is inside something that blocks walking.
static func _in_obstacle(space: PhysicsDirectSpaceState3D, spot: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = spot + Vector3.UP * HEIGHT
	query.collision_mask = WORLD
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


## Whether `spot` is on floor the Character could walk on: on the navmesh, seen from above. The one
## rule for floor, tests included.
static func on_floor(world: World3D, spot: Vector3) -> bool:
	var nearest := NavigationServer3D.map_get_closest_point(world.navigation_map, spot)
	return Vector2(nearest.x - spot.x, nearest.z - spot.z).length() <= ON_FLOOR
