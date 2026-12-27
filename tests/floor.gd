extends RefCounted
## Floor for tests: a navmesh, for whatever needs floor a Character could walk on (a Landing spot
## is always on it). Preload it: `const Floor := preload("res://tests/floor.gd")`.


## Adds to `test` a navmesh of floor, one rectangle on the ground (x, z) per entry of `rects`, and
## waits until the navigation map has it. Free it with remove(): the map keeps it until its next
## sync, and later tests would find it there.
static func add(test: GutTest, rects: Array[Rect2]) -> NavigationRegion3D:
	var navmesh := NavigationMesh.new()
	var vertices := PackedVector3Array()
	for i in rects.size():
		var rect := rects[i]
		for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
				Vector2(rect.position.x, rect.end.y)]:
			vertices.append(Vector3(corner.x, 0.0, corner.y))
		navmesh.add_polygon(PackedInt32Array([4 * i, 4 * i + 1, 4 * i + 2, 4 * i + 3]))
	navmesh.vertices = vertices
	var region := NavigationRegion3D.new()
	region.navigation_mesh = navmesh
	test.add_child(region)
	while not _has_floor(test, region):
		await test.wait_physics_frames(1)
	return region


## Frees `region`, made by add(), and waits until the navigation map no longer has it.
static func remove(test: GutTest, region: NavigationRegion3D) -> void:
	var probe := _probe(region)
	region.free()
	while LandingSpot.on_floor(test.get_tree().root.world_3d, probe):
		await test.wait_physics_frames(1)


static func _has_floor(test: GutTest, region: NavigationRegion3D) -> bool:
	var world := test.get_tree().root.world_3d
	if NavigationServer3D.map_get_iteration_id(world.navigation_map) == 0:
		return false # never synced yet: a query would fail
	# A Level from a previous test can still cover this point until the next sync.
	return NavigationServer3D.map_get_closest_point_owner(world.navigation_map, _probe(region)) == region.get_rid()


# A spot just inside the first rectangle's far corner: away from the middle of the world, where
# other tests' floors are.
static func _probe(region: NavigationRegion3D) -> Vector3:
	var far_corner := region.navigation_mesh.vertices[2]
	var near_corner := region.navigation_mesh.vertices[0]
	return far_corner + (near_corner - far_corner).limit_length(0.05)
