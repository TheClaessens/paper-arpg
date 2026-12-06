class_name LandingSpot
## The Landing spot (see GLOSSARY.md): where a movement Skill puts its Character. Every movement
## Skill shares the rule, so it lives here, and a movement Skill calls find().

## How far the line steps while it measures an obstacle or backs off an Enemy, in world units.
const STEP := 0.05
## How far the Character's centre lands from an obstacle or an Enemy's body: the navmesh's agent
## radius, so the Character lands where it could have walked.
const CLEARANCE := 0.3
## How far past the end the line looks for where an obstacle ends. A longer obstacle has no floor
## past it.
const FARTHEST := 10.0
## How near the navmesh a spot must be to count as floor the Character could walk on.
const ON_FLOOR := 0.1
## How high above the ground the line runs: below the top of the lowest prop, a table 0.31 high.
const HEIGHT := 0.25
## The `world` physics layer: what blocks walking.
const WORLD := 1 << 0
## The `enemy` physics layer: Enemies' bodies.
const ENEMIES := 1 << 2


## The Landing spot for a line from `from` to `to`, on the ground at `from`'s height, read from
## `world`'s physics space and navigation map. If `to` falls inside an obstacle, it is measured
## along the line: an end short of its middle lands before it, an end at or past the middle lands
## past it, unless there is no floor past it. A spot off the floor backs along the line to the
## floor's edge. Then the spot backs off any Enemy it would overlap.
static func find(from: Vector3, to: Vector3, world: World3D) -> Vector3:
	var space := world.direct_space_state
	var direction := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	var spot := Vector3(to.x, from.y, to.z)
	if _in_obstacle(space, spot):
		var enters := spot
		while _in_obstacle(space, enters) and (enters - from).dot(direction) > 0.0:
			enters -= direction * STEP
		var leaves := spot
		while _in_obstacle(space, leaves) and leaves.distance_to(spot) < FARTHEST:
			leaves += direction * STEP
		var before := enters - direction * CLEARANCE
		var past := leaves + direction * CLEARANCE
		var past_middle := spot.distance_to(enters) >= spot.distance_to(leaves)
		spot = past if past_middle and _on_floor(world, past) and not _in_obstacle(space, past) else before
	# Off the floor (the void past the Dungeon's edge): back along the line, through any wall, to
	# the floor's edge. The navmesh already keeps its edge a body's width from walls.
	while not _on_floor(world, spot) and (spot - from).dot(direction) > 0.0:
		spot -= direction * STEP
	while _overlaps_enemy(space, spot) and (spot - from).dot(direction) > 0.0:
		spot -= direction * STEP
		while _in_obstacle(space, spot) and (spot - from).dot(direction) > 0.0: # back through it
			spot -= direction * STEP
	return spot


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


## Whether `spot` is on floor the Character could walk on: on the navmesh, seen from above.
static func _on_floor(world: World3D, spot: Vector3) -> bool:
	var nearest := NavigationServer3D.map_get_closest_point(world.navigation_map, spot)
	return Vector2(nearest.x - spot.x, nearest.z - spot.z).length() <= ON_FLOOR
