extends GutTest
## The Level up, in the game scene: what it says, where its chip goes, and what waits for it.

const GameScene := preload("res://scenes/game.tscn")

var game: Node
var player: Player
var level_up: LevelUp


func before_each() -> void:
	game = GameScene.instantiate()
	add_child_autofree(game)
	player = game.get("player")
	level_up = game.get("level_up")
	level_up.set_process(false)


func _text(path: NodePath) -> String:
	return (level_up.get_node(path) as Label).text


func test_a_character_level_shows_its_number_and_the_point_it_gave() -> void:
	assert_false(level_up.is_showing())
	player.character_level.earn(5)
	assert_true(level_up.is_showing())
	level_up._process(0.0)
	level_up._process(LevelUp.FLIES - 0.1)
	assert_eq([_text(^"%Number"), _text(^"%Points")], ["2", "+1 skill point"])
	assert_true((level_up.get_node(^"%Chip") as Control).is_visible_in_tree())
	level_up._process(1.0)
	assert_false(level_up.is_showing(), "and is over by itself")


func test_character_levels_gained_together_count_as_one() -> void:
	player.character_level.earn(5 + 10 + 15)
	level_up._process(0.0)
	assert_eq([_text(^"%Number"), _text(^"%Points")], ["4", "+3 skill points"])


func test_one_gained_while_the_chip_waits_counts_in_and_one_while_it_flies_shows_after() -> void:
	player.character_level.earn(5)
	level_up._process(0.0)
	level_up._process(1.0)
	player.character_level.earn(10)
	level_up._process(0.1)
	assert_eq(_text(^"%Points"), "+2 skill points")
	level_up._process(LevelUp.FLIES)
	player.character_level.earn(15)
	level_up._process(0.01)
	assert_eq(_text(^"%Points"), "+2 skill points", "the chip is on its way")
	level_up._process(1.0)
	assert_true(level_up.is_showing())
	assert_eq([_text(^"%Number"), _text(^"%Points")], ["4", "+1 skill point"])


func test_the_chip_flies_to_the_points_badge() -> void:
	player.character_level.earn(5)
	await wait_process_frames(2)
	level_up._process(0.0)
	level_up._process(LevelUp.LANDS - 0.001)
	var chip: Control = level_up.get_node(^"%Chip")
	var hud: StatusHud = game.get("status_hud")
	assert_almost_eq(chip.position + chip.size / 2.0, hud.points_at(), Vector2.ONE * 4.0)
	level_up._process(0.01)
	assert_false(chip.visible)
	assert_gt((hud.get_node(^"%Points") as Control).scale.x, 1.0, "the badge jumps")


# With reduced motion the chip never flies, so nothing else shows it again.
func test_the_chip_is_back_as_the_next_level_up_starts() -> void:
	player.character_level.earn(5)
	level_up._process(0.0)
	level_up._process(LevelUp.LANDS)
	level_up._process(1.0)
	assert_false(level_up.is_showing())
	var chip: Control = level_up.get_node(^"%Chip")
	assert_false(chip.visible)
	player.character_level.earn(10)
	level_up._show_gained() # before any step of its way
	assert_true(chip.is_visible_in_tree())


func test_a_tip_waits_until_it_is_over() -> void:
	var tips: Tips = game.get("tips")
	tips.teaches = true
	tips._process(5.0)
	var plate: Control = tips.get("_plate")
	assert_true(plate.visible)
	player.character_level.earn(5)
	tips._process(0.1)
	assert_false(plate.visible)
