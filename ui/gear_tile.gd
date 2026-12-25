class_name GearTile
extends Button
## A tile on the Gear screen: a piece's or a Stamp's illustration on a pale blue plate, mint with a green
## check for what the fox wears or the Socket holds, gold while it is the selected one. A Stamp shows its
## grade in stars and how many copies there are. A piece's Sockets show as small marks in its corner
## (SocketMarks). What is rare or better has a frame in its Rarity's colour. A Socket under a piece is
## such a tile too.

## What an empty Socket shows, faintly: a postmark waiting for its Stamp.
const EMPTY := preload("res://standin_art/loot/postmark.png")
const FAINT := 0.45
## The frame of what is rare or better: how thick, how round and how far in from the edge.
const FRAME := 5
const CORNER := 10
const FRAME_IN := 3.0

## The piece of Gear it shows, or null for the bare head, a natural part, a Stamp or an empty Socket.
var gear: Gear
## The Stamp it shows, or null for a piece or an empty Socket.
var stamp: Stamp


## Shows `art` for `shown` (null: the bare head or a natural part), what its Sockets hold, and the check
## if the fox wears it.
func show_gear(shown: Gear, art: Texture2D, worn: bool) -> void:
	gear = shown
	($Art as TextureRect).texture = art
	($Check as Control).visible = worn
	var none: Array[Stamp] = []
	($Sockets as SocketMarks).show_sockets(shown.stamps if shown else none)
	select(false)
	queue_redraw()


## Shows `shown`, or an empty Socket for null, and how many `copies` of it there are when more than one.
## With the check if it is what the Socket holds.
func show_stamp(shown: Stamp, copies := 1, held := false) -> void:
	stamp = shown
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


## Gold while it is the selected tile.
func select(selected: bool) -> void:
	var worn := ($Check as Control).visible
	var plate := $Sticker as Sticker
	plate.face = &"yellow" if selected else &"green_light" if worn else &"tray"
	plate.perforated = worn and not selected
	plate.rim = 2 if selected else 0


func _draw() -> void:
	var item: Resource = gear if gear else stamp
	if item == null or Rarity.of(item) == Rarity.Tier.COMMON:
		return
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.border_color = Rarity.colour(self, Rarity.of(item))
	frame.set_border_width_all(FRAME)
	frame.set_corner_radius_all(CORNER)
	draw_style_box(frame, Rect2(Vector2.ZERO, size).grow(-FRAME_IN))
