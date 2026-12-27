extends GutTest
## The map HUD (.scratch/minimap/spec.md): what becomes Explored, when it starts empty, the
## projection both maps share, where the Minimap, the Map button and its hint show by the device in
## use, and the Map overlay over play (.scratch/ui-overhaul/spec.md, Q12 to Q19 and Q41). The Map
## button and `toggle_map` in the game scene are test_game.gd's.

const Fixture := preload("res://tests/fixture.gd")
const HudScene := preload("res://ui/map_hud.tscn")
const DungeonScene := preload("res://scenes/dungeon.tscn")

var hud: MapHud
var player: Player
var camera: Camera3D


func before_each() -> void:
	player = Fixture.player(self)
	camera = Camera3D.new()
	add_child_autofree(camera)
	camera.global_basis = Basis(Vector3.UP, PI / 4.0) * Basis(Vector3.RIGHT, -0.9)
	hud = HudScene.instantiate()
	hud.player = player
	hud.camera = camera
	# Keep the map above GUT's window, so the real mouse checks reach the Button.
	var layer: CanvasLayer = add_child_autofree(CanvasLayer.new())
	layer.layer = 129
	layer.add_child(hud)


func test_cells_within_reach_are_explored_and_cells_beyond_it_are_not_through_walls_too() -> void:
	var dungeon := _enter_dungeon(7)
	var layout := dungeon.layout
	var at := Vector2(player.global_position.x, player.global_position.z)
	var near := 0
	var far := 0
	for cells: Dictionary in [layout.floor_cells, layout.wall_cells]:
		for cell: Vector2i in cells:
			var within := Vector2(cell.x + 0.5, cell.y + 0.5).distance_to(at) <= hud.reach
			assert_eq(hud.explored.has(cell), within, "cell %s" % cell)
			near += 1 if within else 0
			far += 0 if within else 1
	assert_gt(near, 0, "some cells in reach")
	assert_gt(far, 0, "some cells beyond it")
	var walled := layout.wall_cells.keys().filter(func(cell: Vector2i) -> bool: return hud.explored.has(cell))
	assert_gt(walled.size(), 0, "wall cells are Explored too")


func test_explored_starts_empty_after_a_new_level_and_after_a_restart() -> void:
	var dungeon := _enter_dungeon(7)
	var fresh := hud.explored.keys()
	player.global_position += Vector3(10, 0, 0)
	hud._process(0.0)
	assert_gt(hud.explored.size(), fresh.size(), "Explored grew as the Character walked")
	hud.show_level(null)
	assert_eq(hud.explored.size(), 0, "another Level")
	_enter_dungeon(7) # explores again; then walk on, so the restart has more to forget
	player.global_position += Vector3(10, 0, 0)
	hud._process(0.0)
	var restarted: Dungeon = DungeonScene.instantiate()
	restarted.seed = dungeon.seed
	add_child_autofree(restarted)
	player.global_position = (restarted.get_node("Entrance") as Node3D).global_position
	hud.show_level(restarted)
	assert_eq(hud.explored.keys(), fresh, "a restarted Dungeon starts with just the Entrance's cells, not the earlier, larger set")


func test_the_projection_puts_up_the_screen_above_the_centre_and_right_to_its_right() -> void:
	var view: MapView = hud.get_node("Minimap")
	var axes := Controls.axes_of(view.camera)
	var up := view.to_map(-axes[1] * 3.0)
	assert_almost_eq(up.x, 0.0, 0.001)
	assert_lt(up.y, 0.0, "above the centre")
	assert_almost_eq(up.y, -3.0 * 6.4 * MapView.SQUASH, 0.001, "squashed to 0.6")
	var right := view.to_map(axes[0] * 3.0)
	assert_almost_eq(right.y, 0.0, 0.001)
	assert_almost_eq(right.x, 3.0 * 6.4, 0.001, "to the right, not squashed")


func test_nothing_shows_in_the_sandbox() -> void:
	_enter_dungeon(7)
	assert_true(hud.visible, "a Dungeon shows the Minimap")
	var sandbox: Node3D = autofree(Node3D.new())
	hud.show_level(sandbox)
	assert_false(hud.visible)
	assert_null((hud.get_node("Minimap") as MapView).dungeon)


func test_the_minimap_shows_no_enemy_beyond_reach() -> void:
	var dungeon := _enter_dungeon(7)
	var view: MapView = hud.get_node("Minimap")
	var at := Vector2(player.global_position.x, player.global_position.z)
	var shown := view.enemies_in_reach()
	var all := dungeon.enemies()
	for enemy in all:
		var within := Vector2(enemy.global_position.x, enemy.global_position.z).distance_to(at) <= hud.reach
		assert_eq(shown.has(enemy), within, "Enemy at %s" % enemy.global_position)
	assert_gt(all.size(), shown.size(), "some Enemies are beyond reach")
	assert_gt(shown.size(), 0, "some are in reach")


func test_a_dead_enemy_is_gone_from_both_maps() -> void:
	var dungeon := _enter_dungeon(7)
	var maps: Array[MapView] = [hud.get_node("Minimap"), hud.get_node("Overlay")]
	var enemy := maps[0].enemies_in_reach()[0]
	for map in maps:
		assert_true(map.enemies_in_reach().has(enemy))
	enemy.health.damage(enemy.health.max_health)
	assert_false(dungeon.enemies().has(enemy), "dying, still in the tree")
	for map in maps:
		assert_false(map.enemies_in_reach().has(enemy))


func test_the_folded_sheet_and_live_minimap_share_the_safe_corner() -> void:
	_enter_dungeon(7)
	var view: Control = hud.get_node("Minimap")
	var button: Button = hud.get_node("MapButton")
	var hint: Control = hud.get_node("MapHint")
	var inside := SafeArea.within_margin(hud)
	assert_eq(view.get_rect(), button.get_rect())
	assert_eq(button.position.y, inside.position.y)
	assert_eq(button.get_rect().end.x, inside.end.x)
	assert_true(button.is_visible_in_tree())
	assert_false(hint.is_visible_in_tree())
	hud.show_device(InputDevice.Device.CONTROLLER)
	await wait_process_frames(1)
	assert_eq(view.get_rect(), button.get_rect())
	assert_true(hint.is_visible_in_tree())
	assert_eq(hint.get_rect().end.x, button.get_rect().end.x)
	assert_gt(hint.position.y, button.get_rect().end.y)
	assert_eq((hint.get_node("Badge") as ButtonBadge).action, &"toggle_map")
	hud.show_device(InputDevice.Device.TOUCH)
	assert_false(hint.is_visible_in_tree())


func _touch(at: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 1 # the other thumb can already be on the Touch stick
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
	get_viewport().push_input(event, true)


func test_a_tap_on_either_edge_of_the_folded_sheet_toggles_the_live_map() -> void:
	_enter_dungeon(7)
	var button := hud.get_node("MapButton") as Button
	var overlay := hud.get_node("Overlay") as Control
	var minimap := hud.get_node("Minimap") as Control
	var first := button.get_global_rect().position + Vector2(10.0, 30.0)
	var other := button.get_global_rect().end - Vector2(10.0, 30.0)
	_touch(first, true)
	assert_false(overlay.visible)
	_touch(first, false)
	assert_true(overlay.visible)
	assert_false(minimap.visible)
	assert_true(button.visible)
	assert_false(get_tree().paused)
	_touch(other, true)
	_touch(other, false)
	assert_false(overlay.visible)
	assert_true(minimap.visible)


func test_a_first_finger_tap_and_a_mouse_click_each_toggle_the_map_once() -> void:
	_enter_dungeon(7)
	var button := hud.get_node("MapButton") as Button
	var overlay := hud.get_node("Overlay") as Control
	var at := button.get_global_rect().get_center()
	watch_signals(button)
	Fixture.finger(self, at, true)
	Fixture.finger(self, at, false)
	assert_true(overlay.visible)
	assert_signal_emit_count(button, "pressed", 1)
	Fixture.finger(self, at, true, true)
	Fixture.finger(self, at, false, true)
	assert_false(overlay.visible)
	assert_signal_emit_count(button, "pressed", 2)


func test_a_map_press_started_in_the_previous_level_does_not_open_the_new_map(mouse: Variant = use_parameters([false, true])) -> void:
	_enter_dungeon(7)
	var button := hud.get_node("MapButton") as Button
	var at := button.get_global_rect().get_center()
	watch_signals(button)
	Fixture.finger(self, at, true, mouse as bool)
	_enter_dungeon(19)
	Fixture.finger(self, at, false, mouse as bool)
	assert_signal_emit_count(button, "pressed", 0)
	assert_false((hud.get_node("Overlay") as Control).visible)


func test_a_swipe_or_canceled_touch_does_not_toggle_the_map() -> void:
	_enter_dungeon(7)
	var at := (hud.get_node("MapButton") as Button).get_global_rect().get_center()
	var overlay := hud.get_node("Overlay") as Control
	_touch(at, true)
	_touch(at, false, true)
	assert_false(overlay.visible)
	_touch(at, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = at + Vector2(40, 0)
	get_viewport().push_input(drag, true)
	_touch(at, false)
	assert_false(overlay.visible, "returning to the beginning of a swipe does not tap")
	Fixture.finger(self, at, true, true)
	Fixture.finger_moves(self, at + Vector2(40, 0), Vector2(40, 0), true)
	Fixture.finger(self, at, false, true)
	assert_false(overlay.visible, "returning to the start of a mouse drag does not click")


func test_opening_the_console_cancels_the_map_press(mouse: Variant = use_parameters([false, true])) -> void:
	_enter_dungeon(7)
	var button := hud.get_node("MapButton") as Button
	var at := button.get_global_rect().get_center()
	Fixture.finger(self, at, true, mouse as bool)
	Console._toggle_panel()
	Console._toggle_panel()
	Fixture.finger(self, at, false, mouse as bool)
	assert_false((hud.get_node("Overlay") as Control).visible)


func test_toggle_map_is_on_the_controllers_back_button_and_l3_is_free() -> void:
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_BACK
	back.pressed = true
	assert_true(InputMap.event_is_action(back, &"toggle_map"))
	var stick := InputEventJoypadButton.new()
	stick.button_index = JOY_BUTTON_LEFT_STICK
	stick.pressed = true
	assert_false(InputMap.event_is_action(stick, &"toggle_map"), "L3 is free")


## A Dungeon of `seed` in the tree, with the player on its Entrance and the map HUD given it.
func _enter_dungeon(seed: int) -> Dungeon:
	var dungeon: Dungeon = DungeonScene.instantiate()
	dungeon.seed = seed
	add_child_autofree(dungeon)
	player.global_position = (dungeon.get_node("Entrance") as Node3D).global_position
	hud.show_level(dungeon)
	return dungeon


# .scratch/performance/spec.md, rule 4: walking on only moves the drawing.
func test_the_map_is_drawn_anew_only_when_its_cells_change() -> void:
	_enter_dungeon(7)
	var lines: Node2D = hud.get_node("Minimap/Floor/Lines")
	await wait_process_frames(2)
	var drawn: Array[int] = [0]
	lines.draw.connect(func() -> void: drawn[0] += 1)
	var at := lines.position
	player.global_position += Vector3(0.1, 0.0, 0.0)
	await wait_process_frames(5)
	assert_ne(lines.position, at, "moved along")
	assert_eq(drawn[0], 0, "in the same cell")
	player.global_position += Vector3(1.0, 0.0, 0.0)
	await wait_process_frames(5)
	assert_eq(drawn[0], 1, "in the next cell, once")


func test_the_walls_fade_earlier_than_the_floor_so_the_floor_dissolves_last() -> void:
	var view: MapView = hud.get_node("Minimap")
	assert_lt(view.wall_fade.x, view.floor_fade.x, "walls start fading first")
	assert_lt(view.wall_fade.y, view.floor_fade.y, "and are gone first")
	assert_eq(view.floor_fade.y, 1.0, "the floor is gone at reach")


func _press_toggle_map() -> void:
	var press := InputEventAction.new()
	press.action = &"toggle_map"
	press.pressed = true
	hud._unhandled_input(press)


func test_the_map_button_is_hidden_in_the_sandbox_and_comes_back_in_a_dungeon() -> void:
	var button: Button = hud.get_node("MapButton")
	assert_false(button.is_visible_in_tree(), "the sandbox")
	_enter_dungeon(7)
	assert_true(button.is_visible_in_tree())
	hud.show_level(null)
	assert_false(button.is_visible_in_tree())


func test_toggle_map_and_the_map_button_switch_the_overlay_only_in_a_dungeon() -> void:
	var overlay: MapView = hud.get_node("Overlay")
	var minimap: MapView = hud.get_node("Minimap")
	var button: Button = hud.get_node("MapButton")
	_press_toggle_map()
	assert_false(overlay.is_visible_in_tree(), "nothing to show in the sandbox")
	_enter_dungeon(7)
	_press_toggle_map()
	assert_true(overlay.is_visible_in_tree(), "on")
	assert_false(minimap.visible, "the Minimap hides while it shows")
	assert_true(button.visible, "the folded control remains available")
	assert_true(button.button_pressed, "the Map button is latched")
	button.pressed.emit()
	assert_false(overlay.visible, "off")
	assert_true(minimap.visible)
	assert_false(button.button_pressed)


# Q12: drawn over play, under the HUD's buttons, see-through; it takes no input and doesn't pause.
func test_the_overlay_draws_over_play_under_the_map_button_and_takes_no_input() -> void:
	var overlay: MapView = hud.get_node("Overlay")
	assert_lt(overlay.get_index(), hud.get_node("MapButton").get_index(), "drawn under the Map button")
	assert_eq(overlay.z_index, 0, "and under the rest of the HUD, which comes after the map HUD")
	assert_eq(overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE, "taps go through to play")
	assert_lt(overlay.strength, 1.0, "see-through, so the fight shows under it")
	_enter_dungeon(7)
	_press_toggle_map()
	assert_false(get_tree().paused, "the game keeps running")


func test_the_overlay_is_off_after_a_new_level() -> void:
	_enter_dungeon(7)
	_press_toggle_map()
	_enter_dungeon(3)
	assert_false((hud.get_node("Overlay") as Control).visible)
	assert_true((hud.get_node("Minimap") as Control).visible)
	assert_false((hud.get_node("MapButton") as Button).button_pressed)


# Rule 6: nothing drawn across the Character, its own cell Explored or not, and no Enemy dot there.
func test_the_overlay_keeps_a_clear_zone_around_the_character() -> void:
	var dungeon := _enter_dungeon(7)
	var overlay: MapView = hud.get_node("Overlay")
	var zone := overlay.clear_zone
	assert_true(zone.has_point(Vector2.ZERO), "around the Character's feet, the map's centre")
	assert_true(zone.has_point(Vector2(0.0, -80.0)), "and up its Standee")
	_press_toggle_map()
	await wait_process_frames(2)
	for group: String in ["Floor", "Walls"]:
		var material := (overlay.get_node(group) as CanvasItem).material as ShaderMaterial
		var clear := material.get_shader_parameter(&"clear") as Vector4
		assert_eq(Vector2(clear.x, clear.y), overlay.size / 2.0 + zone.get_center(), "%s: the zone, on the map" % group)
		assert_eq(Vector2(clear.z, clear.w), zone.size / 2.0)
	var at := Vector2(player.global_position.x, player.global_position.z)
	assert_true(hud.explored.has(Vector2i(at.floor())), "the Character's own cell is Explored")
	assert_eq(overlay.floor_strength(at), 0.0, "but not drawn")
	var enemy := dungeon.enemies()[0]
	enemy.global_position = player.global_position + Vector3(0.5, 0.0, 0.0)
	assert_false(overlay.enemies_shown().has(enemy), "no dot in the clear zone")
	var minimap: MapView = hud.get_node("Minimap")
	assert_false(minimap.clear_zone.has_area(), "the Minimap has none")
	assert_eq(minimap.floor_strength(at), 1.0)


func test_the_overlay_draws_every_explored_cell_and_only_the_enemies_within_reach() -> void:
	var dungeon := _enter_dungeon(7)
	var map: MapView = hud.get_node("Overlay")
	assert_true(map.all_explored)
	assert_eq(map._cells().size(), hud.explored.size(), "every Explored cell")
	var at := Vector2(player.global_position.x, player.global_position.z)
	var beyond := 0
	for enemy in dungeon.enemies():
		var within := Vector2(enemy.global_position.x, enemy.global_position.z).distance_to(at) <= hud.reach
		assert_eq(map.enemies_in_reach().has(enemy), within, "Q14: Enemy at %s" % enemy.global_position)
		beyond += 0 if within else 1
	assert_gt(beyond, 0, "some Enemies are beyond reach")


# Q17: the room the Character is in, not the corridors that leave it, on both maps.
func test_the_current_cells_are_the_room_the_character_is_in_on_both_maps() -> void:
	var dungeon := _enter_dungeon(7)
	var here := Vector2i(floori(player.global_position.x), floori(player.global_position.z))
	var room := dungeon.layout.areas_at(here)[0]
	assert_true(dungeon.layout.rooms.has(room), "the Entrance is in a room")
	assert_eq(hud.current.size(), room.get_area())
	assert_true(hud.current.has(here))
	for view: MapView in [hud.get_node("Minimap"), hud.get_node("Overlay")]:
		assert_same(view.current, hud.current)


func test_in_a_corridor_the_current_cells_are_the_corridor() -> void:
	var layout := _enter_dungeon(7).layout
	var corridor := layout.corridors[0]
	player.global_position = Vector3(corridor.position.x + 0.5, 0.0, corridor.position.y + 0.5)
	hud._process(0.0)
	assert_eq(hud.current.size(), corridor.get_area())


func test_the_minimap_stays_upright() -> void:
	var minimap: Control = hud.get_node("Minimap")
	assert_eq(minimap.rotation, 0.0, "Q18: up on the map is up on the screen")


# A dot shows only on floor drawn at full strength: never on a wall cell, nor on the Minimap where
# the floor fades out, nor on the Map overlay off an Explored cell.
func test_an_enemy_dot_never_shows_off_the_drawn_floor() -> void:
	var dungeon := _enter_dungeon(7)
	var minimap: MapView = hud.get_node("Minimap")
	var map: MapView = hud.get_node("Overlay")
	var at := Vector2(player.global_position.x, player.global_position.z)
	var enemy := minimap.enemies_in_reach()[0]
	enemy.global_position = player.global_position + Vector3(1.0, 0.0, 0.0) # in the Entrance's room
	assert_true(minimap.enemies_shown().has(enemy), "on the floor near the Character")
	map.clear_zone = Rect2() # the overlay's clear zone hides a dot that near (test above)
	assert_true(map.enemies_shown().has(enemy), "on the floor near the Character")
	var wall: Vector2i = dungeon.layout.wall_cells.keys().filter(func(cell: Vector2i) -> bool:
			return Vector2(cell.x + 0.5, cell.y + 0.5).distance_to(at) < hud.reach / 2.0)[0]
	enemy.global_position = Vector3(wall.x + 0.5, 0.0, wall.y + 0.5)
	for view: MapView in [minimap, map]:
		assert_true(view.enemies_in_reach().has(enemy), "still within reach")
		assert_false(view.enemies_shown().has(enemy), "but in a wall cell")
	var room := minimap._current_area().grow(minimap.room_fade.y)
	var faded := Vector2.INF # a floor point near the end of reach, away from the room
	for degrees in range(0, 360, 5):
		var point := at + Vector2.from_angle(deg_to_rad(degrees)) * 0.9 * hud.reach
		if dungeon.layout.is_ground(Vector2i(point.floor())) and not room.has_point(point):
			faded = point
	assert_ne(faded, Vector2.INF, "seed 7's Entrance has floor near the end of reach")
	enemy.global_position = Vector3(faded.x, 0.0, faded.y)
	assert_true(minimap.enemies_in_reach().has(enemy), "within reach")
	assert_false(minimap.enemies_shown().has(enemy), "but where the Minimap's floor has faded out")
	var edge := Vector2.INF # the nearest point to the Character of a floor cell not Explored, within reach
	for cell: Vector2i in dungeon.layout.floor_cells:
		var nearest := at.clamp(Vector2(cell) + Vector2.ONE * 0.01, Vector2(cell) + Vector2.ONE * 0.99)
		if not hud.explored.has(cell) and nearest.distance_to(at) <= hud.reach:
			edge = nearest
	assert_ne(edge, Vector2.INF, "seed 7's Entrance has a cell within reach whose centre is beyond it")
	enemy.global_position = Vector3(edge.x, 0.0, edge.y)
	assert_true(map.enemies_in_reach().has(enemy), "within reach, its cell's centre just beyond it")
	assert_false(map.enemies_shown().has(enemy), "but not on an Explored cell of the Map overlay")


# Seed 7's room at (1, -25), 8 by 9: from its corner, its far side is within reach but in the fade.
func test_the_minimaps_fade_spares_the_room_the_character_is_in() -> void:
	_enter_dungeon(7)
	var minimap: MapView = hud.get_node("Minimap")
	player.global_position = Vector3(1.5, 0.0, -24.5)
	hud._process(0.0)
	var far := Vector2(8.5, -16.5)
	var at := Vector2(player.global_position.x, player.global_position.z)
	assert_gt(far.distance_to(at), minimap.floor_fade.x * hud.reach, "the room's far corner lies in the fade")
	assert_eq(minimap.floor_strength(far), 1.0, "yet its floor is drawn at full strength")
	await wait_process_frames(2) # a draw, for the Character's place
	for cell in minimap._cells():
		assert_true(hud.explored.has(cell) or hud.current.has(cell), "rule 5: %s is Explored, or the room" % cell)


# The Map overlay has no fade: every Explored floor cell at full strength, nothing else at all, but for
# its clear zone (test above).
func test_the_overlay_draws_every_explored_cell_alike_outside_its_clear_zone_and_nothing_unexplored() -> void:
	var dungeon := _enter_dungeon(7)
	var map: MapView = hud.get_node("Overlay")
	map.clear_zone = Rect2()
	_press_toggle_map()
	await wait_process_frames(2)
	for group: String in ["Floor", "Walls"]:
		var material := (map.get_node(group) as CanvasItem).material as ShaderMaterial
		assert_false(material.get_shader_parameter(&"radial") as bool, "%s: no fade on the Map overlay" % group)
	for cell: Vector2i in dungeon.layout.floor_cells:
		var strength := map.floor_strength(Vector2(cell.x + 0.5, cell.y + 0.5))
		assert_eq(strength, 1.0 if hud.explored.has(cell) else 0.0, "cell %s" % cell)
