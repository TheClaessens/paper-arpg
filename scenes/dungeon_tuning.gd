class_name DungeonTuning
extends Resource
## The numbers a Dungeon's layout is laid out by (.scratch/dungeon/spec.md, rule 12). The Dungeon
## holds one and hands it to its DungeonLayout, which holds no numbers of its own. A range is
## Vector2i(least, most).

@export var main_path_rooms := Vector2i(4, 7)
@export var side_rooms := Vector2i(2, 5)
## A room's floor, in cells a side.
@export var room_size := Vector2i(5, 9)
## The Exit room's floor, in cells a side, or zero for the same as any room's.
@export var exit_room_size := Vector2i.ZERO
## How many cells lie between two rooms' floors, at least.
@export var room_gap := 2
@export var corridor_width := 2
@export var corridor_length := Vector2i(2, 6)
## The chance that a floor cell is cracked floor.
@export_range(0.0, 1.0) var cracked_chance := 1.0 / 8.0
@export var packs_per_room := Vector2i(0, 2)
@export var enemies_per_pack := Vector2i(3, 6)
## How far from its Pack's centre an Enemy starts, at most, in metres.
@export var pack_radius := 1.5
## How far inside its room's floor an Enemy starts, at least, in metres.
@export var pack_inset := 0.4
## How far apart two Packs' centres are, at least, in metres.
@export var pack_spacing := 3.0
## How far from the Entrance every Enemy starts, at least, in metres: clears the zombie's Aggro radius
## plus the player's body radius, since Aggro notices the body, not the player's centre.
@export var safe_radius := 6.5
## How far from the stairs cell every Enemy starts, at least, in metres.
@export var exit_clearance := 1.5
