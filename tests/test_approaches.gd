extends GutTest
## The six departures from the Depot. A player can walk to every fight and prize, but can leave
## the guarded chests alone and still get through to the arena.


func test_the_approaches_lead_to_their_arenas() -> void:
	for act: int in [2, 3]:
		for encounter in 3:
			var path := Campaign.approach(act, encounter)
			var level := (load(path) as PackedScene).instantiate() as ActLevel
			add_child(level)
			assert_eq(level.next, Campaign.arena(act, encounter), path)
			assert_null(level.boss, path)
			assert_false(level.is_open(), path)
			var start := (level.get_node("Entrance") as Marker3D).global_position
			var postbox := level.get_node("Postbox") as StaticBody3D
			assert_between(start.distance_to(postbox.global_position), 1.0, 4.0, path)
			await _walk(level, start)
			if act == 2:
				var quay := level.get_node("Quay") as Quay
				assert_false(quay.is_processing_unhandled_key_input())
				assert_false(quay.postbox_at_exit)
				var sea := quay.get_node("Harbour") as MeshInstance3D
				var water := sea.global_transform * sea.get_aabb()
				for point: Vector3 in [start, (level.get_node("Exit") as Node3D).global_position]:
					point.y = water.position.y
					assert_true(water.grow(0.01).has_point(point), path)
				var pond := level.get_node("Pond") as Pond
				assert_false(pond.visible)
				assert_gt(pond.get_child_count(), 1, "the openings still block walking")
			for enemy: Enemy in level.get_node("Enemies").get_children():
				enemy.health.damage(INF)
			await wait_seconds(0.8)
			assert_true(level.is_open(), path)
			assert_gt(level.get_node("Optional").get_child_count(), 0, path)
			remove_child(level)
			level.free()


func _walk(level: ActLevel, start: Vector3) -> void:
	var map := level.get_world_3d().navigation_map
	var region := level.get_node("NavigationRegion3D") as NavigationRegion3D
	await wait_until(func() -> bool:
		return (NavigationServer3D.map_get_iteration_id(map) > 0
			and NavigationServer3D.map_get_closest_point_owner(map, start) == region.get_rid()), 5.0)
	var exit := level.get_node("Exit") as Area3D
	var goals: Array[Node] = [exit]
	for group: NodePath in [^"Enemies", ^"Optional", ^"Chests"]:
		var children := level.get_node(group).get_children()
		assert_false(children.is_empty(), "%s: %s" % [level.name, group])
		goals.append_array(children)
	var route := NavigationServer3D.map_get_path(map, start, exit.global_position, true)
	for goal: Node3D in goals:
		var label := "%s: %s" % [level.name, level.get_path_to(goal)]
		var path := NavigationServer3D.map_get_path(map, start, goal.global_position, true)
		var short := INF if path.is_empty() else path[-1].distance_to(goal.global_position)
		assert_lt(short, 0.5, label)
		if goal is Enemy:
			var radius := (goal.get_node("Aggro") as Aggro).radius
			assert_gt(start.distance_to(goal.global_position), radius + Aggro.BODY, label)
			var gap := _distance_to_route(goal.global_position, route)
			if level.get_node("Enemies").is_ancestor_of(goal):
				assert_lt(gap, radius, label)
			else:
				assert_gt(gap, radius + Aggro.BODY, label)


# The shortest walk to the Exit should draw in every Enemy that holds it, and miss the side rooms.
func _distance_to_route(spot: Vector3, route: PackedVector3Array) -> float:
	var gap := INF
	for i in range(1, route.size()):
		var near := Geometry3D.get_closest_point_to_segment(spot, route[i - 1], route[i])
		gap = minf(gap, near.distance_to(spot))
	return gap
