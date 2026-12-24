class_name StandeePicture
extends TextureRect
## A picture of the fox's own Standee standing in the courtyard (ui/courtyard.tscn), drawn in 3D by
## its View. The pause menu's Character card and the Gear screen each show one. The View draws only
## when asked: once as the picture shows, again after each print of the Appearance while it shows,
## and every frame for a moment while something in it moves (play()).

## The most the View is drawn above base size. It is drawn at the screen's resolution, not at base
## size and scaled up, so it stays sharp on a phone. shortcut: the Standee fades out once drawn
## larger than its print; lift the cap when it holds up magnified.
const MOST_SCALE := 1.7

## The Standee in the picture.
var standee: Standee:
	get:
		return $View/Standee as Standee

var _plays := 0 # how many play() calls are still running

@onready var _view: SubViewport = $View


func _ready() -> void:
	texture = _view.get_texture()
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	visibility_changed.connect(refresh)
	_fit()


## Dresses the Standee in `appearance`'s prints, which a change of Appearance draws into, and draws
## the picture again after each print. Call it before the Standee is ready: it sizes its card from
## its prints.
func show_fox(appearance: Appearance) -> void:
	standee.frames = appearance.frames
	appearance.printed.connect(refresh)


## Draws the View once, if the picture shows and isn't drawn every frame already.
func refresh() -> void:
	if is_visible_in_tree() and _plays == 0:
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Draws the View every frame for `seconds`, while something in it moves; after, once more if the
## picture shows, else not until it shows again.
func play(seconds: float) -> void:
	_plays += 1
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await create_tween().tween_interval(seconds).finished
	_plays -= 1
	if _plays == 0:
		_view.render_target_update_mode = (SubViewport.UPDATE_ONCE if is_visible_in_tree()
				else SubViewport.UPDATE_DISABLED)


## Paper scraps burst from `point` in the courtyard. Seen only while the picture plays.
func burst(point: Vector3) -> void:
	var scraps := $View/Scraps as CPUParticles3D
	scraps.global_position = point
	scraps.restart()


## Where a point of the courtyard shows on the picture, in the picture's own coordinates.
func shown_at(point: Vector3) -> Vector2:
	return _view.get_camera_3d().unproject_position(point) * size / Vector2(_view.size)


func _fit() -> void:
	var scale_up := minf(get_viewport().get_final_transform().get_scale().y, MOST_SCALE)
	_view.size = Vector2i((size * scale_up).round()).max(Vector2i.ONE)
	refresh()
