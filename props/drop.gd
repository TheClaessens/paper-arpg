class_name Drop
extends Area3D
## A Drop (see GLOSSARY.md): a Support lying on the ground. Its scene's mask sees only the player's
## body, so the player's Character walking over it picks it up: a copy goes into the Collection
## and the Drop is gone. It lies in its Level and goes with it.
## It looks like a Sticker: a white token over a Hatched ellipse, under its Support's title on a
## Well pill (.scratch/ui-overhaul/spec.md, "In the world"). These are Controls on its `Look`, a
## CanvasLayer drawn on the window rather than in the world's viewport, which the pixelated view
## renders blocky; each frame they move to where the Drop's spot on the ground shows.
## A title shows only where it covers no other Drop (shown_titles()). The whole look fades while a
## wall or a Character stands between the camera and the Drop, since it draws over the world.

## How strong the look is while something stands between the camera and the Drop (1 is full).
const FADED := 0.4
## What can stand in front of a Drop: the world's layer (walls, props) and the player's and the
## Enemies' bodies (layers 1, 2 and 3 in project settings).
const HIDDEN_BY := 0b111

## Every Drop in the tree is in this group, set in its scene, so each can see where the others show.
const GROUP := &"drops"

## The Support it holds. Set before it enters the tree.
var support: Modifier

@onready var _place: Control = $Look/Place
@onready var _token: Control = $Look/Place/Token
@onready var _title: Control = $Look/Place/Title


func _enter_tree() -> void:
	# Before `Look` enters the tree: set later, Godot 4.7 detaches it from the wrong viewport.
	($Look as CanvasLayer).custom_viewport = get_tree().root


func _ready() -> void:
	($Look/Place/Title/Row/Text as Label).text = support.title
	_follow()
	body_entered.connect(_on_body_entered)


func _process(_delta: float) -> void:
	_follow()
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


## Puts the look where the Drop's origin shows on the window.
func _follow() -> void:
	_place.position = _spot()


## Where the Drop's origin shows on the window: from the world's camera to its viewport, through
## the pixelated view's scaling, onto the window's canvas. Where the look already is, without a camera.
func _spot() -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return _place.position
	var on_screen := get_viewport().get_screen_transform() * camera.unproject_position(global_position)
	return get_tree().root.get_screen_transform().affine_inverse() * on_screen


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


## Whether something stands between the camera and the Drop: on the camera's line of sight to a
## point just above the Drop's spot, so the ground it lies on doesn't count.
func _hidden() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var spot := global_position + Vector3.UP * 0.1
	var from := spot + camera.global_basis.z * camera.global_position.distance_to(spot)
	var ray := PhysicsRayQueryParameters3D.create(from, spot, HIDDEN_BY)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player == null:
		return
	player.supports.append(support) # one more copy; allowed inside a Dungeon too
	queue_free()
