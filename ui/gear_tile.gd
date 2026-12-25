class_name GearTile
extends Button
## A tile on the Gear screen: a piece's or a Stamp's illustration on a pale blue plate, mint with a green
## check for what the fox wears or the Socket holds, gold while it is the selected one. A Stamp shows its
## grade in stars and how many copies there are. A piece's Sockets show as
## small marks in its corner (SocketMarks). A Socket under a piece is such a tile too.

## What an empty Socket shows, faintly: a postmark waiting for its Stamp.
const EMPTY := preload("res://standin_art/loot/postmark.png")
const FAINT := 0.45

## The piece it shows, or null for the bare head, a Stamp or an empty Socket.
var piece: GearPiece
## The Stamp it shows, or null for a piece or an empty Socket.
var stamp: Stamp


## Shows `art` for `shown` (null: the bare head), what its Sockets hold, and the check if the fox wears it.
func show_piece(shown: GearPiece, art: Texture2D, worn: bool, sockets: Array[Stamp] = []) -> void:
	piece = shown
	($Art as TextureRect).texture = art
	($Check as Control).visible = worn
	($Sockets as SocketMarks).show_sockets(sockets)
	select(false)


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
