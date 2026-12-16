extends GutTest
## A Skill's tree (.scratch/skill-tree-nodes/spec.md, rules 1 to 9, 14, 15 and 17), on Fireball's
## test tree (rule 29): a Node takes points up to its highest Rank, each point adds what is written
## for it, a Connection asks points of the Node it comes from, paths don't exclude each other, an
## empty Socket counts as invested, and taking back clears what is no longer open, all the way
## down. The Build's wording of each refusal is test_build.gd's.

# Assertions compare Variant values.
@warning_ignore_start("unsafe_call_argument")

const Fixture := preload("res://tests/fixture.gd")
const PIERCE := preload("res://skills/modifiers/pierce.tres")
const SPELL_COOLDOWN := preload("res://skills/modifiers/spell_cooldown.tres")

var player: Player
var fireball: Skill


func before_each() -> void:
	player = Fixture.player(self)
	fireball = player.get_node("Skills/Fireball")


func _node(title: String) -> TreeNode:
	return Fixture.node_titled(fireball, title)


## Grants Fireball a point for each of `titles` and invests it there, in order, asserting each.
func _invest(titles: Array[String]) -> void:
	fireball.points += titles.size()
	for title in titles:
		assert_true(fireball.invest(_node(title)), "invest in %s" % title)


func test_the_test_tree_has_18_nodes_three_of_them_sockets() -> void:
	var sockets := fireball.tree_nodes().filter(func(node: TreeNode) -> bool: return node.is_socket)
	assert_eq([fireball.tree_nodes().size(), sockets.size()], [18, 3], "with Fireball itself, the board's 19")


func test_every_other_skill_is_bare() -> void:
	for skill in player.skills:
		if skill != fireball:
			assert_eq(skill.tree_nodes(), [] as Array[TreeNode], skill.title)


func test_a_node_takes_points_up_to_its_highest_rank_each_adding_its_own_amount() -> void:
	var range := func() -> float: return fireball.number(Skill.RANGE, [])
	assert_eq(range.call(), 10.0)
	var steps: Array[float] = []
	for point in 5:
		_invest(["Longer reach"])
		steps.append(range.call())
	assert_eq(steps, [11.0, 12.0, 13.0, 14.0, 16.0] as Array[float], "the fifth point adds 2, not 1")
	fireball.points = 1
	assert_false(fireball.invest(_node("Longer reach")), "no sixth point")
	assert_eq(fireball.points, 1, "and none spent")


func test_a_connection_asks_its_points_of_the_node_it_comes_from() -> void:
	_invest(["Longer reach", "Quick ember"])
	assert_false(fireball.is_open(_node("Lance of fire")), "Quick ember needs 2")
	_invest(["Quick ember"])
	assert_true(fireball.is_open(_node("Lance of fire")))
	assert_true(fireball.is_open(_node("Piercing flame")), "a Connection from the Skill is always met")


func test_paths_dont_exclude_each_other() -> void:
	_invest(["Piercing flame", "Searing line", "Longer reach", "Quick ember", "Wider flare"])
	for title: String in ["Piercing flame", "Searing line", "Longer reach", "Quick ember", "Wider flare"]:
		assert_eq(fireball.rank(_node(title)), 1, title)


func test_an_empty_socket_counts_as_invested_for_the_connections_out_of_it() -> void:
	_invest(["Wider flare", "Wider flare"])
	var socket: TreeNode = fireball.tree_nodes()[16] # the Socket after 2 points in Wider flare
	assert_true(socket.is_socket)
	fireball.points += 1
	assert_true(fireball.invest(socket))
	assert_false(socket in fireball.socketed, "it holds nothing")
	_invest(["Ash trail"])


func test_a_socket_holds_a_support_that_changes_its_skill_wherever_it_sits() -> void:
	_invest(["Wider flare", "Wider flare"])
	var socket: TreeNode = fireball.tree_nodes()[16]
	fireball.points += 1
	fireball.invest(socket)
	assert_null(fireball.socket(socket, PIERCE))
	assert_has(fireball.snapshot([]).tags, SkillTag.PIERCE)


func test_the_points_held_add_their_modifiers_and_synergies() -> void:
	_invest(["Piercing flame"])
	assert_eq(fireball.held_effects(false), [PIERCE] as Array[Modifier])
	assert_has(fireball.snapshot([]).tags, SkillTag.PIERCE)
	assert_eq(fireball.synergies(), [] as Array[Modifier])
	fireball.ranks[_node("Fire nova")] = 1 # set straight: the Nodes before it don't matter here
	assert_eq(fireball.synergies(), [SPELL_COOLDOWN] as Array[Modifier])
	player.skill_bar.set_skill(1, null) # it starts in Slot 2
	assert_does_not_have(player.activation_modifiers(), SPELL_COOLDOWN, "not while it sits in no slot")
	player.skill_bar.set_skill(1, fireball)
	assert_has(player.activation_modifiers(), SPELL_COOLDOWN, "slotted, its Synergy is the Character's")
	player.skill_bar.set_skill(1, null)
	assert_does_not_have(player.activation_modifiers(), SPELL_COOLDOWN, "and not once unslotted")


func test_taking_back_removes_one_point_and_clears_what_is_cut_off_all_the_way_down() -> void:
	_invest(["Longer reach", "Longer reach", "Quick ember", "Support socket", "Split flame", "Far blaze"])
	var cleared: Array[TreeNode] = []
	assert_eq(fireball.take_back(_node("Longer reach"), cleared), [] as Array[Modifier])
	assert_eq(cleared, [fireball.tree_nodes()[1], _node("Split flame"), _node("Far blaze")] as Array[TreeNode])
	assert_eq(fireball.rank(_node("Longer reach")), 1, "one point per take back (edge case 8)")
	assert_eq(fireball.rank(_node("Quick ember")), 1, "still open: it needs 1")
	assert_eq(fireball.points, 4, "every point cleared came back")


func test_taking_back_a_sockets_point_sends_its_support_back() -> void:
	_invest(["Longer reach", "Longer reach", "Support socket"])
	var socket: TreeNode = fireball.tree_nodes()[1]
	fireball.socket(socket, PIERCE)
	assert_eq(fireball.take_back(socket), [PIERCE] as Array[Modifier])
	assert_eq(fireball.socketed, {} as Dictionary[TreeNode, Modifier])


func test_swapping_or_removing_a_support_leaves_the_point_and_the_path_past_it() -> void:
	_invest(["Longer reach", "Longer reach", "Support socket", "Split flame"])
	var socket: TreeNode = fireball.tree_nodes()[1]
	fireball.socket(socket, PIERCE)
	assert_eq(fireball.socket(socket, SPELL_COOLDOWN), PIERCE, "swapped")
	assert_eq(fireball.unsocket(socket), SPELL_COOLDOWN, "removed")
	assert_eq([fireball.rank(socket), fireball.rank(_node("Split flame"))], [1, 1])
