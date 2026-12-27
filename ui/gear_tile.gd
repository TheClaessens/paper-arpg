class_name GearTile
extends Button
## A piece of Gear or a Stamp on cream card. A check shows what is worn or held, with a
## double edge for the selected tile. Rarity, Sockets, grade and copy counts stay on the tile.
## What an empty Socket shows, faintly: a postmark waiting for its Stamp.
const EMPTY := preload("res://standin_art/loot/postmark.png")
const FAINT := 0.45
## The frame of what is rare or better: how thick, how round and how far in from the edge.
var _selected := false

## The piece of Gear it shows, or null for the bare head, a natural part, a Stamp or an empty Socket.
var gear: Gear
## The Stamp it shows, or null for a piece or an empty Socket.
var stamp: Stamp


## Shows `art` for `shown` (null: the bare head or a natural part), what its Sockets hold, and the check
## if the fox wears it.
func show_gear(shown: Gear, art: Texture2D, worn: bool, show_marks := true) -> void:
	gear = shown
	tooltip_text = shown.title() if shown else ""
	($Art as TextureRect).texture = art
	($Check as Control).visible = worn
	var none: Array[Stamp] = []
	($Sockets as SocketMarks).show_sockets(shown.stamps if shown and show_marks else none)
	select(false)
	queue_redraw()


## Shows `shown`, or an empty Socket for null, and how many `copies` of it there are when more than one.
## With the check if it is what the Socket holds.
func show_stamp(shown: Stamp, copies := 1, held := false) -> void:
	stamp = shown
	tooltip_text = shown.title if shown else "Empty Gear Socket"
	($Art as TextureRect).texture = shown.texture if shown else EMPTY
	($Art as TextureRect).modulate.a = 1.0 if shown else FAINT
	($Stars as GradeStars).grade = shown.grade if shown else 0
	($Copies as Label).text = "×%d" % copies
	($Copies as Label).visible = copies > 1
	($Check as Control).visible = held and shown != null
	select(false)
	queue_redraw()


## Marks it with a red dot: it is new, or there is something new behind it.
func mark(new: bool) -> void:
	($New as Control).visible = new


## Keep the cream centre while the selection receives a double border.
func select(selected: bool) -> void:
	_selected = selected
	queue_redraw()


func _draw() -> void:
	var item: Resource = gear if gear else stamp
	var frame := Rect2(Vector2.ZERO, size)
	var inset := frame.grow(-5.0)
	var dark := get_theme_color(&"post_dark", &"Sticker")
	PostPaper.ticket(self, Rect2(frame.position + Vector2(0, 5), frame.size), dark, Color.TRANSPARENT)
	PostPaper.ticket(self, frame, get_theme_color(&"post_cream", &"Sticker"), dark, 2.0)
	var colour := Color(get_theme_color(&"post_brown", &"Sticker"), 0.6)
	if item != null and Rarity.of(item) > Rarity.Tier.COMMON:
		colour = Rarity.colour(self, Rarity.of(item))
	PostPaper.ticket(self, inset, Color.TRANSPARENT, colour, 2.0, 9.0)
	if _selected:
		PostPaper.ticket(self, inset, Color.TRANSPARENT, get_theme_color(&"post_red", &"Sticker"), 3.0, 9.0)
		PostPaper.ticket(self, inset.grow(6.0), Color.TRANSPARENT, get_theme_color(&"post_gold", &"Sticker"), 3.0, 12.0)
