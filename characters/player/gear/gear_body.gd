class_name GearBody
extends Resource
## The artwork of a playable Character that wears Gear: its poses and bare Portraits, where each area
## of an Appearance sits on them, and the pieces that fit it. Another playable Character would
## bring a GearBody of its own. Values come from the art handoff (standin_art/fox_gear/), read with
## the art guide (docs/art/references/fox-gear/README.md).
##
## A print is laid out from its foot: a point P of a pose lands at (P - pose.foot) * pose.scale.
## Pieces use print pixels as they are, never multiplied by the pose's scale.

## The poses, in the order GearPiece's per-pose lists follow.
@export var poses: Array[GearPose] = []
## Every piece that fits this body: the natural paw and tail and each piece of Gear.
@export var pieces: Array[GearPiece] = []
## How far each side of the foot, and how high above it, a print reaches, in print pixels.
## The foot sits at the bottom centre, where the Standee keeps it, so mirroring keeps it put.
@export var print_reach := Vector2(765, 934)
## How many pixels of the game's print stand for one print pixel. Sets the textures' size.
@export var resolution := 0.65

@export_group("Casting paw")
## What of the casting paw shows past the sleeve, a polygon in the turned wrist's frame.
@export var wrist_mask: PackedVector2Array
## The Fireball of the Gather, with the point that lands on the paw's fireball_offset.
@export var fireball: Texture2D
@export var fireball_pivot := Vector2.ZERO
@export var fireball_scale := 1.0

@export_group("Portrait")
## The bare head of each Expression. Headwear is the only Gear a Portrait shows.
@export var portrait: Portrait
## The Portrait's canvas and where the head's top left corner sits on it.
@export var portrait_size := Vector2i(512, 512)
@export var head_offset := Vector2.ZERO
## Where Headwear sits on every head (x, y, degrees), and how much smaller it is than on a pose.
@export var portrait_crown := Vector3.ZERO
@export var portrait_scale := 1.0


## The size of a pose's print, in print pixels.
func print_size() -> Vector2:
	return Vector2(print_reach.x * 2.0, print_reach.y)


## The pieces that fit `area`, natural part first.
func pieces_for(area: GearPiece.Area) -> Array[GearPiece]:
	var found: Array[GearPiece] = []
	for piece in pieces:
		if piece.area == area:
			if piece.word == &"":
				found.push_front(piece)
			else:
				found.append(piece)
	return found


## The piece of `area` that `word` names, the natural part for `none`, or null.
func piece(area: GearPiece.Area, word: StringName) -> GearPiece:
	for found in pieces_for(area):
		if found.word == (&"" if word == &"none" else word):
			return found
	return null


## The piece of Gear called `word`, in whichever area, or null.
func piece_called(word: StringName) -> GearPiece:
	for found in pieces:
		if found.word == word and not found.is_natural():
			return found
	return null
