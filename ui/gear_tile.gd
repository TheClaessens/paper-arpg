class_name GearTile
extends Button
## A tile in the Gear screen's grid: a piece's illustration on a paper square, gold while it is the
## selected one, with a green check on the piece the fox wears.

## The piece it shows, or null for the bare head.
var piece: GearPiece


## Shows `art` for `shown` (null: the bare head), with the check if the fox wears it.
func show_piece(shown: GearPiece, art: Texture2D, worn: bool) -> void:
	piece = shown
	($Art as TextureRect).texture = art
	($Check as Control).visible = worn


## Gold while it is the selected tile.
func select(selected: bool) -> void:
	($Sticker as Sticker).face = &"yellow" if selected else &"pip"
