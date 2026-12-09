extends GutTest
## The map HUD (.scratch/minimap/spec.md): what becomes Explored, when it starts empty, the
## projection both maps share, and where the Minimap, the Map button and its hint show by the
## device in use (.scratch/ui-overhaul/spec.md, Q19 and Q41).

const HudScene := preload("res://ui/map_hud.tscn")
const PlayerScene := preload("res://characters/player/player.tscn")
const DungeonScene := preload("res://scenes/dungeon.tscn")

var hud: MapHud
var player: Player
var camera: Camera3D


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # after add_child, or _ready turns it back on
	camera = Camera3D.new()
	add_child_autofree(camera)
	camera.global_basis = Basis(Vector3.UP, PI / 4.0) * Basis(Vector3.RIGHT, -0.9)
	hud = HudScene.instantiate()
	hud.player = player
	hud.camera = camera
	add_child_autofree(hud)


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


func test_walking_into_a_new_cell_explores_more() -> void:
	_enter_dungeon(7)
	var before := hud.explored.size()
	player.global_position += Vector3(10, 0, 0)
	hud._process(0.0)
	assert_ne(hud.explored.size(), before, "cells near the new place became Explored")
	assert_gte(hud.explored.size(), before - 1, "and the old ones stay")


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
	var axes := view.ground_axes()
	var up := view.to_map(-axes[1] * 3.0)
	assert_almost_eq(up.x, 0.0, 0.001)
	assert_lt(up.y, 0.0, "above the centre")
	assert_almost_eq(up.y, -3.0 * 8.8 * MapView.SQUASH, 0.001, "squashed to 0.6")
	var right := view.to_map(axes[0] * 3.0)
	assert_almost_eq(right.y, 0.0, 0.001)
	assert_almost_eq(right.x, 3.0 * 8.8, 0.001, "to the right, not squashed")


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


func test_on_touch_the_minimap_box_sits_on_the_top_margin_and_runs_under_the_map_button() -> void:
	var view: Control = hud.get_node("Minimap")
	var button: Button = hud.get_node("MapButton")
	var inside := SafeArea.within_margin(hud)
	assert_eq(view.size, Vector2(274, 172))
	assert_eq(view.position.y, inside.position.y, "its top on the safe-area margin")
	assert_eq(view.position.x + view.size.x, button.position.x + MapHud.UNDER_BUTTON)
	assert_eq(button.position.x + button.size.x, inside.end.x, "the button on the right margin")
	assert_eq(button.position.y, inside.position.y)


func test_on_a_controller_the_minimap_moves_into_the_corner_with_the_hint_on_its_lower_right() -> void:
	_enter_dungeon(7)
	hud.show_device(InputDevice.Device.CONTROLLER)
	var view: Control = hud.get_node("Minimap")
	var hint: Control = hud.get_node("MapHint")
	var inside := SafeArea.within_margin(hud)
	assert_eq(view.position, Vector2(inside.end.x - view.size.x, inside.position.y), "its right side on the margin")
	await wait_process_frames(1) # the hint's size is known once its row is laid out
	assert_gt(hint.size.x, 0.0)
	assert_eq(hint.get_rect().end, view.get_rect().end, "the hint's lower right on the box's")
	hud.show_device(InputDevice.Device.TOUCH)
	assert_eq(view.position.x + view.size.x, (hud.get_node("MapButton") as Control).position.x + MapHud.UNDER_BUTTON, "back beside the button")


func test_the_map_button_shows_on_touch_and_the_back_map_hint_on_a_controller() -> void:
	_enter_dungeon(7)
	var button: Button = hud.get_node("MapButton")
	var hint: Control = hud.get_node("MapHint")
	assert_true(button.is_visible_in_tree(), "touch is in use from the start, before any touch")
	assert_false(hint.is_visible_in_tree())
	hud.show_device(InputDevice.Device.CONTROLLER)
	assert_false(button.is_visible_in_tree())
	assert_true(hint.is_visible_in_tree())
	assert_eq((hint.get_node("Badge") as ButtonBadge).action, &"toggle_map", "its button read from the input map")
	hud.show_device(InputDevice.Device.TOUCH)
	assert_true(button.is_visible_in_tree())
	assert_false(hint.is_visible_in_tree())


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


func test_the_walls_fade_earlier_than_the_floor_so_the_floor_dissolves_last() -> void:
	var view: MapView = hud.get_node("Minimap")
	assert_lt(view.wall_fade.x, view.floor_fade.x, "walls start fading first")
	assert_lt(view.wall_fade.y, view.floor_fade.y, "and are gone first")
	assert_eq(view.floor_fade.y, 1.0, "the floor is gone at reach")


func test_toggle_map_turns_the_overlay_on_and_off_and_the_minimap_hides_while_it_shows() -> void:
	_enter_dungeon(7)
	var overlay: MapView = hud.get_node("Overlay")
	var minimap: MapView = hud.get_node("Minimap")
	assert_false(overlay.visible, "off at first")
	assert_true(minimap.visible)
	_press_toggle_map()
	assert_true(overlay.visible)
	assert_false(minimap.visible)
	_press_toggle_map()
	assert_false(overlay.visible)
	assert_true(minimap.visible)


# The pause menu's Map tile opens the overlay, and never closes one already open.
func test_show_map_opens_the_overlay_and_leaves_it_open() -> void:
	_enter_dungeon(7)
	var overlay: MapView = hud.get_node("Overlay")
	hud.show_map()
	assert_true(overlay.visible)
	assert_false((hud.get_node("Minimap") as MapView).visible)
	hud.show_map()
	assert_true(overlay.visible, "still open")


func test_the_fog_is_built_only_while_the_overlay_shows_and_is_current_when_it_turns_on() -> void:
	_enter_dungeon(7)
	var overlay: MapView = hud.get_node("Overlay")
	player.global_position += Vector3(10, 0, 0)
	hud._process(0.0)
	var stale: ImageTexture = overlay._fog
	_press_toggle_map()
	assert_ne(overlay._fog, stale, "turning the overlay on rebuilds the fade for the cells walked meanwhile")


func test_the_overlay_is_off_after_a_new_level_and_toggle_map_does_nothing_outside_a_dungeon() -> void:
	var overlay: MapView = hud.get_node("Overlay")
	_enter_dungeon(7)
	_press_toggle_map()
	hud.show_level(_enter_dungeon(8))
	assert_false(overlay.visible, "a new Dungeon starts with it off")
	hud.show_level(null)
	_press_toggle_map()
	assert_false(overlay.visible, "nothing to show in the sandbox")


func test_the_overlay_draws_the_explored_cells_and_the_strong_ones_are_the_room_and_its_corridors() -> void:
	var dungeon := _enter_dungeon(7)
	var overlay: MapView = hud.get_node("Overlay")
	assert_true(overlay.all_explored)
	assert_eq(overlay._cells().size(), hud.explored.size(), "every Explored cell")
	var here := Vector2i(floori(player.global_position.x), floori(player.global_position.z))
	var areas := dungeon.layout.areas_at(here)
	assert_true(areas[0].has_point(here), "the room the Character is in comes first")
	assert_gt(areas.size(), 1, "with the corridors that leave it")
	assert_true(overlay.strong.has(here))
	var area_cells := 0
	for area in areas:
		area_cells += area.get_area()
	assert_eq(overlay.strong.size(), area_cells)


func test_the_exits_are_floor_cells_not_explored_beside_explored_ground_and_never_walls() -> void:
	var dungeon := _enter_dungeon(7)
	var overlay: MapView = hud.get_node("Overlay")
	var exits := overlay.exits()
	assert_gt(exits.size(), 0, "the reach ends inside the Dungeon")
	for exit in exits:
		assert_true(dungeon.layout.floor_cells.has(exit), "%s is ground" % exit)
		assert_false(hud.explored.has(exit), "%s is not Explored" % exit)
		var beside := DungeonLayout.SIDES.any(func(side: Vector2i) -> bool: return hud.explored.has(exit + side) and dungeon.layout.floor_cells.has(exit + side))
		assert_true(beside, "%s touches Explored ground" % exit)
	_press_toggle_map()
	assert_true(overlay._fog != null, "and the fade is built from them, when the overlay turns on")


func test_the_overlay_is_set_with_a_clear_zone_and_the_minimap_without() -> void:
	var overlay: MapView = hud.get_node("Overlay")
	var minimap: MapView = hud.get_node("Minimap")
	assert_gt(overlay.clear_zone.size.x, 0.0)
	assert_eq(minimap.clear_zone, Rect2())


func test_in_a_corridor_the_strong_cells_are_it_and_the_rooms_it_joins() -> void:
	var layout := _enter_dungeon(7).layout
	var corridor := layout.corridors[0]
	var areas := layout.areas_at(corridor.position)
	assert_eq(areas[0], corridor)
	assert_eq(areas.size(), 3, "the corridor and two rooms")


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


# Headless Godot takes no touch into a TouchScreenButton, so the test presses it with its signal.
func test_the_map_button_turns_the_overlay_on_and_off_and_latches() -> void:
	_enter_dungeon(7)
	var button: Button = hud.get_node("MapButton")
	var sticker: Sticker = button.get_node("Sticker")
	var overlay: MapView = hud.get_node("Overlay")
	var touch: TouchScreenButton = button.get_node("Touch")
	touch.pressed.emit()
	assert_true(overlay.visible, "on")
	assert_eq(sticker.face, &"well", "latched")
	touch.pressed.emit()
	assert_false(overlay.visible, "off")
	assert_eq(sticker.face, &"indigo")
	touch.pressed.emit()
	hud.show_level(_enter_dungeon(8))
	assert_eq(sticker.face, &"indigo", "a new Dungeon starts unlatched")
