class_name PointsBadge
extends PanelContainer
## The Points badge (see GLOSSARY.md): a gold Pill with how many points the player has left to
## invest, hidden at none.

## Whether it reads "2 POINTS", as on the pause menu's Skill bar tile, or "2" alone, as in the HUD.
@export var words := true

@onready var _text: Label = $Margin/Text


## Shows `count` points left, or hides at none.
func show_points(count: int) -> void:
	visible = count > 0
	_text.text = "" if count <= 0 else "%d POINT%s" % [count, "S" if count > 1 else ""] if words else str(count)

