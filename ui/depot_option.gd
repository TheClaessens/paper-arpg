class_name DepotOption
extends Button
## An illustrated choice on a Depot page. The button holds focus and the Sticker supplies its face.

@onready var _sticker: Sticker = $Sticker
@onready var _icon: TextureRect = %Icon
@onready var _title: Label = %Title
@onready var _detail: Label = %Detail


func show_choice(title: String, detail: String, image: Texture2D, face: StringName, off: bool) -> void:
	_title.text = title
	_detail.text = detail
	_detail.visible = not detail.is_empty()
	_icon.texture = image
	_icon.visible = image != null
	_sticker.face = face
	var light_face := face in [&"yellow", &"cut_edge", &"paper"]
	_title.theme_type_variation = &"PageButtonTitle" if light_face else &"MenuTileLabel"
	_detail.theme_type_variation = &"PaperLine" if light_face else &"CaptionLabel"
	disabled = off
	modulate.a = 0.53 if off else 1.0
	tooltip_text = title


func _draw() -> void:
	if has_focus(true):
		draw_style_box(get_theme_stylebox(&"focus", &"Sticker"), Rect2(Vector2.ZERO, size))


func _notification(what: int) -> void:
	if what in [NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]:
		queue_redraw()
