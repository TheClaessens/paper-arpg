class_name GearTile
extends Button
## A tile in the Gear screen's grid: a piece's illustration on a pale blue plate, mint with a green
## check for the piece the fox wears, gold while it is the selected one.

## The piece it shows, or null for the bare head.
var piece: GearPiece


## Shows `art` for `shown` (null: the bare head), with the check if the fox wears it.
func show_piece(shown: GearPiece, art: Texture2D, worn: bool) -> void:
	piece = shown
	($Art as TextureRect).texture = art
	($Check as Control).visible = worn
	select(false)


## Gold while it is the selected tile.
func select(selected: bool) -> void:
	var worn := ($Check as Control).visible
	var plate := $Sticker as Sticker
	plate.face = &"yellow" if selected else &"green_light" if worn else &"tray"
	plate.perforated = worn and not selected
	plate.rim = 2 if selected else 0
