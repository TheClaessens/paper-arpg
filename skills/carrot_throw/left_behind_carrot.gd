class_name LeftBehindCarrot
extends Area3D
## A left-behind carrot (see GLOSSARY.md): what a thrown carrot leaves behind the Enemy it hit, what
## grows on a Patch and what stays of a Rain, each with its Skill's Node for it. Its scene's mask sees
## only the player's body, so the player's Character walking over it picks it up (see
## Player.pick_up_carrot()): a few of its leaves flutter up, and it is gone. Burrow and a Patch, each with
## its Node for it, set it off instead (see go_off()): it bursts, and so does every other one its Burst
## reaches. Otherwise it lies `lasts` seconds. It lies beside the player's Character, so a Level change
## frees it.

## The group every one in the world is in.
const GROUP := &"left_behind_carrots"
## How long after a carrot bursts the ones its Burst reaches do, in seconds: a chain to see, one by one.
const CHAIN_TIME := 0.15

## Placeholder: how much Health picking it up heals.
@export var heals := 5.0
## Placeholder: how long it lies there, in seconds.
@export var lasts := 10.0
## How long before it is gone it starts to fade, in seconds. It can still be picked up.
@export var fades := 2.0
## What it shows as it bursts, over its ring: a scene whose root is a Node3D, which plays and frees itself
## (see CarrotSmash). It is made for a Burst radius of 1, and scaled to the real one.
@export var burst_look: PackedScene
## The Sounds of picking it up and of its burst.
@export var pickup_sound: AudioStream
@export var burst_sound: AudioStream

## Whether it is picked up or set off: neither can happen to it again.
var used_up := false

var _fade: Tween

@onready var _look: Sprite3D = $Look
@onready var _leaves: CPUParticles3D = $Leaves


func _ready() -> void:
	add_to_group(GROUP)
	body_entered.connect(_on_body_entered)
	_fade = create_tween() # stops with the game, as the node does
	_fade.tween_interval(maxf(0.0, lasts - fades))
	_fade.tween_property(_look, ^"modulate:a", 0.0, minf(fades, lasts))
	_fade.tween_callback(queue_free)


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player == null or used_up or is_queued_for_deletion():
		return
	collect(player)


## `player` picks it up, wherever they are.
func collect(player: Player) -> void:
	Sounds.play(pickup_sound)
	player.pick_up_carrot(heals) # at full Health it is used up all the same
	_use_up()
	_vanish()


## Sets it off for `hit`, `after` seconds from now: it is used up at once, so nobody picks it
## up any more. Then it bursts (see burst_at()), heals the Hit's dealer as a pickup does and gives no
## Super carrot.
func go_off(hit: Hit, after: float) -> void:
	_use_up()
	_look.modulate.a = 1.0 # one that was fading shows again
	var fuse := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS) # it looks for Hurtboxes
	fuse.tween_interval(after)
	fuse.tween_callback(_burst.bind(hit))


func _burst(hit: Hit) -> void:
	Sounds.play(burst_sound)
	burst_at(hit, self, global_position, burst_look)
	if hit.dealer:
		hit.dealer.health.heal(heals)
	_vanish()


## Bursts at `point`, on the ground, where the Hit's Triggers say so, and shows `look`, in the world beside
## `beside`. Then every carrot within the Burst radius and in sight goes off too, a moment later.
static func burst_at(hit: Hit, beside: Node3D, point: Vector3, look: PackedScene) -> void:
	var radius := hit.snapshot.number(Skill.BURST_RADIUS)
	Trigger.fire(Trigger.When.POP_UP, hit, beside, point, Vector3.RIGHT)
	var shown: Node3D = look.instantiate()
	shown.scale = Vector3.ONE * radius
	shown.position = point # before it enters: it plays at once
	beside.add_sibling(shown)
	for other: LeftBehindCarrot in beside.get_tree().get_nodes_in_group(GROUP):
		var between := other.global_position - point
		if not other.used_up and Vector2(between.x, between.z).length() <= radius \
				and Hurtbox.sees(beside.get_world_3d(), point, other.global_position):
			other.go_off(hit, CHAIN_TIME)


## Nobody can pick it up or set it off any more, and it no longer fades.
func _use_up() -> void:
	used_up = true
	set_deferred(&"monitoring", false) # the physics engine refuses it while it reports a body
	_fade.kill() # or it could free the leaves in the air


## Gone, but for a few of its leaves, which flutter up.
func _vanish() -> void:
	_look.hide()
	_leaves.finished.connect(queue_free)
	_leaves.restart()
