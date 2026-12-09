class_name SkillPageTile
extends Button
## One tile on the Skill page (see SkillPage): a Branch, a Support or the Empty tile, by its title
## alone, flat and rectangular. The Theme's `chosen` style marks the current one. Its look is the
## page's own Theme's (ui/theme/clean.tres) until the page is rebuilt.

## Whether it is the chosen Branch, the Support in the listed Socket, or the listed Socket.
var current := false

@onready var _name: Label = $Face/Name


## Shows the Empty tile, which empties a Socket.
func show_empty(is_current: bool) -> void:
	_name.theme_type_variation = &"CaptionOnDark"
	_show("Empty", is_current)


func show_support(support: Modifier, is_current: bool) -> void:
	_show(support.title, is_current)


func show_branch(branch: Branch, is_current: bool) -> void:
	_show(branch.title, is_current)


func _show(title: String, is_current: bool) -> void:
	current = is_current
	_name.text = title
	queue_redraw()


func _draw() -> void:
	if current:
		draw_style_box(get_theme_stylebox(&"chosen"), Rect2(Vector2.ZERO, size))
