class_name SkillTree
extends Resource
## A Skill tree (see GLOSSARY.md) in a file of its own, set on its Skill's `tree` and drawn in the
## editor's Skill tree tab (.scratch/skill-tree-authoring/spec.md). It holds the Nodes, each with its
## Connections in; the rules over them are the Skill's (see Skill.invest()).

## Its Nodes. The Console numbers them in this order, and their effects stack in it.
@export var nodes: Array[TreeNode] = []


func _init(with: Array[TreeNode] = []) -> void:
	nodes = with
