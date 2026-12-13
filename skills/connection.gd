class_name Connection
extends Resource
## A Connection of a Skill tree (see GLOSSARY.md): the line into a Node (it sits in that Node's
## `connections`) from the Skill itself or from another Node, and how many points that Node must
## hold for the Connection to be met.

## The Node it comes from, or null for the Skill itself, which always meets it.
@export var from: TreeNode
## How many points `from` must hold. A Socket holds 1 once invested, Support or not.
@export_range(1, 20, 1, "or_greater") var points := 1
