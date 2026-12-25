class_name Round
extends RefCounted
## A Round (see GLOSSARY.md): RoundDungeons one after the other at one Depth, and what that Depth and its
## Seal make of them. Only numbers: the game scene changes the Levels, and each RoundDungeon asks its Round
## how tough to be (.scratch/rounds/spec.md).

## What a Round may carry from Depth 2 on. Only add at the end: the order decides which Round has which.
enum Seal { NONE, EXPRESS, FRAGILE, BULK, REGISTERED }

## How many Dungeons a Round has.
const DUNGEONS := 3
## Every this many Depths, the Guardian is a Boss.
const BOSS_EVERY := 5
## What each Depth past the first adds, as a share of what the Enemy kind has.
const HEALTH_PER_DEPTH := 0.2
const DAMAGE_PER_DEPTH := 0.08
## The most Damage the Depths add together, in the same shares.
const MOST_DAMAGE := 1.0
## Each Seal's name, and what it does.
const SEAL_NAMES: Array[String] = ["", "Express", "Fragile", "Bulk post", "Registered"]
const SEAL_LINES: Array[String] = ["", "Enemies run faster", "Enemies trade health for more damage", "2 more per group, all a bit weaker", "Each dungeon adds 2 tough enemies"]

## How deep it goes, from 1 up.
var depth := 1
## What it carries.
var seal := Seal.NONE
## Which of its Dungeons the player is in, from 1 up; 0 before the first.
var number := 0
## How long it has lasted, in seconds, and how many Enemies the player killed in it.
var seconds := 0.0
var kills := 0


func _init(at_depth: int, with_seal: Seal) -> void:
	depth = at_depth
	seal = with_seal


## The Seal of `depth` for a player who finished `rounds` Rounds: the same until they finish one more, so
## walking out and in again draws no other.
static func seal_for(depth: int, rounds: int) -> Seal:
	if depth < 2:
		return Seal.NONE
	var draw := RandomNumberGenerator.new()
	draw.seed = depth * 1009 + rounds * 9176
	return draw.randi_range(1, SEAL_NAMES.size() - 1) as Seal


## Whether the player is in its last Dungeon, the Guardian's.
func is_last() -> bool:
	return number >= DUNGEONS


## Whether its Guardian is a Boss.
func has_boss() -> bool:
	return depth % BOSS_EVERY == 0


## What every Enemy's Health is multiplied by.
func health_factor() -> float:
	var factor := 1.0 + HEALTH_PER_DEPTH * (depth - 1)
	match seal:
		Seal.FRAGILE:
			factor *= 0.75
		Seal.BULK:
			factor *= 0.8
	return factor


## What every Enemy's Damage is multiplied by.
func damage_factor() -> float:
	var factor := 1.0 + minf(MOST_DAMAGE, DAMAGE_PER_DEPTH * (depth - 1))
	return factor * 1.3 if seal == Seal.FRAGILE else factor


## What every Enemy's walking speed is multiplied by.
func speed_factor() -> float:
	return 1.25 if seal == Seal.EXPRESS else 1.0


## How many Enemies more each Pack has than at Depth 1: one every four Depths, up to 2, and the Seal's.
func more_per_pack() -> int:
	return mini(2, depth / 4) + (2 if seal == Seal.BULK else 0)


## How many Registered Enemies stand in each Dungeon besides the one that keeps the Exit.
func registered() -> int:
	return 1 + (depth - 1) / 3 + (2 if seal == Seal.REGISTERED else 0)


## "Depth 3 · 1 of 3", as each of its Dungeons begins.
func heading() -> String:
	return "Depth %d · %d of %d" % [depth, number, DUNGEONS]


## The Seal as the banner says it: its name and what it does. Empty without one.
func seal_line() -> String:
	return "" if seal == Seal.NONE else "%s: %s" % [SEAL_NAMES[seal], SEAL_LINES[seal].to_lower()]


## How it went, as the Depot says once it is finished.
func summary() -> String:
	return "%d:%02d · %d enemies" % [int(seconds) / 60, int(seconds) % 60, kills]
