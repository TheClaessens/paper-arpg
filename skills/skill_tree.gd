@tool # so the Skill tree tab can ask refusal() in the editor, where a plain script's resource is a stand-in
class_name SkillTree
extends Resource
## A Skill tree (see GLOSSARY.md) in a file of its own, set on its Skill's `tree` and drawn in the
## editor's Skill tree tab (.scratch/skill-tree-authoring/spec.md). It holds the Nodes, each with its
## Connections in; the rules over them are the Skill's (see Skill.invest()).

## Its Nodes. The Console numbers them in this order, and their effects stack in it.
@export var nodes: Array[TreeNode] = []


func _init(with: Array[TreeNode] = []) -> void:
	nodes = with


## Why a Connection from `from` (null: the Skill itself) into `into` can't be added, or "" when it
## can (.scratch/skill-tree-authoring/spec.md, edge case 3): not from a Node to itself, not twice
## between the same two, and not where `into` already leads to `from`, which would make a loop.
func refusal(from: TreeNode, into: TreeNode) -> String:
	if from == into:
		return "A Node can't connect to itself"
	for connection in into.connections:
		if connection and connection.from == from:
			return "These two are connected already"
	if from and from in led_to(into):
		return "That would make a loop: %s already leads to %s" % [_named(into), _named(from)]
	return ""


## `start` and every Node a path of Connections leads to from it. From null, the Skill itself:
## every Node that can ever be reached, with null first.
func led_to(start: TreeNode) -> Array[TreeNode]:
	var reached: Array[TreeNode] = [start]
	var index := 0
	while index < reached.size():
		for node in nodes:
			if node and node not in reached:
				for connection in node.connections:
					if connection and connection.from == reached[index]:
						reached.append(node)
						break
		index += 1
	return reached


## `connections` less those from a Node in `gone` (null in it: the Skill). The Skill tree tab
## deletes Nodes with it, their Connections out going with them.
static func without(connections: Array[Connection], gone: Array[TreeNode]) -> Array[Connection]:
	var kept: Array[Connection] = []
	for connection in connections:
		if connection == null or connection.from not in gone:
			kept.append(connection)
	return kept


func _named(node: TreeNode) -> String:
	return node.title if node.title else "Node %d" % (nodes.find(node) + 1)
