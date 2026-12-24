class_name DropTable
extends Resource
## A Drop table (see GLOSSARY.md): what an Enemy leaves when the player kills it, or what a chest holds.
## Which Stamp or which piece of Gear comes out is the player's Drops' to roll (see Drops).

## How many times it rolls, and how likely each roll is to drop something, from 0 to 1.
@export var rolls := 1
@export_range(0.0, 1.0) var chance := 0.12
## How likely what a roll drops is a piece of Gear, not a Stamp, from 0 to 1.
@export_range(0.0, 1.0) var gear_share := 0.0
## How many pieces of Gear it drops besides, whatever the rolls say.
@export var pieces := 0
## Whether its pieces open a Socket on one the player already owns, a worn one first, if any can.
@export var opens_sockets := false
## Whether its pieces may be those found only in Dungeons, and which it then favours.
@export var dungeon_pieces := false
## How many drop levels higher than its Level's it counts for the grade of its Stamps.
@export var grade_bonus := 0
## Whether a kill without a Drop counts toward the dry spell (see Drops.DRY_SPELL), and ends with one.
@export var ends_dry_spells := false
## What it always drops besides: Stamps and pieces of Gear (GearPiece).
@export var always: Array[Resource] = []


## Whether something always comes out: then it does however its Enemy died (see Enemy).
func is_sure() -> bool:
	return pieces > 0 or not always.is_empty() or (rolls > 0 and chance >= 1.0)
