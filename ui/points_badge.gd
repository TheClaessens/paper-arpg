class_name PointsBadge
extends PanelContainer
## The Points badge (see GLOSSARY.md): a Purple Pill with how many points a Skill has left to invest,
## hidden at none.

## Whether it reads "2 POINTS", as on a Skill tile, or "2" alone, small enough for a Skill slot.
@export var words := true

@onready var _text: Label = $Margin/Text


## Shows `count` points left, or hides at none.
func show_points(count: int) -> void:
	visible = count > 0
	_text.text = "" if count <= 0 else "%d POINT%s" % [count, "S" if count > 1 else ""] if words else str(count)


## Sizes it to its text and sets one of its lower corners on `corner`: its lower right when it
## stands to the left of `corner`, else its lower left.
func place_on(corner: Vector2, to_the_left: bool) -> void:
	size = get_combined_minimum_size()
	position = corner - Vector2(size.x if to_the_left else 0.0, size.y)
