@tool
class_name StyleBoxLayers
extends StyleBox
## Several StyleBoxes drawn one on top of the other, first to last, as one style. The focus
## outline is a white band with a solid ink edge outside it, and a StyleBoxFlat draws one border
## colour only: its shadow, the other way to draw an edge, fades out over its whole size.

## The styles, bottom first.
@export var layers: Array[StyleBox] = []:
	set(value):
		layers = value
		emit_changed()


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	for layer in layers:
		layer.draw(to_canvas_item, rect)
