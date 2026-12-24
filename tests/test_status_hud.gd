extends GutTest
## The HUD's status group (.scratch/ui-overhaul/spec.md, "HUD by touch"): the player's Health as a
## number and a fill, always shown, with the lost chunk and the blink; the Experience bar's pips
## and count; and the Level badge's Character level.

const Fixture := preload("res://tests/fixture.gd")
const HudScene := preload("res://ui/status_hud.tscn")

var hud: StatusHud
var player: Player


func before_each() -> void:
	player = Fixture.player(self)
	hud = HudScene.instantiate()
	hud.player = player
	add_child_autofree(hud)


func _text(node: String) -> String:
	return (hud.get_node("%" + node) as Label).text


func test_the_points_badge_shows_the_points_left_as_a_character_level_gives_them() -> void:
	var badge := hud.get_node("%Points") as Control
	assert_false(badge.visible, "none yet")
	player.character_level.earn(15) # Character level 3
	assert_true(badge.visible)
	assert_eq((badge.get_node("Margin/Text") as Label).text, "2")
	player.character_level.earn(1000) # two digits in both
	var level := hud.get_node("%LevelNumber") as Label
	assert_eq([level.text.length(), (badge.get_node("Margin/Text") as Label).text.length()], [2, 2])
	await wait_process_frames(1) # the badge grows to its text
	# Digits end at the baseline: the label's own rect also holds the room under it.
	var font := level.get_theme_font(&"font")
	var font_size := level.get_theme_font_size(&"font_size")
	var line_top := level.global_position.y + (level.size.y - font.get_height(font_size)) / 2.0
	assert_gte(badge.global_position.y, line_top + font.get_ascent(font_size), "under the Character level's digits")
	var plate := hud.get_node("%ExperiencePlate") as Control
	assert_false(badge.get_global_rect().intersects(plate.get_global_rect()), "and of the Experience bar")
	player.build.points = 0
	assert_false(badge.visible, "all spent")


func test_health_shows_at_full_too() -> void:
	assert_true(hud.is_visible_in_tree())
	assert_eq(_text("HealthNumber"), "100")
	assert_eq(hud.fraction, 1.0)
	assert_false(hud._health.get_rect().intersects(hud._health_number.get_rect()), "the whole fill stays clear")


func test_the_health_number_is_rounded_up_so_a_living_character_never_reads_0() -> void:
	player.health.damage(30.5)
	assert_eq(_text("HealthNumber"), "70")
	player.health.damage(69.25)
	assert_eq(_text("HealthNumber"), "1", "0.25 left")
	player.health.damage(1.0)
	assert_eq(_text("HealthNumber"), "0", "dead")


func test_the_lost_chunk_shows_for_a_moment_then_drops() -> void:
	player.health.damage(30.0)
	assert_almost_eq(hud.fraction, 0.7, 0.001)
	assert_eq(hud.lost, 1.0, "the chunk shows the Health before the hit")
	hud._process(HealthBar.LOST_TIME / 2.0)
	player.health.damage(10.0)
	assert_eq(hud.lost, 1.0, "a second hit keeps the chunk from before the first")
	hud._process(HealthBar.LOST_TIME / 2.0 + 0.01)
	assert_eq(hud.lost, 1.0, "and starts its moment again")
	hud._process(HealthBar.LOST_TIME / 2.0)
	assert_almost_eq(hud.lost, 0.6, 0.001, "then it drops")


func test_healing_shows_no_lost_chunk() -> void:
	player.health.damage(50.0)
	player.health.heal(20.0)
	assert_almost_eq(hud.lost, hud.fraction, 0.001)


func test_the_fill_blinks_twice_a_second_under_a_quarter() -> void:
	player.health.damage(50.0)
	for step in 4:
		assert_true(hud.is_fill_shown(), "at half Health, always")
		hud._process(0.25)
	player.health.damage(30.0)
	var shown: Array[bool] = []
	for step in 4:
		shown.append(hud.is_fill_shown())
		hud._process(0.25)
	assert_eq(shown.count(true), 2, "on half the time")
	assert_eq(shown.count(false), 2, "and off the other half")


func test_the_experience_bar_shows_the_count_and_a_pip_for_each_whole_fifth() -> void:
	assert_eq(_text("ExperienceCount"), "0 / 5")
	assert_eq(hud.pips, 0)
	player.character_level.earn(3)
	assert_eq(_text("ExperienceCount"), "3 / 5")
	assert_eq(hud.pips, 3)
	player.character_level.earn(5) # Character level 2, which needs 10; 3 toward it
	assert_eq(_text("ExperienceCount"), "3 / 10")
	assert_eq(hud.pips, 1, "1.5 fifths: only whole ones fill")


func test_the_level_badge_shows_the_character_level() -> void:
	assert_eq(_text("LevelNumber"), "1")
	player.character_level.earn(5)
	assert_eq(_text("LevelNumber"), "2")


func test_the_status_group_starts_at_the_pause_buttons_corner() -> void:
	var group: Control = hud.get_node("Group")
	assert_eq(group.position, SafeArea.within_margin(hud).position)
