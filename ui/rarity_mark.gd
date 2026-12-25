class_name RarityMark
extends Control
## A Rarity at a glance: a small disc in its colour inside an Ink line, beside the name of what has it.

## Common until told otherwise.
var rarity := Rarity.Tier.COMMON:
	set(value):
		rarity = value
		queue_redraw()


func _draw() -> void:
	var middle := size / 2.0
	var radius := minf(size.x, size.y) / 2.0
	draw_circle(middle, radius, get_theme_color(&"ink", &"Sticker"), true, -1.0, true)
	draw_circle(middle, radius * 0.72, Rarity.colour(self, rarity), true, -1.0, true)
