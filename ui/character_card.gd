class_name CharacterCard
extends Control
## The ground of the Character card (see GLOSSARY.md), the pause menu's left side: navy paper with
## an airmail stripe under its header and over its footer, and the binding along its right edge,
## past its rect, where the Postal tags' cords are tied. The card's picture, title, Level badge and
## Experience are its children, set by the pause menu.

## How tall the header is, down to its airmail stripe, and the footer, up to its own.
const HEADER := 85.0
const FOOTER := 126.0
## How wide the binding is, right of the card.
const BINDING := 16.0


func _draw() -> void:
	var ink := get_theme_color(&"ink", &"Sticker")
	# On down to the screen's bottom, under a phone's home indicator, where the card's rect stops.
	draw_rect(Rect2(0, 0, size.x + BINDING, get_viewport_rect().size.y), ink)
	MenuGround.airmail(self, Rect2(0, HEADER, size.x, 10.0))
	MenuGround.airmail(self, Rect2(0, size.y - FOOTER, size.x, 10.0))
	var seam := size.x + BINDING / 2.0
	draw_dashed_line(Vector2(seam, 0), Vector2(seam, get_viewport_rect().size.y),
			get_theme_color(&"indigo_light", &"Sticker"), 1.7, 6.0)
