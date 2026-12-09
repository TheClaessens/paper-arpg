class_name Drop
extends Area3D
## A Drop (see GLOSSARY.md): a Support lying on the ground. Its scene's mask sees only the player's
## body, so the player's Character walking over it picks it up: a copy goes into the Collection
## and the Drop is gone. It lies in its Level and goes with it.
## It looks like a Sticker: a white token over a Hatched ellipse, under its Support's title on a
## Well pill (.scratch/ui-overhaul/spec.md, "In the world"). These are Controls on its `Look`, a
## CanvasLayer drawn on the window rather than in the world's viewport, which the pixelated view
## renders blocky; each frame they move to where the Drop's spot on the ground shows.

## The Support it holds. Set before it enters the tree.
var support: Modifier

@onready var _place: Control = $Look/Place


func _enter_tree() -> void:
	# Before `Look` enters the tree: set later, Godot 4.7 detaches it from the wrong viewport.
	($Look as CanvasLayer).custom_viewport = get_tree().root


func _ready() -> void:
	($Look/Place/Title/Row/Text as Label).text = support.title
	_follow()
	body_entered.connect(_on_body_entered)


func _process(_delta: float) -> void:
	_follow()


## Puts the look where the Drop's origin shows on the window: from the world's camera to its
## viewport, through the pixelated view's scaling, onto the window's canvas.
func _follow() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var on_screen := get_viewport().get_screen_transform() * camera.unproject_position(global_position)
	_place.position = get_tree().root.get_screen_transform().affine_inverse() * on_screen


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player == null:
		return
	player.supports.append(support) # one more copy; allowed inside a Dungeon too
	queue_free()
