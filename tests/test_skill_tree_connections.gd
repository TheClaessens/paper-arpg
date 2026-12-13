extends GutTest
## Which Connections the Skill tree tab refuses (.scratch/skill-tree-authoring/spec.md, edge case
## 3): one from a Node to itself, a second between the same two, and one that would make a loop.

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


func _node_from(from: TreeNode) -> TreeNode:
	var node := TreeNode.new()
	var connection := Connection.new()
	connection.from = from
	node.connections = [connection]
	return node
