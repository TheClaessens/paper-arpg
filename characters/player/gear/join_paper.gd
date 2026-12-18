class_name JoinPaper
extends Resource
## One piece of paper at a Join (see GLOSSARY.md): a torn edge, fibres or a handmade repair. Its kind
## names one of the shared paper illustrations, stretched over its rectangle. Both treatments use the
## same Gear art; only the paper changes. Units as in GearPiece, from the Join's frame.

## Saved as a number: only add at the end.
enum Kind {
	## A torn edge: fibres with a close shadow when Distinct; when Exaggerated, a thick layered edge
	## under broader fibres.
	TEAR,
	## Exposed fibres alone, at `exaggerated_height` when Exaggerated.
	FIBRES,
	## The three repairs, shown only when Exaggerated.
	TAPE,
	GLUE,
	STAPLE,
}

@export var kind := Kind.TEAR
## The rectangle's centre, its width and height, and its turn in degrees.
@export var centre := Vector2.ZERO
@export var size := Vector2.ZERO
@export var angle := 0.0
## Above 0: the width is this share of the Join's length instead (a Back's seam differs per pose).
@export var share := 0.0
@export_range(0.0, 1.0) var opacity := 1.0
## The blur of a close shadow under it, in pixels. 0: none.
@export var shadow := 0.0
## FIBRES: the height when Exaggerated. 0: the same as `size`.
@export var exaggerated_height := 0.0
## Drawn before the piece, which covers part of it (the brim over the back half of a hat's Join).
@export var under := false
