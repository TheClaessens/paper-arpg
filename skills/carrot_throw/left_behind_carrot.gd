class_name LeftBehindCarrot
extends Area3D
## A left-behind carrot (see GLOSSARY.md): what a thrown carrot leaves near the Enemy it hit, with
## Carrot Throw's Node for it. Its scene's mask sees only the player's body, so the player's Character
## walking over it picks it up: it heals a little, and is gone. Otherwise it lies `lasts` seconds. It
## lies beside the player's Character (see Trigger.leave_all()), so a Level change frees it.

## Placeholder: how much Health picking it up heals.
@export var heals := 5.0
## Placeholder: how long it lies there, in seconds.
@export var lasts := 10.0
## How long before it is gone it starts to fade, in seconds. It can still be picked up.
@export var fades := 2.0

@onready var _look: Sprite3D = $Look


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var fade := create_tween() # stops with the game, as the node does
	fade.tween_interval(maxf(0.0, lasts - fades))
	fade.tween_property(_look, ^"modulate:a", 0.0, minf(fades, lasts))
	fade.tween_callback(queue_free)


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player == null or is_queued_for_deletion():
		return
	player.health.heal(heals) # at full Health it is used up all the same
	queue_free()
