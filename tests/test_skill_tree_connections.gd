extends GutTest
## The rules the Skill tree tab asks of a tree (.scratch/skill-tree-authoring/spec.md): which
## Connections it refuses (edge case 3: from a Node to itself, a second between the same two, one
## that would make a loop), and which Connections go with deleted Nodes.

var tree: SkillTree
var first: TreeNode # from the Skill
var second: TreeNode # from first
var third: TreeNode # from second


func before_each() -> void:
	first = _node_from(null)
	second = _node_from(first)
	third = _node_from(second)
	tree = SkillTree.new([first, second, third])


func test_a_new_connection_down_the_tree_or_across_is_allowed() -> void:
	assert_eq(tree.refusal(first, third), "", "a second way in")
	assert_eq(tree.refusal(null, third), "", "straight from the Skill")


func test_a_node_cant_connect_to_itself() -> void:
	assert_eq(tree.refusal(second, second), "A Node can't connect to itself")


func test_two_nodes_connect_once() -> void:
	assert_eq(tree.refusal(first, second), "These two are connected already")
	assert_eq(tree.refusal(null, first), "These two are connected already", "the Skill too")


func test_a_connection_that_makes_a_loop_is_refused() -> void:
	third.title = "Ember"
	assert_eq(tree.refusal(third, first), "That would make a loop: Node 1 already leads to Ember")


func test_a_node_leads_to_the_nodes_past_it_and_the_skill_to_all() -> void:
	assert_eq(tree.led_to(second), [second, third] as Array[TreeNode])
	assert_eq(tree.led_to(null), [null, first, second, third] as Array[TreeNode])


func test_deleting_a_node_takes_its_connections_out_and_keeps_the_rest() -> void:
	third.connections.append(_node_from(null).connections[0]) # a second way in, from the Skill
	var gone: Array[TreeNode] = [second]
	assert_eq(SkillTree.without(third.connections, gone).size(), 1)
	assert_null(SkillTree.without(third.connections, gone)[0].from, "the one from the Skill stays")
	var skill_gone: Array[TreeNode] = [null]
	assert_eq(SkillTree.without(first.connections, skill_gone), [] as Array[Connection], "null is the Skill")


func _node_from(from: TreeNode) -> TreeNode:
	var node := TreeNode.new()
	var connection := Connection.new()
	connection.from = from
	node.connections = [connection]
	return node
