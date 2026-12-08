class_name Drop
extends Area3D
## A Drop (see GLOSSARY.md): a Support lying on the ground. Its scene's mask sees only the player's
## body, so the player's Character walking over it picks it up: a copy goes into the Collection
## and the Drop is gone. It lies in its Level and goes with it.

## The Support it holds. Set before it enters the tree.
var support: Modifier


func _ready() -> void:
	($Title as Label3D).text = support.title
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player == null:
		return
	player.supports.append(support) # one more copy; allowed inside a Dungeon too
	queue_free()
