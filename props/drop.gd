class_name Drop
extends Area3D
## A Drop (see GLOSSARY.md): a Stamp or a piece of Gear lying on the ground. Its scene's mask sees only the
## player's body, so the player's Character walking over it picks it up: it goes into their Satchel and the
## Drop is gone. It lies in its Level; what still lies there as the player leaves by the Exit comes along
## (see Game).
## A piece of Gear that comes with a Socket shows its mark (SocketMarks) on the piece and in the title.
## It looks like the thing itself over a Hatched ellipse, a piece of Gear larger, with its title above it.
## Its `Look` is a CanvasLayer drawn on the window so the title stays sharp in pixelated view.
## Each frame its Controls move to where the Drop's spot on the ground shows.
## A title shows only where it covers no other Drop (shown_titles()). The whole look fades while a
## wall or a Character stands between the camera and the Drop, since it draws over the world.

## How strong the look is while something stands between the camera and the Drop (1 is full).
const FADED := 0.4

## Every Drop in the tree is in this group, set in its scene, so each can see where the others show.
const GROUP := &"drops"

## How large a piece of Gear shows, against a Stamp.
const GEAR_SCALE := 1.7

## The Sounds of a Stamp and of a piece of Gear landing. The Loot card sounds as one is taken.
@export var stamp_sound: AudioStream
@export var gear_sound: AudioStream

## The Stamp or the piece of Gear (GearPiece) it holds. Set before it enters the tree.
var item: Resource
## Whether that piece of Gear comes with a Socket. Set before it enters the tree.
var has_socket := false

@onready var _place: Control = $Look/Place
@onready var _token: TextureRect = $Look/Place/Token
@onready var _title: Control = $Look/Place/Title


func _enter_tree() -> void:
	# Before `Look` enters the tree: set later, Godot 4.7 detaches it from the wrong viewport.
	($Look as CanvasLayer).custom_viewport = get_tree().root


func _ready() -> void:
	var stamp := item as Stamp
	($Look/Place/Title/Row/Text as Label).text = stamp.title if stamp else (item as GearPiece).title
	($Look/Place/Title/Row/Grade as GradeStars).grade = stamp.grade if stamp else 0
	_token.texture = stamp.texture if stamp else (item as GearPiece).texture
	if has_socket:
		var one: Array[Stamp] = [null]
		($Look/Place/Title/Row/Sockets as SocketMarks).show_sockets(one)
		($Look/Place/Token/Sockets as SocketMarks).show_sockets(one)
	if stamp == null:
		var bottom := _token.offset_bottom
		_token.offset_left *= GEAR_SCALE
		_token.offset_right *= GEAR_SCALE
		_token.offset_top = bottom + (_token.offset_top - bottom) * GEAR_SCALE
		_title.offset_top = _token.offset_top - 12.0
		_title.offset_bottom = _title.offset_top
	Sounds.play(stamp_sound if stamp else gear_sound)
	_place.position = _spot()
	body_entered.connect(_on_body_entered)


func _process(_delta: float) -> void:
	_place.position = _spot()
	_title.visible = _shows_title()


# A ray in the physics space is safe only during the physics step.
func _physics_process(_delta: float) -> void:
	_place.modulate.a = FADED if _hidden() else 1.0


## Which titles show, for Drops ordered nearest the Character first, given where each one's
## title and token lie on the window (Q44). In that order, a title shows unless it covers another
## Drop's token or a title already shown, so no title ever covers another Drop.
static func shown_titles(titles: Array[Rect2], tokens: Array[Rect2]) -> Array[bool]:
	var shown: Array[bool] = []
	for i in titles.size():
		var covers := false
		for j in titles.size():
			if j != i and titles[i].intersects(tokens[j]):
				covers = true
			elif j < i and shown[j] and titles[i].intersects(titles[j]):
				covers = true
		shown.append(not covers)
	return shown


## Where the Drop's origin shows on the window (PixelatedView.on_window()). Where the look already is,
## without a camera.
func _spot() -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return _place.position
	return PixelatedView.on_window(camera, global_position)


## Whether this Drop's title shows, by shown_titles() over every Drop in the tree. Each Drop works
## it out alike, from where every Drop shows this frame, so they all agree.
# shortcut: every Drop sorts and checks all Drops each frame; one owner doing it once if piles grow.
func _shows_title() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	# The camera looks at the Character, so the Character stands where its line of sight meets the ground.
	var hit: Variant = Plane(Vector3.UP).intersects_ray(camera.global_position, -camera.global_basis.z)
	if hit == null:
		return true # a camera that doesn't look down at the ground: no Character to measure from
	var character_at: Vector3 = hit
	var drops: Array[Drop] = []
	drops.assign(get_tree().get_nodes_in_group(GROUP))
	drops.sort_custom(func(a: Drop, b: Drop) -> bool:
		return a.global_position.distance_squared_to(character_at) < b.global_position.distance_squared_to(character_at))
	var titles: Array[Rect2] = []
	var tokens: Array[Rect2] = []
	for drop in drops:
		var spot := drop._spot()
		titles.append(Rect2(spot + drop._title.position, drop._title.size))
		tokens.append(Rect2(spot + drop._token.position, drop._token.size))
	return shown_titles(titles, tokens)[drops.find(self)]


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
		player.satchel.gain(item, has_socket)


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player == null:
		return
	take(player)
