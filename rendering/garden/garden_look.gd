class_name GardenLook
extends Resource
## A Level keeps its tiles and navigation when its scenery changes.

## The coast has its own buildings, sea and light in place of the Garden.
@export var quay: PackedScene

## Sheets laid out as garden.png and abbey.png.
@export var plants_sheet: Texture2D
@export var wall_sheet: Texture2D
@export var wall_pieces: PackedScene
## The paving of the floor and the walls, as paving.png, and the leaves far below, as canopy.png.
@export var paving: Texture2D
@export var canopy: Texture2D
@export var sun_color := Color(1.0, 0.95, 0.84)
@export var sun_energy := 0.9
@export var sky_color := Color(0.86, 0.88, 1.0)
@export var sky_energy := 0.62
## What the light does to the prints and the leaves below, which no light reaches.
@export var print_tint := Color.WHITE


## Called by the Level before its scenery enters the tree.
func dress(level: Node3D) -> void:
	var garden := level.get_node("Garden") as Garden
	if not quay:
		garden.wear(self)
		return
	var harbour := quay.instantiate() as Quay
	harbour.tiles = garden.tiles
	harbour.postbox_at_exit = garden.postbox_at_exit
	garden.free()
	level.add_child(harbour)
