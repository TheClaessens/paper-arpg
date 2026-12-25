class_name GardenLook
extends Resource
## Another look for a Garden: its sheets, its ground and its light. What is null keeps the garden's own.

## Sheets laid out as garden.png and abbey.png.
@export var plants_sheet: Texture2D
@export var wall_sheet: Texture2D
## The paving of the floor and the walls, as paving.png, and the leaves far below, as canopy.png.
@export var paving: Texture2D
@export var canopy: Texture2D
@export var sun_color := Color(1.0, 0.95, 0.84)
@export var sun_energy := 0.9
@export var sky_color := Color(0.86, 0.88, 1.0)
@export var sky_energy := 0.62
## What the light does to the prints and the leaves below, which no light reaches.
@export var print_tint := Color.WHITE
