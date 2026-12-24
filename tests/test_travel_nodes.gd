extends GutTest
## Tests the Travel nodes of Carrot Throw and Burrow (.scratch/carrotmancer/travel-nodes.md): what each
## point adds, that either of two side by side opens the next big Node, and how the Skill page draws them.

const Fixture := preload("res://tests/fixture.gd")
const ButtonScene := preload("res://ui/skill_node_button.tscn")

var player: Player
var carrot_throw: Skill
var burrow: Skill


func before_each() -> void:
	player = Fixture.player(self)
	carrot_throw = player.get_node("Skills/CarrotThrow")
	burrow = player.get_node("Skills/Burrow")


func test_each_point_changes_its_one_number() -> void:
	for row: Array in [
		[carrot_throw, "Leftover carrot", "Nimble paws", Skill.COOLDOWN, 1.5 * 1.45, 1.5 * 1.4],
		[carrot_throw, "Leftover carrot", "Heavy carrots", Skill.DAMAGE, 15.0 * 1.08, 15.0 * 1.16],
		[carrot_throw, "Sharper carrots", "Long arm", Skill.RANGE, 8.0 * 1.08, 8.0 * 1.16],
		[carrot_throw, "Sharper carrots", "Fast carrots", Projectile.PROJECTILE_SPEED, 12.0 * 1.1, 12.0 * 1.2],
		[burrow, "", "Quick paws", Skill.COOLDOWN, 4.0 * 0.95, 4.0 * 0.9],
		[burrow, "", "Long tunnel", Skill.RANGE, 6.0 * 1.08, 6.0 * 1.16],
	]:
		var skill: Skill = row[0]
		var title: String = row[2]
		var number: StringName = row[3]
		skill.ranks.clear()
		if row[1]:
			assert_true(Fixture.take(skill, row[1] as String))
		for point in 2:
			assert_true(Fixture.take(skill, title), title)
			assert_almost_eq(skill.number(number, []), row[4 + point] as float, 0.001, "%s, point %d" % [title, point + 1])
		assert_false(Fixture.take(skill, title), "%s is full" % title)


func test_either_of_two_side_by_side_opens_the_next_and_keeps_it_open() -> void:
	for row: Array in [["Leftover carrot", "Nimble paws", "Heavy carrots", "Super carrots"], ["Sharper carrots", "Long arm", "Fast carrots", "Skewer"]]:
		var nodes: Array[TreeNode] = []
		for title: String in row:
			nodes.append(Fixture.node_titled(carrot_throw, title))
		assert_true(carrot_throw.invest(nodes[0]))
		assert_false(carrot_throw.is_open(nodes[3]), "%s needs a Travel node" % row[3])
		assert_true(carrot_throw.invest(nodes[2]))
		assert_true(carrot_throw.invest(nodes[3]), "through %s" % row[2])
		assert_true(carrot_throw.invest(nodes[1]))
		carrot_throw.take_back(nodes[2])
		assert_eq(carrot_throw.rank(nodes[3]), 1, "%s still leads there" % row[1])
		carrot_throw.take_back(nodes[1])
		assert_eq(carrot_throw.rank(nodes[3]), 0, "no way there is left")


func test_the_skill_page_draws_one_smaller_with_its_bonus_under_it() -> void:
	var shown: Array[SkillNodeButton] = []
	for title: String in ["Nimble paws", "Leftover carrot"]:
		var button: SkillNodeButton = ButtonScene.instantiate()
		add_child_autofree(button)
		button.show_node(carrot_throw, Fixture.node_titled(carrot_throw, title))
		shown.append(button)
	assert_lt(shown[0].size.x, shown[1].size.x)
	var reach := shown[0].get_theme_constant(&"touch_target", &"Sticker") / 2.0 - 1.0
	assert_true(shown[0]._has_point(shown[0].size / 2.0 + Vector2(reach, 0.0)), "a press counts across the touch target")
	assert_eq((shown[0].get_node("Title") as Label).text, "5% reduced Cooldown")
	assert_eq((shown[1].get_node("Title") as Label).text, "Leftover carrot")
	var icon: Control = shown[0].get_node("Icon")
	var placed := icon.position
	shown[0].show_node(carrot_throw, shown[0].node)
	assert_eq(icon.position, placed, "shown again, its icon stays where it is")
