class_name DropTable
extends Resource
## A Drop table (see GLOSSARY.md): what an Enemy leaves when the player kills it, or what a chest holds. A
## roll goes in steps, each with its own number here: does something drop, is it Gear or a Stamp, how rare,
## and which one. The player's Drops roll it (see Drops).

## How many times it rolls, and how likely each roll is to drop something, from 0 to 1.
@export var rolls := 1
@export_range(0.0, 1.0) var chance := 0.05
## How likely what a roll drops is a piece of Gear, not a Stamp, from 0 to 1.
@export_range(0.0, 1.0) var gear_share := 0.0
## How likely it is rare, epic, and for Gear legendary, from 0 to 1, at drop level Drops.LEVEL_AS_WRITTEN. Else
## it is common.
@export_range(0.0, 1.0) var rare := 0.09
@export_range(0.0, 1.0) var epic := 0.01
@export_range(0.0, 1.0) var legendary := 0.0
## The pieces of Gear it picks from, special ones too. Empty: every piece but the special ones and those
## found only in Dungeons.
@export var pool: Array[GearPiece] = []
## Whether those found only in Dungeons are in it too, and come first while the player lacks one.
@export var dungeon_pieces := false
## Whether a kill without a Drop counts toward the dry spell (see Drops.DRY_SPELL), and ends with one.
@export var ends_dry_spells := false
## What it always drops besides: Stamps, and pieces of Gear, whose Rarity is rolled.
@export var always: Array[Resource] = []
## Whether those pieces always have a Gear Socket.
@export var always_with_socket := false
## How likely it leaves Gold, from 0 to 1, and how much at the least and at the most.
@export_range(0.0, 1.0) var gold_chance := 0.0
@export var gold_least := 0
@export var gold_most := 0


## Whether something always comes out: then it does however its Enemy died (see Enemy).
func is_sure() -> bool:
	return not always.is_empty() or (rolls > 0 and chance >= 1.0) or gold_chance >= 1.0
