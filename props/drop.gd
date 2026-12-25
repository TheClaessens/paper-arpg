class_name Drop
extends Node3D
## A Drop (see GLOSSARY.md): a Stamp or a piece of Gear lying on the ground. The player's PickUp finds the
## nearest one within reach: that one shows its title, and the Pick-up button takes it. It lies in its Level;
## what still lies there as the player leaves by the Exit comes along (see Game).
## It looks like the thing itself over a Hatched ellipse, a piece of Gear larger, with the marks of its
## Sockets (SocketMarks), and a Beam in the colour of its Rarity when it is rare or better.
## Its `Look` is a CanvasLayer drawn on the window so the title stays sharp in pixelated view.
## Each frame its Controls move to where the Drop's spot on the ground shows. The thing itself fades while a
## wall or a Character stands between the camera and the Drop, since it draws over the world; its Beam
## doesn't, so it is seen from afar.

## How strong the look is while something stands between the camera and the Drop (1 is full).
const FADED := 0.4

## Every Drop in the tree is in this group, set in its scene.
const GROUP := &"drops"

## How large a piece of Gear shows, against a Stamp.
const GEAR_SCALE := 1.7

## The Sounds of a common Drop landing, of a rare or epic one, and of a legendary one. The Loot card sounds as
## one is taken.
@export var common_sound: AudioStream
@export var rare_sound: AudioStream
@export var legendary_sound: AudioStream

## The Stamp or the piece of Gear (Gear) it holds. Set before it enters the tree.
var item: Resource

## Whether it shows its title: the player's PickUp sets it on the one it would take.
var is_near := false:
	set(value):
		is_near = value
		_title.visible = value

@onready var _place: Control = $Look/Place
@onready var _token: TextureRect = $Look/Place/Token
@onready var _title: Control = $Look/Place/Title


func _enter_tree() -> void:
	# Before `Look` enters the tree: set later, Godot 4.7 detaches it from the wrong viewport.
	($Look as CanvasLayer).custom_viewport = get_tree().root


func _ready() -> void:
	var stamp := item as Stamp
	var gear := item as Gear
	var rarity := Rarity.of(item)
	($Look/Place/Title/Row/Text as Label).text = stamp.title if stamp else gear.title()
	($Look/Place/Title/Row/Rarity as RarityMark).rarity = rarity
	($Look/Place/Title/Row/Grade as GradeStars).grade = stamp.grade if stamp else 0
	($Look/Place/Beam as Beam).rarity = rarity
	_token.texture = stamp.texture if stamp else gear.piece.texture
	if gear:
		($Look/Place/Title/Row/Sockets as SocketMarks).show_sockets(gear.stamps)
		($Look/Place/Token/Sockets as SocketMarks).show_sockets(gear.stamps)
		var bottom := _token.offset_bottom
		_token.offset_left *= GEAR_SCALE
		_token.offset_right *= GEAR_SCALE
		_token.offset_top = bottom + (_token.offset_top - bottom) * GEAR_SCALE
		_title.offset_top = _token.offset_top - 12.0
		_title.offset_bottom = _title.offset_top
	Sounds.play(legendary_sound if rarity == Rarity.Tier.LEGENDARY else common_sound if rarity == Rarity.Tier.COMMON else rare_sound)
	_place.position = _spot()


func _process(_delta: float) -> void:
	_place.position = _spot()


# A ray in the physics space is safe only during the physics step.
func _physics_process(_delta: float) -> void:
	_token.modulate.a = FADED if _hidden() else 1.0


## Where the Drop's origin shows on the window (PixelatedView.on_window()). Where the look already is,
## without a camera.
func _spot() -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return _place.position
	return PixelatedView.on_window(camera, global_position)


## Whether a body stands between the camera and the Drop (a wall, a prop, a living Character; the
## ray sees every layer's bodies but no Areas): on the camera's line of sight to a point just above
## the Drop's spot, so the ground it lies on doesn't count.
func _hidden() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var spot := global_position + Vector3.UP * 0.1
	var from := spot + camera.global_basis.z * camera.global_position.distance_to(spot)
	var ray := PhysicsRayQueryParameters3D.create(from, spot)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## `player` picks it up, wherever they are; allowed inside a Dungeon too.
func take(player: Player) -> void:
	if not is_queued_for_deletion():
		queue_free()
		player.satchel.gain(item)
